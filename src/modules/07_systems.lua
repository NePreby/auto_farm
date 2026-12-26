-- ====== Cửa hàng cận chiến & kỹ năng ======
local CombatShop = {}
do
local styleEntries = {
    {
        Id = "Dark Step",
        Label = "Dark Step — 150.000 Beli",
        Price = "150.000 Beli",
        Requirement = "Không yêu cầu.",
        Command = "BuyBlackLeg",
    },
    {
        Id = "Electric",
        Label = "Electric — 500.000 Beli",
        Price = "500.000 Beli",
        Requirement = "Không yêu cầu.",
        Command = "BuyElectro",
    },
    {
        Id = "Water Kung Fu",
        Label = "Water Kung Fu — 750.000 Beli",
        Price = "750.000 Beli",
        Requirement = "Không yêu cầu.",
        Command = "BuyFishmanKarate",
    },
    {
        Id = "Dragon Breath",
        Label = "Dragon Breath — 1.500 Mảnh",
        Price = "1.500 Mảnh",
        Requirement = "Từ Biển 2.",
        Special = "DragonBreath",
    },
    {
        Id = "Superhuman",
        Label = "Superhuman — 3.000.000 Beli",
        Price = "3.000.000 Beli",
        Requirement = "300 thông thạo Dark Step, Electric, Water Kung Fu và Dragon Breath.",
        Command = "BuySuperhuman",
    },
    {
        Id = "Death Step",
        Label = "Death Step — 2.500.000 Beli + 5.000 Mảnh",
        Price = "2.500.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo Dark Step và đã mở phòng bằng Library Key.",
        Command = "BuyDeathStep",
    },
    {
        Id = "Sharkman Karate",
        Label = "Sharkman Karate — 2.500.000 Beli + 5.000 Mảnh",
        Price = "2.500.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo Water Kung Fu và Water Key.",
        Command = "BuySharkmanKarate",
    },
    {
        Id = "Electric Claw",
        Label = "Electric Claw — 3.000.000 Beli + 5.000 Mảnh",
        Price = "3.000.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo Electric và hoàn thành nhiệm vụ Previous Hero.",
        Command = "BuyElectricClaw",
    },
    {
        Id = "Dragon Talon",
        Label = "Dragon Talon — 3.000.000 Beli + 5.000 Mảnh",
        Price = "3.000.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo Dragon Breath và Fire Essence.",
        Command = "BuyDragonTalon",
    },
    {
        Id = "Godhuman",
        Label = "Godhuman — 5.000.000 Beli + 5.000 Mảnh",
        Price = "5.000.000 Beli + 5.000 Mảnh",
        Requirement = "400 thông thạo 5 phong cách nâng cao; 20 Fish Tail, 20 Magma Ore, 10 Dragon Scale, 10 Mystic Droplet.",
        Command = "BuyGodhuman",
    },
    {
        Id = "Sanguine Art",
        Label = "Sanguine Art — 5.000.000 Beli + 5.000 Mảnh",
        Price = "5.000.000 Beli + 5.000 Mảnh",
        Requirement = "Leviathan Heart; 2 Dark Fragment, 20 Vampire Fang và 20 Demonic Wisp.",
        Command = "BuySanguineArt",
    },
}

local abilityEntries = {
    {
        Id = "AirJump",
        Name = "Nhảy trên không",
        Price = "10.000 Beli",
        Requirement = "Không yêu cầu.",
        Args = {"BuyHaki", "Geppo"},
    },
    {
        Id = "Aura",
        Name = "Haki Vũ Trang / Aura",
        Price = "25.000 Beli",
        Requirement = "Không yêu cầu.",
        Args = {"BuyHaki", "Buso"},
    },
    {
        Id = "FlashStep",
        Name = "Bước nhanh / Flash Step",
        Price = "100.000 Beli",
        Requirement = "Không yêu cầu.",
        Args = {"BuyHaki", "Soru"},
    },
    {
        Id = "Instinct",
        Name = "Haki Quan Sát / Instinct",
        Price = "750.000 Beli",
        Requirement = "Cấp 300 trở lên và đã hoàn thành Saber Puzzle.",
        Args = {"KenTalk", "Buy"},
    },
}

local styleById, styleIdByLabel, abilityById = {}, {}, {}
CombatShop.StyleLabels = {}
for _, entry in ipairs(styleEntries) do
    styleById[entry.Id] = entry
    styleIdByLabel[entry.Label] = entry.Id
    table.insert(CombatShop.StyleLabels, entry.Label)
end
for _, entry in ipairs(abilityEntries) do
    abilityById[entry.Id] = entry
end

local function invokeCombatShop(...)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if not commF or not commF:IsA("RemoteFunction") then
        return false, "Không tìm thấy hệ thống cửa hàng của game."
    end

    local args = table.pack(...)
    local ok, result = pcall(function()
        return commF:InvokeServer(table.unpack(args, 1, args.n))
    end)
    return ok, result
end

local styleToolNames = {
    ["Dark Step"] = {"Black Leg", "Dark Step"},
    ["Electric"] = {"Electro", "Electric"},
    ["Water Kung Fu"] = {"Fishman Karate", "Water Kung Fu"},
    ["Dragon Breath"] = {"Dragon Claw", "Dragon Breath"},
    ["Superhuman"] = {"Superhuman"},
    ["Death Step"] = {"Death Step"},
    ["Sharkman Karate"] = {"Sharkman Karate"},
    ["Electric Claw"] = {"Electric Claw"},
    ["Dragon Talon"] = {"Dragon Talon"},
    ["Godhuman"] = {"Godhuman"},
    ["Sanguine Art"] = {"Sanguine Art"},
}

local styleTeacherLocations = {
    ["Dark Step"]       = {Sea = 1, Island = "Pirate Village",   Position = Vector3.new(-1182, 24, 3851),   SearchNames = {"Dark Step Teacher", "Parlus", "Sanji"}},
    ["Electric"]        = {Sea = 1, Island = "Skylands",         Position = Vector3.new(-4839, 720, -2620), SearchNames = {"Mad Scientist", "Electric Teacher", "Electro Teacher"}},
    ["Water Kung Fu"]   = {Sea = 1, Island = "Underwater City",  Position = Vector3.new(61163, 24, 1819),   SearchNames = {"Water Kung-fu Teacher", "Water Kung Fu Teacher", "Daigrock"}, Portal = Vector3.new(61163.852, 11.680, 1819.785)},
    ["Dragon Breath"]   = {Sea = 2, Island = "Kingdom of Rose",  Position = Vector3.new(-360, 75, 390),     SearchNames = {"Sabi"}},
    ["Superhuman"]      = {Sea = 2, Island = "Snow Mountain",    Position = Vector3.new(1375, 250, -4900),  SearchNames = {"Martial Arts Master"}},
    ["Death Step"]      = {Sea = 2, Island = "Ice Castle",       Position = Vector3.new(6371, 297, -6839),  SearchNames = {"Phoeyu, the Reformed", "Phoeyu"}},
    ["Sharkman Karate"] = {Sea = 2, Island = "Forgotten Island", Position = Vector3.new(-2604, 240, -10315),SearchNames = {"Daigrock, the Sharkman", "Daigrock"}},
    ["Electric Claw"]   = {Sea = 3, Island = "Floating Turtle",  Position = Vector3.new(-10371, 332, -10131),SearchNames = {"Previous Hero"}},
    ["Dragon Talon"]    = {Sea = 3, Island = "Hydra Island",     Position = Vector3.new(5661, 1210, 863),   SearchNames = {"Uzoth"}, Portal = Vector3.new(5749, 612, -276)},
    ["Godhuman"]        = {Sea = 3, Island = "Floating Turtle",  Position = Vector3.new(-13776, 334, -9876),SearchNames = {"Ancient Monk"}},
    ["Sanguine Art"]    = {Sea = 3, Island = "Tiki Outpost",     Position = Vector3.new(-16547, 65, -173),  SearchNames = {"Shafi"}},
}

local shopCosts = {
    ["Dark Step"] = {Beli = 150000},
    ["Electric"] = {Beli = 500000},
    ["Water Kung Fu"] = {Beli = 750000},
    ["Dragon Breath"] = {Fragments = 1500},
    ["Superhuman"] = {Beli = 3000000},
    ["Death Step"] = {Beli = 2500000, Fragments = 5000},
    ["Sharkman Karate"] = {Beli = 2500000, Fragments = 5000},
    ["Electric Claw"] = {Beli = 3000000, Fragments = 5000},
    ["Dragon Talon"] = {Beli = 3000000, Fragments = 5000},
    ["Godhuman"] = {Beli = 5000000, Fragments = 5000},
    ["Sanguine Art"] = {Beli = 5000000, Fragments = 5000},
    ["AirJump"] = {Beli = 10000},
    ["Aura"] = {Beli = 25000},
    ["FlashStep"] = {Beli = 100000},
    ["Instinct"] = {Beli = 750000},
}

local function formatShopAmount(value)
    local text = tostring(math.floor(tonumber(value) or 0))
    local replacements
    repeat
        text, replacements = text:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
    until replacements == 0
    return text
end

local function findStyleTool(entry)
    if not entry then return nil end
    local aliases = styleToolNames[entry.Id] or {entry.Id}
    local character = Player.Character
    local backpack = Player:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({character, backpack}) do
        if container then
            for _, wanted in ipairs(aliases) do
                local exact = container:FindFirstChild(wanted)
                if exact and exact:IsA("Tool") then return exact end
            end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    for _, wanted in ipairs(aliases) do
                        if low == string.lower(wanted) then
                            return item
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function waitForStyleTool(entry, timeout)
    local deadline = os.clock() + (timeout or 2.5)
    repeat
        local tool = findStyleTool(entry)
        if tool then return tool end
        task.wait(0.1)
    until os.clock() >= deadline
    return findStyleTool(entry)
end

local function missingCurrencyText(entry)
    local cost = entry and shopCosts[entry.Id]
    if not cost then return nil end
    local missing = {}
    local beli = getPlayerBeli()
    local fragments = tonumber(getPlayerValue("Fragments", 0)) or 0
    if cost.Beli and beli < cost.Beli then
        table.insert(missing, string.format(
            "Beli: có %s, cần %s (thiếu %s)",
            formatShopAmount(beli),
            formatShopAmount(cost.Beli),
            formatShopAmount(cost.Beli - beli)
        ))
    end
    if cost.Fragments and fragments < cost.Fragments then
        table.insert(missing, string.format(
            "Mảnh: có %s, cần %s (thiếu %s)",
            formatShopAmount(fragments),
            formatShopAmount(cost.Fragments),
            formatShopAmount(cost.Fragments - fragments)
        ))
    end
    return #missing > 0 and ("Không đủ tiền:\n" .. table.concat(missing, "\n")) or nil
end

local function resultText(ok, result, entry, verifiedTool)
    if not ok then return "Lỗi kết nối cửa hàng: " .. tostring(result) end
    if verifiedTool then
        return "Thành công: đã mua / trang bị " .. entry.Id .. "."
    end
    local missingCurrency = missingCurrencyText(entry)
    if result == 0 or tostring(result) == "0" then
        return missingCurrency
            or "Game từ chối giao dịch. Hãy kiểm tra điều kiện, nhiệm vụ và nguyên liệu."
    end
    if result == nil or tostring(result) == "" then return "Game đã nhận yêu cầu mua." end
    return "Phản hồi game: " .. tostring(result)
end

CombatShop.GetStyleId = function(label)
    return styleIdByLabel[label] or label
end

CombatShop.GetStyleLabel = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    local entry = styleById[realId] or styleById[styleId]
    return entry and entry.Label or CombatShop.StyleLabels[1]
end

CombatShop.GetStyleInfo = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    return styleById[realId] or styleById[styleId]
end

CombatShop.BuyStyle = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    local entry = styleById[realId] or styleById[styleId]
    if not entry then
        notify("Cửa hàng cận chiến", "Chưa chọn phong cách hợp lệ.", 4)
        return false
    end

    -- Nếu đang sở hữu/trang bị sẵn võ này rồi -> báo ngay
    local alreadyOwned = findStyleTool(entry)
    if alreadyOwned then
        notify("Mua " .. entry.Id, "Bạn đang trang bị sẵn " .. entry.Id .. " (" .. alreadyOwned.Name .. ").", 5)
        return true, "AlreadyEquipped"
    end

    local ok, result
    local verifiedTool = nil

    if entry.Special == "DragonBreath" then
        invokeCombatShop("BlackbeardReward", "DragonClaw", "1")
        task.wait(0.2)
        ok, result = invokeCombatShop("BlackbeardReward", "DragonClaw", "2")
        verifiedTool = waitForStyleTool(entry, 1.2)
    else
        -- Bước 1: Gọi ĐÚNG lệnh mua/trang bị chính của Blox Fruits (KHÔNG truyền tham số true — vì true chỉ là lệnh hỏi trạng thái!)
        ok, result = invokeCombatShop(entry.Command)
        verifiedTool = waitForStyleTool(entry, 0.8)

        -- Bước 2: Một số võ nâng cao (Sharkman Karate, Dragon Talon, Godhuman, Sanguine Art) cần hỏi thoại (true) rồi mới mua
        if not verifiedTool then
            invokeCombatShop(entry.Command, true)
            task.wait(0.2)
            local ok2, res2 = invokeCombatShop(entry.Command)
            if ok2 and res2 ~= nil then ok, result = ok2, res2 end
            verifiedTool = waitForStyleTool(entry, 0.8)
        end

        -- Bước 3: Fallback thử cặp "1"/"2" nếu game đổi định dạng thoại
        if not verifiedTool then
            invokeCombatShop(entry.Command, "1")
            task.wait(0.15)
            local ok3, res3 = invokeCombatShop(entry.Command, "2")
            if ok3 and res3 ~= nil and res3 ~= 0 then ok, result = ok3, res3 end
            verifiedTool = waitForStyleTool(entry, 0.8)
        end
    end

    local msg = resultText(ok, result, entry, verifiedTool)
    if not verifiedTool then
        local teacher = styleTeacherLocations[entry.Id]
        if teacher and teacher.Sea and teacher.Sea ~= WorldSea then
            msg = msg .. "\n(NPC dạy võ này nằm ở Biển " .. teacher.Sea .. " — " .. tostring(teacher.Island) .. ".)"
        else
            msg = msg .. "\nMẹo: Nếu game yêu cầu đứng gần NPC, bấm 'Bay tới NPC dạy võ' rồi bấm Mua lại."
        end
    end

    notify(
        "Mua " .. entry.Id,
        "Giá: " .. entry.Price .. "\nĐiều kiện: " .. entry.Requirement .. "\n" .. msg,
        8
    )
    return verifiedTool ~= nil, result
end

CombatShop.TeleportToTeacher = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    local entry = styleById[realId] or styleById[styleId]
    local teacher = entry and styleTeacherLocations[entry.Id]
    if not entry or not teacher then
        notify("NPC Dạy Võ", "Không tìm thấy vị trí NPC cho phong cách đã chọn.", 4)
        return false
    end
    if teacher.Sea and teacher.Sea ~= WorldSea then
        notify("Sai Biển", entry.Id .. " nằm tại Biển " .. teacher.Sea .. " (" .. tostring(teacher.Island) .. "). Hãy chuyển sang Biển " .. teacher.Sea .. " trước.", 6)
        return false
    end
    notify("✈️ Bay tới NPC dạy võ", "Đang bay tới thầy dạy " .. entry.Id .. " (" .. tostring(teacher.Island) .. ")...", 4)
    task.spawn(function()
        local function findTeacherCF()
            local npcs = workspace:FindFirstChild("NPCs")
            for _, container in ipairs(npcs and {npcs, workspace} or {workspace}) do
                for _, wanted in ipairs(teacher.SearchNames or {}) do
                    local lowW = string.lower(wanted)
                    for _, obj in ipairs(container:GetChildren()) do
                        if obj:IsA("Model") and string.lower(obj.Name):find(lowW, 1, true) then
                            local part = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj.PrimaryPart
                            if part then return part.CFrame * CFrame.new(0, 2, -4), true end
                        end
                    end
                end
            end
            return nil, false
        end

        local liveCF, found = findTeacherCF()
        local targetCF = liveCF or CFrame.new(teacher.Position)
        local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if not found and teacher.Portal and rootPart and (rootPart.Position - targetCF.Position).Magnitude > 2500 then
            safeCommF("requestEntrance", teacher.Portal)
            task.wait(0.8)
        end
        local arrived = manualTeleportTo(targetCF)
        if arrived and not found then
            task.wait(0.5)
            local streamedCF, foundNow = findTeacherCF()
            if foundNow and streamedCF then
                arrived = manualTeleportTo(streamedCF)
            end
        end
        notify(arrived and "✅ Đã tới NPC dạy võ" or "⚠️ Di chuyển bị gián đoạn", entry.Id .. " — hãy bấm Mua ngay bây giờ.", 5)
    end)
    return true
end

CombatShop.ShowStyleInfo = function(styleId)
    local realId = CombatShop.GetStyleId(styleId)
    local entry = styleById[realId] or styleById[styleId]
    if not entry then return end
    notify(
        entry.Id,
        "Giá: " .. entry.Price .. "\nĐiều kiện: " .. entry.Requirement,
        8
    )
end

CombatShop.BuyAbility = function(abilityId)
    local entry = abilityById[abilityId]
    if not entry then return false end
    if abilityId == "Instinct" then
        invokeCombatShop("KenTalk", "Start")
        task.wait(0.15)
    end
    local ok, result = invokeCombatShop(table.unpack(entry.Args))
    notify(
        "Mua " .. entry.Name,
        "Giá: " .. entry.Price .. "\nĐiều kiện: " .. entry.Requirement
            .. "\n" .. resultText(ok, result, entry),
        6
    )
    return ok, result
end

CombatShop.BuyAllAbilities = function()
    local summary = {}
    for _, entry in ipairs(abilityEntries) do
        local ok, result = invokeCombatShop(table.unpack(entry.Args))
        table.insert(summary, entry.Name .. ": " .. resultText(ok, result, entry))
        task.wait(0.2)
    end
    notify(
        "Mua toàn bộ kỹ năng cơ bản",
        "Tổng giá khi chưa sở hữu: 885.000 Beli\n" .. table.concat(summary, "\n"),
        10
    )
end
end

-- ====== Tự động mở Sea 2 khi đạt cấp 700 (chạy tự động trong AutoFarmLevel HOẶC bật riêng AutoSea2Quest) ======
local Sea2Quest = {}
do
local lastSea2QuestStatus = "Chờ đạt cấp 700 tại Biển 1"
local lastDetectiveAttempt = -math.huge
local lastUseKeyAttempt = -math.huge
local lastTravelAttempt = -math.huge
local lastProgressCheck = -math.huge
local cachedProgressTable = nil
local cachedRawProgress = nil
local cachedDressrosaRaw = nil
local iceAdmiralEngaged = false
local iceAdmiralKilledThisRun = false
local detectiveNoKeyChecked = false
local lastStageNotified = ""
local lastSea2AbandonAt = -math.huge
local reportedBossKillToDetective = false

local SEA2_POINTS = {
    Detective = CFrame.new(4849.299, 20.0, 719.612),
    FrozenVillage = CFrame.new(1347.712, 42.0, -1325.649),
    IceDoor = CFrame.new(1347.712, 37.375, -1325.649),
    IceAdmiral = CFrame.new(1347.712, 37.375, -1342.0),
    ExperiencedCaptain = CFrame.new(-578.0, 12.0, 1655.0),
}

local function setSea2QuestStatus(message, stageKey)
    lastSea2QuestStatus = tostring(message or "Đang kiểm tra nhiệm vụ mở Biển 2")
    if stageKey and stageKey ~= lastStageNotified then
        lastStageNotified = stageKey
        notify("🌊 Tự động qua Biển 2", lastSea2QuestStatus, 5)
    end
end

local function getSea2CommF()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if commF and commF:IsA("RemoteFunction") then return commF end
    return nil
end

local function invokeSea2Remote(...)
    local commF = getSea2CommF()
    if not commF then return false, "Không tìm thấy RemoteFunction CommF_." end
    local args = table.pack(...)
    return pcall(function()
        return commF:InvokeServer(table.unpack(args, 1, args.n))
    end)
end

local function getDressrosaState(force)
    if not force and os.clock() - lastProgressCheck < 1.5 then
        return cachedProgressTable, cachedDressrosaRaw
    end
    lastProgressCheck = os.clock()
    local okT, resT = invokeSea2Remote("DressrosaQuestProgress")
    cachedRawProgress = okT and resT or nil
    cachedProgressTable = (okT and type(resT) == "table") and resT or nil
    local okN, resN = invokeSea2Remote("DressrosaQuestProgress", "Dressrosa")
    cachedDressrosaRaw = okN and resN or nil
    return cachedProgressTable, cachedDressrosaRaw
end

local function findSea2Tool(toolName)
    local character = Player.Character
    local backpack = Player:FindFirstChildOfClass("Backpack")
    local lowWanted = string.lower(toolName)
    for _, container in ipairs({character, backpack}) do
        if container then
            local exact = container:FindFirstChild(toolName)
            if exact and exact:IsA("Tool") then return exact end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and string.lower(item.Name):find(lowWanted, 1, true) then
                    return item
                end
            end
        end
    end
    return nil
end

local function equipSea2Tool(toolName)
    local tool = findSea2Tool(toolName)
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not tool or not humanoid then return nil end
    if tool.Parent ~= character then
        pcall(function() humanoid:EquipTool(tool) end)
        task.wait(0.2)
    end
    return findSea2Tool(toolName) or tool
end

local function getIceDoor()
    local map = Workspace:FindFirstChild("Map")
    if not map then return nil end
    local bestDoor, bestDist = nil, 350
    local refPos = SEA2_POINTS.IceDoor.Position
    -- Hỗ trợ cả tên map cũ ("Ice") lẫn map Update 30 ("Frozen Village" / "Snow"), chỉ chọn cửa gần hang Ice Admiral nhất
    for _, folderName in ipairs({"Ice", "Frozen Village", "Snow", "IceIsland"}) do
        local folder = map:FindFirstChild(folderName)
        if folder then
            local direct = folder:FindFirstChild("Door") or folder:FindFirstChild("IceDoor")
            if direct then
                local p = direct:IsA("BasePart") and direct or (direct:IsA("Model") and (direct.PrimaryPart or direct:FindFirstChildWhichIsA("BasePart")))
                if p and (p.Position - refPos).Magnitude < bestDist then
                    bestDoor = p
                    bestDist = (p.Position - refPos).Magnitude
                end
            end
            for _, obj in ipairs(folder:GetDescendants()) do
                if obj.Name == "Door" or obj.Name == "IceDoor" then
                    local p = obj:IsA("BasePart") and obj or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")))
                    if p then
                        local d = (p.Position - refPos).Magnitude
                        if d < bestDist then
                            bestDoor = p
                            bestDist = d
                        end
                    end
                end
            end
        end
    end
    return bestDoor
end

local function getIceAdmiralRoomPos(door)
    -- Ưu tiên đọc tọa độ live từ ReplicatedStorage["Ice Admiral"] (không dùng EnsureSafeAboveWater để tránh bị đẩy lên nóc núi!)
    local rsBoss = ReplicatedStorage:FindFirstChild("Ice Admiral")
    if rsBoss then
        local hrp = rsBoss:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then
            return Vector3.new(hrp.Position.X, math.max(hrp.Position.Y, 18), hrp.Position.Z)
        end
    end
    local livePos = WorldResolver.GetLiveBossPos("Ice Admiral", nil)
    if livePos then
        return Vector3.new(livePos.X, math.max(livePos.Y, 18), livePos.Z)
    end
    if door and door:IsA("BasePart") then
        return Vector3.new(door.Position.X, math.max(door.Position.Y, 20), door.Position.Z - 14)
    end
    return SEA2_POINTS.IceAdmiral.Position
end

local function iceDoorIsOpen(door)
    return door ~= nil and (door.CanCollide == false or door.Transparency >= 0.85)
end

local function sea2QuestCanContinue()
    if WorldSea ~= 1 then return false end
    if getPlayerLevel() < 700 then return false end
    return (_G.AutoSea2Quest and modeCanMove("sea2"))
        or (_G.AutoFarmLevel and modeCanMove("level"))
end

local function travelSea2Quest(label, targetCFrame)
    if not sea2QuestCanContinue() then return false end
    clearFarmTarget()
    setSea2QuestStatus("Mở Biển 2: đang đến " .. label)
    return toTarget(targetCFrame)
end

local function touchKeyToDoor(key, door)
    if not key or not door then return end
    local handle = key:FindFirstChild("Handle") or key:FindFirstChildWhichIsA("BasePart")
    local char = Player.Character
    local rootPart = char and char:FindFirstChild("HumanoidRootPart")
    if handle and type(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(handle, door, 0)
            task.wait(0.1)
            firetouchinterest(handle, door, 1)
        end)
    end
    if rootPart then
        pcall(function()
            rootPart.CFrame = door.CFrame * CFrame.new(0, 1, 0)
            rootPart.AssemblyLinearVelocity = Vector3.zero
        end)
    end
end

local function tryTravelDressrosa()
    if os.clock() - lastTravelAttempt < 4 then return end
    lastTravelAttempt = os.clock()
    clearFarmTarget()
    saveTeleportState()

    -- Bước 3/4 bắt buộc của Blox Fruits: sau khi hạ Ice Admiral, báo lại Military Detective rồi mới gọi TravelDressrosa!
    setSea2QuestStatus("Mở Biển 2 (Bước 3/4): báo cáo Military Detective & mở cổng Biển 2...", "report_detective")
    invokeSea2Remote("DressrosaQuestProgress", "Detective")
    invokeSea2Remote("DressrosaQuestProgress", "Dressrosa")
    task.wait(0.45)

    setSea2QuestStatus("Mở Biển 2 (Bước 4/4): đã mở khóa! Đang chuyển sang Biển 2...", "travel")
    invokeSea2Remote("TravelDressrosa")
    task.wait(2.2)

    -- Nếu server yêu cầu đứng gần Military Detective trước khi mở khóa Experienced Captain
    if WorldSea == 1 and sea2QuestCanContinue() and not reportedBossKillToDetective then
        reportedBossKillToDetective = true
        local detPos = WorldResolver.FindLiveNpcPos("Military Detective", SEA2_POINTS.Detective.Position, false, "Prison")
        local detCF = detPos and CFrame.new(detPos) or SEA2_POINTS.Detective
        if travelSea2Quest("Military Detective (Prison — xác nhận xong Boss)", detCF) then
            invokeSea2Remote("DressrosaQuestProgress", "Detective")
            invokeSea2Remote("DressrosaQuestProgress", "Dressrosa")
            task.wait(0.6)
        end
    end

    -- Nếu server yêu cầu đứng gần Experienced Captain (Middle Town — ngoài bến tàu, KHÔNG phải nhà robloxmecha), bay tới rồi dò lại NPC thật!
    if WorldSea == 1 and sea2QuestCanContinue() then
        local capPos = WorldResolver.FindLiveNpcPos("Experienced Captain", SEA2_POINTS.ExperiencedCaptain.Position, false, "Middle Town")
        local capCF = capPos and CFrame.new(capPos) or SEA2_POINTS.ExperiencedCaptain
        if travelSea2Quest("Experienced Captain (bến tàu Middle Town)", capCF) then
            task.wait(0.45)
            local liveCap = WorldResolver.FindLiveNpcPos("Experienced Captain", SEA2_POINTS.ExperiencedCaptain.Position, false, "Middle Town")
            if liveCap and (liveCap - capCF.Position).Magnitude > 15 then
                toTarget(CFrame.new(liveCap))
            end
            saveTeleportState()
            invokeSea2Remote("DressrosaQuestProgress", "Dressrosa")
            invokeSea2Remote("TravelDressrosa")
            task.wait(3)
        end
    end
end

Sea2Quest.ShouldRun = function(level)
    return WorldSea == 1 and (tonumber(level) or getPlayerLevel()) >= 700
end

Sea2Quest.Step = function()
    if not sea2QuestCanContinue() then return false end

    -- 0. Đọc trực tiếp tiến độ từ server — TUYỆT ĐỐI KHÔNG suy đoán progNum == 0 là đã xong boss!
    local progTable = getDressrosaState(false)
    local usedKey = progTable ~= nil and progTable.UsedKey == true
    local killedIceBoss = (progTable ~= nil and progTable.KilledIceBoss == true) or iceAdmiralKilledThisRun

    if killedIceBoss then
        tryTravelDressrosa()
        return true
    end

    -- Bỏ quest farm thường nếu còn tồn tại (có cooldown 4s tránh vòng lặp kẹt)
    if hasClassicQuestGuiVisible() and (os.clock() - lastSea2AbandonAt) >= 4 then
        lastSea2AbandonAt = os.clock()
        setSea2QuestStatus("Mở Biển 2: đang bỏ nhiệm vụ luyện cấp cũ")
        abandonQuest()
        acceptedQuestSignature = nil
        task.wait(0.45)
        return true
    end

    -- Kiểm tra nếu Ice Admiral đang có mặt ngay trước mắt -> đánh luôn!
    local iceAdmiral = findBoss("Ice Admiral")
    if iceAdmiral and (usedKey or iceDoorIsOpen(getIceDoor()) or detectiveNoKeyChecked) then
        iceAdmiralEngaged = true
        setSea2QuestStatus("Mở Biển 2 (Bước 3/4): đang đánh Ice Admiral!", "fight_boss")
        equipWeapon(_G.SelectWeapon)
        engageTarget(iceAdmiral, iceAdmiral.Name, _G.SelectWeapon, true)
        return true
    end

    -- Bước 1: Chưa mở cửa băng và chưa có Key -> gặp Military Detective (Prison) lấy Key!
    local key = findSea2Tool("Key")
    local door = getIceDoor()
    local doorOpened = usedKey or iceDoorIsOpen(door)

    if not doorOpened and not key and not detectiveNoKeyChecked then
        -- Thử gọi từ xa trước; nếu chưa nhận được Key thì bay thẳng sang Prison gặp Military Detective!
        if os.clock() - lastDetectiveAttempt >= 2.5 then
            lastDetectiveAttempt = os.clock()
            setSea2QuestStatus("Mở Biển 2 (Bước 1/4): đang nhận Chìa Khóa từ Military Detective (Prison)", "detective")
            invokeSea2Remote("DressrosaQuestProgress", "Detective")
            task.wait(0.6)
            key = findSea2Tool("Key")
            if key then
                lastProgressCheck = -math.huge
                return true
            end
        end

        local detPos = WorldResolver.FindLiveNpcPos("Military Detective", SEA2_POINTS.Detective.Position, false, "Prison")
        local detCF = detPos and CFrame.new(detPos) or SEA2_POINTS.Detective
        if travelSea2Quest("Military Detective (Prison)", detCF) then
            task.wait(0.4)
            local liveDet = WorldResolver.FindLiveNpcPos("Military Detective", SEA2_POINTS.Detective.Position, false, "Prison")
            if liveDet and (liveDet - detCF.Position).Magnitude > 20 then
                toTarget(CFrame.new(liveDet))
            end
            invokeSea2Remote("DressrosaQuestProgress", "Detective")
            lastProgressCheck = -math.huge
            task.wait(0.8)
            -- Nếu đã gặp Detective tại Prison mà không nhận Key -> kiểm tra bảng tiến độ (có thể cửa băng đã mở từ trước!)
            if not findSea2Tool("Key") then
                local ptCheck = getDressrosaState(true)
                if ptCheck == nil or ptCheck.UsedKey == true or ptCheck.TalkedDetective == true then
                    detectiveNoKeyChecked = true
                end
            end
        end
        return true
    end

    -- Bước 2: Đã có Key nhưng cửa Ice Admiral chưa mở -> bay sang Frozen Village để map tải vào rồi mở cửa!
    if not doorOpened and key then
        setSea2QuestStatus("Mở Biển 2 (Bước 2/3): đang mang Chìa Khóa tới cửa Ice Admiral (Frozen Village)", "open_door")
        if os.clock() - lastUseKeyAttempt >= 2 then
            lastUseKeyAttempt = os.clock()
            equipSea2Tool("Key")
            invokeSea2Remote("DressrosaQuestProgress", "UseKey")
        end

        local targetDoorCF
        if door and door:IsA("BasePart") then
            targetDoorCF = door.CFrame + Vector3.new(0, 2, 0)
        else
            local frozenPos = WorldResolver.GetLiveIslandPos("Frozen Village")
            targetDoorCF = frozenPos and CFrame.new(frozenPos + Vector3.new(0, 12, 0)) or SEA2_POINTS.FrozenVillage
        end

        if travelSea2Quest("cửa Ice Admiral (Frozen Village)", targetDoorCF) then
            task.wait(0.45)
            door = getIceDoor()
            key = equipSea2Tool("Key") or key
            invokeSea2Remote("DressrosaQuestProgress", "UseKey")
            if door then
                local hrpDoor = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                if hrpDoor and (hrpDoor.Position - door.Position).Magnitude > 18 then
                    toTarget(door.CFrame + Vector3.new(0, 2, 0))
                end
                touchKeyToDoor(key, door)
            end
            lastProgressCheck = -math.huge
            task.wait(0.8)
        end
        return true
    end

    -- Bước 3: Cửa đã mở -> bay tới phòng Ice Admiral và đánh hạ Ice Admiral!
    iceAdmiral = findBoss("Ice Admiral")
    if iceAdmiral then
        iceAdmiralEngaged = true
        setSea2QuestStatus("Mở Biển 2 (Bước 3/3): đang đánh Ice Admiral!", "fight_boss")
        equipWeapon(_G.SelectWeapon)
        engageTarget(iceAdmiral, iceAdmiral.Name, _G.SelectWeapon, true)
        return true
    end

    if iceAdmiralEngaged then
        iceAdmiralKilledThisRun = true
        lastProgressCheck = -math.huge
        getDressrosaState(true)
        tryTravelDressrosa()
        return true
    end

    clearFarmTarget()
    local roomPos = getIceAdmiralRoomPos(door)
    local roomCF = CFrame.new(roomPos)
    local rootPart = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    if not rootPart or (rootPart.Position - roomPos).Magnitude > 35 then
        travelSea2Quest("phòng Ice Admiral (Frozen Village)", roomCF)
    else
        holdWaitHover(roomPos)
    end
    setSea2QuestStatus("Mở Biển 2 (Bước 3/4): đang chờ Ice Admiral xuất hiện trong hang...", "wait_boss")
    task.wait(0.8)
    return true
end

Sea2Quest.GetStatus = function()
    return lastSea2QuestStatus
end

Sea2Quest.GetDiagnostic = function()
    local pt, rawD = getDressrosaState(true)
    local hasKey = findSea2Tool("Key") ~= nil
    local door = getIceDoor()
    local bossAlive = findBoss("Ice Admiral") ~= nil
    return string.format(
        "Sea %d | Cấp %d\nRawProg(%s): %s | Dressrosa(%s): %s\nTalkedDetective: %s | UsedKey: %s | KilledIceBoss: %s\nCó Key: %s | Cửa mở: %s | Boss có mặt: %s\nTrạng thái: %s",
        WorldSea,
        getPlayerLevel(),
        type(cachedRawProgress),
        tostring(cachedRawProgress),
        type(rawD),
        tostring(rawD),
        tostring(pt and pt.TalkedDetective),
        tostring(pt and pt.UsedKey),
        tostring(pt and pt.KilledIceBoss),
        tostring(hasKey),
        tostring(iceDoorIsOpen(door)),
        tostring(bossAlive),
        tostring(lastSea2QuestStatus)
    )
end
end

-- ====== Tự động mở Sea 3 khi đạt cấp 1500 tại Biển 2 (Bartilo → Trevor/Don Swan → King Red Head/rip_indra → TravelZou) ======
local Sea3Quest = {}
;(function()
local lastSea3QuestStatus = "Chờ đạt cấp 1500 tại Biển 2"
local lastStageNotified = ""
local lastStateCheckAt = -math.huge
local cachedBartilo = nil
local cachedZCheck = nil
local cachedFlamingoAccess = false
local lastTravelZouAt = -math.huge
local lastBeginAttemptAt = -math.huge
local lastTrevorAttemptAt = -math.huge
local lastTrevorWarnAt = -math.huge
local lastBartiloStartAt = -math.huge
local lastBartiloAbandonAt = -math.huge
local bartiloStage1Accepted = false
local lastBartiloCafeVisitAt = -math.huge
local jeremyEngaged = false
local lastDonSwanEntranceAt = -math.huge
local swanPatrolIdx = 1
local lastSwanPatrolStepAt = 0
local donSwanEngaged = false
local donSwanKilledThisRun = false
local kingRedHeadFailCount = 0
local ripIndraEngaged = false

-- Danh sách trái 1M–1.5M phổ thông có thể tự lấy từ kho để đưa Trevor (KHÔNG BAO GIỜ tự lấy trái hiếm/Mythical/Buddha/Portal!)
local CHEAP_1M_FRUITS = {
    "Quake-Quake", "Love-Love", "Spider-Spider", "Sound-Sound", "Pain-Pain", "Creation-Creation",
    "Quake", "Love", "Spider", "Sound", "Pain", "Creation",
}

local ANY_1M_FRUIT_KEYWORDS = {
    "quake", "love", "spider", "sound", "pain", "creation", "phoenix", "portal", "rumble",
    "blizzard", "buddha", "gravity", "mammoth", "t-rex", "dough", "shadow", "venom",
    "control", "spirit", "dragon", "leopard", "kitsune", "gas", "yeti", "lightning", "magnet",
}

local SEA3_POINTS = {
    Bartilo = CFrame.new(-456.289, 73.020, 299.895),
    SwanPirates = CFrame.new(878.0, 122.0, 1235.0),
    SwanPiratesRef = Vector3.new(638.438, 71.770, 918.283),
    Jeremy = CFrame.new(2173.0, 448.0, 853.0),
    ColosseumRoom = CFrame.new(-1836.0, 12.0, 1715.0),
    Trevor = CFrame.new(-288.0, 306.0, 597.0),
    DonSwanEntrance = Vector3.new(2284.912, 15.152, 905.483),
    DonSwanRoom = CFrame.new(2288.0, 20.0, 863.0),
    KingRedHead = CFrame.new(-1836.0, 12.0, 1715.0),
    MrCaptain = CFrame.new(-2410.0, 75.0, -2800.0),
}

local SWAN_PIRATE_PATROL = {
    Vector3.new(878.0, 122.0, 1235.0),
    Vector3.new(985.0, 125.0, 1275.0),
    Vector3.new(775.0, 122.0, 1135.0),
    Vector3.new(1065.367, 137.640, 1324.380),
    Vector3.new(638.438, 75.0, 918.283),
}

local function setSea3Status(message, stageKey)
    lastSea3QuestStatus = tostring(message or "Đang kiểm tra nhiệm vụ mở Biển 3")
    if stageKey and stageKey ~= lastStageNotified then
        lastStageNotified = stageKey
        notify("🌊 Tự động qua Biển 3", lastSea3QuestStatus, 5)
    end
end

local function getSea3CommF()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if commF and commF:IsA("RemoteFunction") then return commF end
    return nil
end

local function invokeSea3Remote(...)
    local commF = getSea3CommF()
    if not commF then return false, "Không tìm thấy RemoteFunction CommF_." end
    local args = table.pack(...)
    return pcall(function()
        return commF:InvokeServer(table.unpack(args, 1, args.n))
    end)
end

local function sea3CanContinue()
    if WorldSea ~= 2 then return false end
    if getPlayerLevel() < 1500 then return false end
    return (_G.AutoSea3Quest and modeCanMove("sea3"))
        or (_G.AutoFarmLevel and modeCanMove("level"))
end

local function travelSea3(label, targetCFrame, earlyStopCheck)
    if not sea3CanContinue() then return false end
    clearFarmTarget()
    setSea3Status("Mở Biển 3: đang đến " .. label)
    return toTarget(targetCFrame, earlyStopCheck)
end

local function isBartiloSwanQuestActive()
    if not hasClassicQuestGuiVisible() then return false end
    if bartiloStage1Accepted then return true end
    local qText = getActiveQuestText()
    if qText == "" then return true end
    if qText:find("swan", 1, true)
        or qText:find("50", 1, true)
        or qText:find("bartilo", 1, true)
        or qText:find("thiên nga", 1, true)
        or qText:find("nga", 1, true) then
        bartiloStage1Accepted = true
        return true
    end
    return false
end

local function ensureBartiloStage1Quest()
    -- Đã có nhiệm vụ Bartilo (50 Swan Pirates) trên HUD -> TUYỆT ĐỐI không bỏ NV, không bay về Café!
    if isBartiloSwanQuestActive() then
        return true
    end

    -- Nếu trên HUD đang dính nhiệm vụ cũ không phải Bartilo (VD: Water Fighter / Triệu Phú Cướp Biển) -> hủy 1 lần rồi nhận lại
    if hasClassicQuestGuiVisible() and (os.clock() - lastBartiloAbandonAt) >= 4 then
        lastBartiloAbandonAt = os.clock()
        bartiloStage1Accepted = false
        setSea3Status("Mở Biển 3: đang hủy nhiệm vụ cũ để nhận Bartilo (50 Swan Pirates)")
        abandonQuest()
        acceptedQuestSignature = nil
        task.wait(0.35)
    end

    if isBartiloSwanQuestActive() then
        return true
    end

    if (os.clock() - lastBartiloStartAt) < 4.0 then
        return false
    end
    lastBartiloStartAt = os.clock()

    -- 1. Thử nhận BartiloQuest #1 từ xa trước (không làm gián đoạn vị trí bãi farm!)
    invokeSea3Remote("BartiloQuestProgress", "Bartilo")
    invokeSea3Remote("StartQuest", "BartiloQuest", 1)
    task.wait(0.45)
    if hasClassicQuestGuiVisible() then
        bartiloStage1Accepted = true
        return true
    end

    -- 2. Chỉ bay về Café gặp Bartilo nếu nhận từ xa thất bại và đã qua 60s kể từ lần ghé Café trước
    if (os.clock() - lastBartiloCafeVisitAt) >= 60 then
        local bartPos = WorldResolver.FindExactNamedNpcPos("Bartilo", SEA3_POINTS.Bartilo.Position)
        local bartCF = bartPos and CFrame.new(bartPos) or SEA3_POINTS.Bartilo
        if travelSea3("NPC Bartilo trong Café (nhận NV 50 Swan Pirates)", bartCF) then
            task.wait(0.35)
            local liveBart = WorldResolver.FindExactNamedNpcPos("Bartilo", SEA3_POINTS.Bartilo.Position)
            if liveBart and (liveBart - bartCF.Position).Magnitude > 18 then
                toTarget(CFrame.new(liveBart))
                task.wait(0.25)
            end
            for _ = 1, 2 do
                if not sea3CanContinue() then return false end
                invokeSea3Remote("BartiloQuestProgress", "Bartilo")
                invokeSea3Remote("StartQuest", "BartiloQuest", 1)
                task.wait(0.45)
                if hasClassicQuestGuiVisible() then
                    bartiloStage1Accepted = true
                    lastBartiloCafeVisitAt = os.clock()
                    return true
                end
            end
            lastBartiloCafeVisitAt = os.clock()
            lastStateCheckAt = -math.huge
        end
    end
    return isBartiloSwanQuestActive()
end

local function refreshSea3State(force)
    if not force and (os.clock() - lastStateCheckAt) < 3.0 then
        return cachedZCheck, cachedBartilo, cachedFlamingoAccess
    end
    lastStateCheckAt = os.clock()

    local okZ, resZ = invokeSea3Remote("ZQuestProgress", "Check")
    cachedZCheck = okZ and resZ or nil

    local okB, resB = invokeSea3Remote("BartiloQuestProgress", "Bartilo")
    cachedBartilo = okB and tonumber(resB) or nil

    local okU, resU = invokeSea3Remote("GetUnlockables")
    if okU and type(resU) == "table" then
        cachedFlamingoAccess = (resU.FlamingoAccess == true)
    end
    return cachedZCheck, cachedBartilo, cachedFlamingoAccess
end

local function findHeld1MFruit()
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({char, bp}) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    if low:find("fruit", 1, true) then
                        for _, kw in ipairs(ANY_1M_FRUIT_KEYWORDS) do
                            if low:find(kw, 1, true) then
                                return item
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function tryLoadCheap1MFruitFromInventory()
    local ok, inv = invokeSea3Remote("getInventory")
    if not ok or type(inv) ~= "table" then return nil end
    for _, wanted in ipairs(CHEAP_1M_FRUITS) do
        local lowWanted = string.lower(wanted)
        for _, entry in pairs(inv) do
            if type(entry) == "table" and entry.Type == "Blox Fruit" then
                local eName = tostring(entry.Name or "")
                local lowE = string.lower(eName)
                if lowE == lowWanted or lowE:find(lowWanted, 1, true) then
                    -- Tạm khóa Auto Cất Trái để FruitStorage không cất ngược lại trước khi kịp đưa cho Trevor!
                    RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 25
                    invokeSea3Remote("LoadFruit", eName)
                    task.wait(0.6)
                    local loaded = findHeld1MFruit()
                    if loaded then return loaded end
                end
            end
        end
    end
    return nil
end

local function solveColosseumPlates()
    setSea3Status("Mở Biển 3 (Bước 3/5): đang giải mật mã 8 phiến đá Colosseum (Bartilo)", "colosseum_plates")
    -- Thử gửi hoàn thành trực tiếp trước
    invokeSea3Remote("BartiloQuestProgress", "DidPlates")
    task.wait(0.5)
    local _, bNow = refreshSea3State(true)
    if bNow == 3 then return true end

    if not travelSea3("hầm Colosseum (giải mã Bartilo)", SEA3_POINTS.ColosseumRoom) then return false end
    task.wait(0.5)

    local map = Workspace:FindFirstChild("Map")
    local dressrosa = map and map:FindFirstChild("Dressrosa")
    local plates = (dressrosa and (dressrosa:FindFirstChild("QuestPlates") or dressrosa:FindFirstChild("BartiloPlates")))
        or (map and map:FindFirstChild("QuestPlates", true))
    if plates then
        local clickFn = (getgenv and getgenv().fireclickdetector) or _G.fireclickdetector
        -- Thứ tự chuẩn 8 ký tự trên bàn Mansion: Y -> M -> ∞ -> C -> S -> M -> F -> N (Plate1..Plate8)
        for idx = 1, 8 do
            if not sea3CanContinue() then return false end
            local plate = plates:FindFirstChild("Plate" .. idx)
            if plate then
                local part = plate:IsA("BasePart") and plate or plate:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    -- Dùng Vector3 world-up (KHÔNG nhân part.CFrame xoay ngang tường!) để đứng đúng ngay trước phiến đá tường
                    toTarget(CFrame.new(part.Position + Vector3.new(0, 1.5, 0)))
                    local cd = plate:FindFirstChildWhichIsA("ClickDetector", true)
                    if cd and type(clickFn) == "function" then
                        pcall(function() clickFn(cd) end)
                    end
                    local char = Player.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if hrp and type(firetouchinterest) == "function" then
                        pcall(function()
                            firetouchinterest(hrp, part, 0)
                            task.wait(0.08)
                            firetouchinterest(hrp, part, 1)
                        end)
                    end
                    task.wait(0.35)
                end
            end
        end
    end

    invokeSea3Remote("BartiloQuestProgress", "DidPlates")
    lastStateCheckAt = -math.huge
    task.wait(0.6)
    return true
end

local function tryTravelZou()
    if (os.clock() - lastTravelZouAt) < 4 then return end
    lastTravelZouAt = os.clock()
    clearFarmTarget()
    saveTeleportState()
    setSea3Status("Mở Biển 3 (Bước 5/5): đã hoàn thành rip_indra! Đang chuyển sang Biển 3...", "travel_sea3")
    invokeSea3Remote("TravelZou")
    task.wait(2.4)

    if WorldSea == 2 and sea3CanContinue() then
        local capPos = WorldResolver.FindExactNamedNpcPos("Mr. Captain", SEA3_POINTS.MrCaptain.Position)
        local capCF = capPos and CFrame.new(capPos) or SEA3_POINTS.MrCaptain
        if travelSea3("Mr. Captain (bến tàu Green Zone)", capCF) then
            task.wait(0.45)
            local liveCap = WorldResolver.FindExactNamedNpcPos("Mr. Captain", SEA3_POINTS.MrCaptain.Position)
            if liveCap and (liveCap - capCF.Position).Magnitude > 15 then
                toTarget(CFrame.new(liveCap))
            end
            saveTeleportState()
            invokeSea3Remote("TravelZou")
            task.wait(3)
        end
    end
end

Sea3Quest.ShouldRun = function(level)
    return WorldSea == 2 and (tonumber(level) or getPlayerLevel()) >= 1500
end

Sea3Quest.Step = function()
    if not sea3CanContinue() then return false end

    -- 0. Kiểm tra trực tiếp tiến độ từ server (ZQuestProgress, Bartilo, FlamingoAccess)
    local zCheck, bartiloStep, hasFlamingo = refreshSea3State(false)

    -- Đã hoàn thành rip_indra -> chuyển thẳng sang Biển 3!
    if zCheck == 1 or tostring(zCheck) == "1" then
        tryTravelZou()
        return true
    end

    -- Nếu đang ở trong đấu trường và boss rip_indra đang có mặt -> đánh hạ rip_indra ngay lập tức!
    local ripIndra = findBoss("rip_indra", false)
    if ripIndra then
        ripIndraEngaged = true
        setSea3Status("Mở Biển 3 (Bước 5/5): đang đánh boss rip_indra!", "fight_indra")
        equipWeapon(_G.SelectWeapon)
        engageTarget(ripIndra, ripIndra.Name, _G.SelectWeapon, true)
        return true
    elseif ripIndraEngaged then
        ripIndraEngaged = false
        task.wait(1.5) -- Chờ cutscene rip_indra (50% máu) hoàn tất & dịch chuyển về Biển 2
        lastStateCheckAt = -math.huge
        local zNow = refreshSea3State(true)
        if zNow == 1 or tostring(zNow) == "1" then
            tryTravelZou()
            return true
        end
    end

    -- Bước 1–3: Hoàn thành chuỗi Bartilo Quest nếu chưa xong (bartiloStep < 3)
    if bartiloStep ~= nil and bartiloStep < 3 then
        if bartiloStep == 0 then
            setSea3Status("Mở Biển 3 (Bước 1/5): nhiệm vụ Bartilo — đánh 50 Swan Pirates", "bartilo_swans")
            -- Nếu vừa xong 50/50 Swan Pirates (HUD vừa tắt) -> kiểm tra ngay tiến độ từ server trước khi nhận lại!
            if bartiloStage1Accepted and not hasClassicQuestGuiVisible() then
                bartiloStage1Accepted = false
                local _, bFresh = refreshSea3State(true)
                if bFresh and bFresh >= 1 then
                    return true
                end
            end
            -- Chỉ kiểm tra/nhận NV khi chưa nhận trên HUD; khi đã nhận rồi thì ở nguyên bãi farm Swan Pirate!
            if not isBartiloSwanQuestActive() then
                ensureBartiloStage1Quest()
                if not sea3CanContinue() then return false end
            end

            local anchor, isLiveAnchor = WorldResolver.GetLiveMobAnchor(
                "Swan Pirate",
                SEA3_POINTS.SwanPirates.Position,
                false,
                "Kingdom of Rose",
                SEA3_POINTS.SwanPiratesRef
            )
            anchor = anchor or SEA3_POINTS.SwanPirates.Position

            local swanMob = findMob("Swan Pirate", false, anchor) or findMob("Swan Pirate", false)
            if swanMob then
                swanPatrolIdx = 1
                engageTarget(swanMob, swanMob.Name, _G.SelectWeapon)
            else
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local destPos = anchor
                if not isLiveAnchor or (hrp and (hrp.Position - anchor).Magnitude <= 65) then
                    destPos = SWAN_PIRATE_PATROL[swanPatrolIdx] or SEA3_POINTS.SwanPirates.Position
                    if hrp and (hrp.Position - destPos).Magnitude <= 50 and (os.clock() - lastSwanPatrolStepAt) >= 2.0 then
                        lastSwanPatrolStepAt = os.clock()
                        swanPatrolIdx = (swanPatrolIdx % #SWAN_PIRATE_PATROL) + 1
                        destPos = SWAN_PIRATE_PATROL[swanPatrolIdx]
                    end
                end
                local safePos = WorldResolver.EnsureSafeAboveWater(destPos, false, 16)
                travelSea3("bãi Swan Pirate (Bartilo)", CFrame.new(safePos), function()
                    return (not sea3CanContinue()) or (findMob("Swan Pirate", false) ~= nil)
                end)
                task.wait(0.25)
            end
            return true
        elseif bartiloStep == 1 then
            bartiloStage1Accepted = false
            -- Bước 2 Bartilo (Jeremy) KHÔNG có khung BartiloQuest #2 trên HUD -> tuyệt đối KHÔNG bay về Café giữa lúc đánh Boss!
            local jeremy = findBoss("Jeremy", false)
            if jeremy then
                jeremyEngaged = true
                setSea3Status("Mở Biển 3 (Bước 2/5): đang đánh boss Jeremy (Bartilo)", "bartilo_jeremy")
                equipWeapon(_G.SelectWeapon)
                engageTarget(jeremy, jeremy.Name, _G.SelectWeapon, true)
                return true
            elseif jeremyEngaged then
                jeremyEngaged = false
                lastStateCheckAt = -math.huge
                refreshSea3State(true)
                return true
            end

            setSea3Status("Mở Biển 3 (Bước 2/5): nhiệm vụ Bartilo — tìm boss Jeremy", "bartilo_jeremy")
            local jeremySpawned = findBoss("Jeremy", true) ~= nil
            local jPos = WorldResolver.GetLiveBossPos("Jeremy", SEA3_POINTS.Jeremy.Position) or SEA3_POINTS.Jeremy.Position
            local safeJ = WorldResolver.EnsureSafeAboveWater(jPos, false, 18)
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if jeremySpawned or not hrp or (hrp.Position - safeJ).Magnitude > 45 then
                travelSea3("đồi boss Jeremy (Bartilo)", CFrame.new(safeJ), function()
                    return (not sea3CanContinue()) or (findBoss("Jeremy", false) ~= nil)
                end)
            else
                setSea3Status("Mở Biển 3 (Bước 2/5): đang chờ boss Jeremy hồi sinh (có thể đổi server cho nhanh)...", "wait_jeremy")
                holdWaitHover(safeJ)
            end
            task.wait(0.6)
            return true
        elseif bartiloStep == 2 then
            jeremyEngaged = false
            solveColosseumPlates()
            return true
        end
    end

    -- Bước 4A: Mở phòng Don Swan bằng Trevor (cần đưa 1 trái ≥ 1.000.000 Beli)
    if not hasFlamingo then
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 20
        local fruit = findHeld1MFruit() or tryLoadCheap1MFruitFromInventory()
        if not fruit then
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
            if (os.clock() - lastTrevorWarnAt) >= 15 then
                lastTrevorWarnAt = os.clock()
                notify(
                    "🌊 Cần trái ≥ 1M Beli cho Trevor",
                    "Hãy cầm sẵn 1 Trái Ác Quỷ giá từ 1.000.000 Beli (VD: Quake / Love / Spider) trên tay hoặc trong kho để tự đưa Trevor mở phòng Don Swan!",
                    8
                )
            end
            setSea3Status("Mở Biển 3 (Bước 4/5): chờ trái ≥ 1.000.000 Beli trên tay/kho để đưa Trevor (Mansion)")
            task.wait(1.5)
            return true
        end

        setSea3Status("Mở Biển 3 (Bước 4/5): mang " .. fruit.Name .. " cho Trevor mở phòng Don Swan", "trevor_fruit")
        local trevorPos = WorldResolver.FindExactNamedNpcPos("Trevor", SEA3_POINTS.Trevor.Position)
        local trevorCF = trevorPos and CFrame.new(trevorPos) or SEA3_POINTS.Trevor
        if travelSea3("Trevor (Mansion)", trevorCF) then
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 15
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and fruit.Parent ~= char then
                pcall(function() hum:EquipTool(fruit) end)
                task.wait(0.25)
            end
            if (os.clock() - lastTrevorAttemptAt) >= 2 then
                lastTrevorAttemptAt = os.clock()
                invokeSea3Remote("TalkTrevor", "1")
                invokeSea3Remote("TalkTrevor", "2")
                invokeSea3Remote("TalkTrevor", "3")
                lastStateCheckAt = -math.huge
            end
            task.wait(0.8)
        end
        return true
    end

    -- Bước 4B / 5: Chỉ sang gặp King Red Head sau khi THẬT SỰ đã hạ Don Swan (KHÔNG dùng zCheck == 0 vì zCheck == 0 là chưa xong rip_indra!)
    if donSwanKilledThisRun then
        -- Thử gọi vào đấu trường rip_indra qua King Red Head
        if (os.clock() - lastBeginAttemptAt) >= 4.0 then
            lastBeginAttemptAt = os.clock()
            setSea3Status("Mở Biển 3 (Bước 5/5): nói chuyện với King Red Head vào đấu trường rip_indra", "king_red_head")
            invokeSea3Remote("ZQuestProgress", "Begin")
            task.wait(1.8)
            if findBoss("rip_indra", false) then
                kingRedHeadFailCount = 0
                return true
            end
        end
        local krhPos = WorldResolver.FindExactNamedNpcPos("King Red Head", SEA3_POINTS.KingRedHead.Position)
        local krhCF = krhPos and CFrame.new(krhPos) or SEA3_POINTS.KingRedHead
        if travelSea3("King Red Head (hầm Colosseum)", krhCF) then
            invokeSea3Remote("ZQuestProgress", "Begin")
            lastStateCheckAt = -math.huge
            task.wait(1.8)
            if findBoss("rip_indra", false) then
                kingRedHeadFailCount = 0
                return true
            end
            kingRedHeadFailCount = kingRedHeadFailCount + 1
            -- Nếu gọi King Red Head 3 lần mà vẫn chưa vào đấu trường rip_indra -> quay lại kiểm tra/đánh Don Swan!
            if kingRedHeadFailCount >= 3 then
                kingRedHeadFailCount = 0
                donSwanKilledThisRun = false
                setSea3Status("Chưa vào được đấu trường rip_indra → quay lại phòng đánh Don Swan!", "retry_donswan")
            end
        end
        return true
    end

    -- Đang đánh boss Don Swan -> đánh liên tục tới khi hạ xong, KHÔNG gọi remote cắt ngang giữa trận!
    local donSwan = findBoss("Don Swan", false)
    if donSwan then
        donSwanEngaged = true
        setSea3Status("Mở Biển 3 (Bước 4/5): đang đánh boss Don Swan!", "fight_donswan")
        equipWeapon(_G.SelectWeapon)
        engageTarget(donSwan, donSwan.Name, _G.SelectWeapon)
        return true
    elseif donSwanEngaged then
        donSwanEngaged = false
        donSwanKilledThisRun = true
        kingRedHeadFailCount = 0
        lastBeginAttemptAt = -math.huge
        setSea3Status("Đã hạ Don Swan! Chuyển sang gặp King Red Head đánh rip_indra...", "donswan_done")
        return true
    end

    -- Thử kiểm tra 1 lần mỗi 15s xem có thể vào thẳng rip_indra không (chỉ xác nhận khi rip_indra THẬT sự xuất hiện trong workspace.Enemies!)
    if (os.clock() - lastBeginAttemptAt) >= 15 then
        lastBeginAttemptAt = os.clock()
        invokeSea3Remote("ZQuestProgress", "Begin")
        task.wait(1.0)
        if findBoss("rip_indra", false) then
            donSwanKilledThisRun = true
            return true
        end
    end

    -- Bay / dịch chuyển vào phòng Don Swan qua cổng Mansion để đánh Boss Don Swan!
    clearFarmTarget()
    local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp or (hrp.Position - SEA3_POINTS.DonSwanRoom.Position).Magnitude > 180 then
        if (os.clock() - lastDonSwanEntranceAt) >= 4 then
            lastDonSwanEntranceAt = os.clock()
            invokeSea3Remote("requestEntrance", SEA3_POINTS.DonSwanEntrance)
            task.wait(0.8)
        end
        hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp or (hrp.Position - SEA3_POINTS.DonSwanRoom.Position).Magnitude > 120 then
            travelSea3("phòng Don Swan (Mansion)", SEA3_POINTS.DonSwanRoom, function()
                return (not sea3CanContinue()) or (findBoss("Don Swan", false) ~= nil)
            end)
        end
    else
        holdWaitHover(SEA3_POINTS.DonSwanRoom.Position)
    end
    setSea3Status("Mở Biển 3 (Bước 4/5): đang chờ boss Don Swan xuất hiện (có thể đổi server cho nhanh)...", "wait_donswan")
    task.wait(0.8)
    return true
end

Sea3Quest.GetStatus = function()
    return lastSea3QuestStatus
end

Sea3Quest.GetDiagnostic = function()
    local zCheck, bartiloStep, hasFlamingo = refreshSea3State(true)
    local swanNearby = findMob("Swan Pirate", false) ~= nil
    local jeremyAlive = findBoss("Jeremy", true) ~= nil
    local donSwanAlive = findBoss("Don Swan", true) ~= nil
    local indraAlive = findBoss("rip_indra", true) ~= nil
    local questHud = hasClassicQuestGuiVisible() and "Đang nhận" or "Chưa nhận"
    return string.format(
        "Sea %d | Cấp %d | NV HUD: %s\nBartilo: %s/3 | Swan Pirate gần: %s | Jeremy: %s\nMở phòng Don Swan (Trevor): %s | Don Swan: %s\nZQuestProgress(Check): %s | rip_indra: %s\nTrạng thái: %s",
        WorldSea,
        getPlayerLevel(),
        questHud,
        tostring(bartiloStep),
        tostring(swanNearby),
        tostring(jeremyAlive),
        tostring(hasFlamingo),
        tostring(donSwanAlive),
        tostring(zCheck),
        tostring(indraAlive),
        tostring(lastSea3QuestStatus)
    )
end
end)()
-- ====== Tự động làm Saber Puzzle để mở khóa điều kiện Haki Quan Sát (tương thích StreamingEnabled + Update 30) ======
local SaberQuest = {}
do
local lastSaberQuestStatus = "Chờ bật Tự động làm Saber Puzzle"
local saberCompletionNotified = false
local lastSaberInventoryCheck = -math.huge
local cachedSaberOwned = false
local lastSaberProgressCheck = -math.huge
local cachedSaberProg = nil
local lastSaberStageNotified = ""
local platesDoneLocal = false

local SABER_POINTS = {
    JungleStart = CFrame.new(-1612.559, 38.0, 148.720),
    Torch = CFrame.new(-1610.008, 14.0, 164.002),
    BurnWall = CFrame.new(1114.615, 16.0, 4350.228),
    Water = CFrame.new(1397.229, 39.0, -1320.852),
    SickMan = CFrame.new(1458.543, 90.0, -1390.349),
    RichMan = CFrame.new(-910.980, 18.0, 4078.146),
    MobLeader = CFrame.new(-2852.902, 18.0, 5367.724),
    RelicSlot = CFrame.new(-1405.420, 32.0, 5.624),
    SaberExpert = CFrame.new(-1458.895, 32.0, -50.634),
}

local function setSaberQuestStatus(message, stageKey)
    lastSaberQuestStatus = tostring(message or "Đang kiểm tra tiến độ Saber Puzzle")
    if stageKey and stageKey ~= lastSaberStageNotified then
        lastSaberStageNotified = stageKey
        notify("⚔️ Saber Puzzle", lastSaberQuestStatus, 5)
    end
end

local function getSaberCommF()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if commF and commF:IsA("RemoteFunction") then return commF end
    return nil
end

local function invokeSaberProgress(action, ...)
    local commF = getSaberCommF()
    if not commF then return false, "Không tìm thấy RemoteFunction CommF_." end
    if action == nil then
        return pcall(function() return commF:InvokeServer("ProQuestProgress") end)
    end
    local args = table.pack(...)
    return pcall(function()
        return commF:InvokeServer("ProQuestProgress", action, table.unpack(args, 1, args.n))
    end)
end

local function getServerSaberProgress(force)
    if not force and os.clock() - lastSaberProgressCheck < 1.5 then
        return cachedSaberProg
    end
    lastSaberProgressCheck = os.clock()
    local ok, res = invokeSaberProgress()
    cachedSaberProg = (ok and type(res) == "table") and res or nil
    return cachedSaberProg
end

local function findQuestTool(toolName)
    local character = Player.Character
    local backpack = Player:FindFirstChildOfClass("Backpack")
    local lowW = string.lower(toolName)
    for _, container in ipairs({character, backpack}) do
        if container then
            local exact = container:FindFirstChild(toolName)
            if exact and exact:IsA("Tool") then return exact end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and string.lower(item.Name):find(lowW, 1, true) then
                    return item
                end
            end
        end
    end
    return nil
end

local function equipQuestTool(toolName)
    local tool = findQuestTool(toolName)
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not tool or not humanoid then return nil end
    if tool.Parent ~= character then
        pcall(function() humanoid:EquipTool(tool) end)
        task.wait(0.18)
    end
    return findQuestTool(toolName) or tool
end

local function inventoryContainsSaber(inventory)
    if type(inventory) ~= "table" then return false end
    for _, entry in pairs(inventory) do
        if type(entry) == "table" then
            local name = entry.Name or entry.name
            if name == "Saber" then return true end
        elseif tostring(entry) == "Saber" then
            return true
        end
    end
    return false
end

local function playerOwnsSaber()
    if findQuestTool("Saber") then
        cachedSaberOwned = true
        return true
    end
    if cachedSaberOwned then return true end
    if os.clock() - lastSaberInventoryCheck < 18 then return false end
    lastSaberInventoryCheck = os.clock()
    local ok, inventory = safeCommF("getInventoryWeapons")
    cachedSaberOwned = ok and inventoryContainsSaber(inventory) or false
    return cachedSaberOwned
end

local function resolveQuestPart(object)
    if not object then return nil end
    if object:IsA("BasePart") then return object end
    if object:IsA("Model") and object.PrimaryPart then return object.PrimaryPart end
    return object:FindFirstChildWhichIsA("BasePart", true)
end

local function questPartIsOpen(part)
    return part ~= nil and (part.CanCollide == false or part.Transparency >= 0.9)
end

local function getIslandMapFolder(names)
    local map = workspace:FindFirstChild("Map")
    if not map then return nil end
    for _, n in ipairs(names) do
        local f = map:FindFirstChild(n)
        if f then return f end
    end
    return nil
end

local function touchQuestPart(part, tool)
    if not part then return false end
    local character = Player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if not rootPart then return false end
    local toolHandle = tool and (tool:FindFirstChild("Handle") or resolveQuestPart(tool))
    local toucher = toolHandle or rootPart
    if type(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(toucher, part, 0)
            task.wait(0.1)
            firetouchinterest(toucher, part, 1)
        end)
    end
    pcall(function()
        rootPart.CFrame = part.CFrame * CFrame.new(0, 2, 0)
        rootPart.AssemblyLinearVelocity = Vector3.zero
    end)
    return true
end

local function travelSaberQuest(label, targetCFrame)
    if not _G.AutoSaberQuest or not modeCanMove("saber") then return false end
    clearFarmTarget()
    setSaberQuestStatus("Đang đến " .. label)
    return toTarget(targetCFrame)
end

local function finishSaberQuest()
    _G.AutoSaberQuest = false
    stopFarmMovement()
    setSaberQuestStatus("Hoàn thành: đã sở hữu Saber; có thể mua Haki Quan Sát khi đủ cấp 300 và 750.000 Beli.")
    if not saberCompletionNotified then
        saberCompletionNotified = true
        notify(
            "Saber Puzzle hoàn thành",
            "Đã nhận Saber. Khi đạt cấp 300 và có 750.000 Beli, hãy bấm Mua Haki Quan Sát.",
            8
        )
    end
end

local function pressJunglePlates()
    -- Bay tới Jungle trước để Map.Jungle tải xong (không bao giờ chờ cả Desert!)
    local junglePos = WorldResolver.GetLiveIslandPos("Jungle")
    local startCF = junglePos and CFrame.new(junglePos + Vector3.new(0, 20, 0)) or SABER_POINTS.JungleStart
    local jungle = getIslandMapFolder({"Jungle"})
    if not jungle then
        if not travelSaberQuest("Jungle (5 nút Saber)", startCF) then return false end
        task.wait(0.5)
        jungle = getIslandMapFolder({"Jungle"})
    end
    local plates = jungle and jungle:FindFirstChild("QuestPlates")
    if not plates then
        -- Thử gọi GetTorch luôn phòng trường hợp cửa đã mở sẵn hoặc cấu trúc Update 30 khác
        invokeSaberProgress("GetTorch")
        platesDoneLocal = true
        task.wait(0.5)
        return true
    end
    local plateDoor = resolveQuestPart(plates:FindFirstChild("Door"))
    if questPartIsOpen(plateDoor) then
        platesDoneLocal = true
        return true
    end

    setSaberQuestStatus("Bước 1/6: Đang kích hoạt 5 nút tại Jungle", "plates")
    for index = 1, 5 do
        if not _G.AutoSaberQuest or not modeCanMove("saber") then return false end
        local plate = plates:FindFirstChild("Plate" .. index)
        local button = plate and resolveQuestPart(plate:FindFirstChild("Button") or plate)
        if button then
            if not toTarget(button.CFrame * CFrame.new(0, 2, 0)) then return false end
            touchQuestPart(button)
            task.wait(0.35)
        end
    end
    platesDoneLocal = true
    lastSaberProgressCheck = -math.huge
    setSaberQuestStatus("Đã bấm 5 nút Jungle; tiếp tục lấy Đuốc (Torch)", "plates_done")
    task.wait(0.6)
    return true
end

local function handleTorchStage()
    local torch = findQuestTool("Torch")
    if not torch then
        setSaberQuestStatus("Bước 2/6: Đang lấy Đuốc (Torch) tại Jungle", "get_torch")
        invokeSaberProgress("GetTorch")
        task.wait(0.45)
        torch = findQuestTool("Torch")
        if not torch then
            local jungle = getIslandMapFolder({"Jungle"})
            local torchPart = jungle and resolveQuestPart(jungle:FindFirstChild("Torch", true))
            local target = torchPart and (torchPart.CFrame * CFrame.new(0, 2, 0)) or SABER_POINTS.Torch
            if travelSaberQuest("phòng Torch ở Jungle", target) then
                task.wait(0.35)
                jungle = getIslandMapFolder({"Jungle"})
                torchPart = jungle and resolveQuestPart(jungle:FindFirstChild("Torch", true))
                touchQuestPart(torchPart)
                invokeSaberProgress("GetTorch")
                task.wait(0.6)
            end
            return
        end
    end

    -- Có Torch -> bay sang Desert (giờ mới cần tải Desert!), đốt bức tường Burn!
    setSaberQuestStatus("Bước 3/6: Mang Đuốc sang Sa Mạc đốt tường lấy Cup", "burn_wall")
    torch = equipQuestTool("Torch")
    invokeSaberProgress("DestroyTorch")
    local desert = getIslandMapFolder({"Desert"})
    local burnFolder = desert and desert:FindFirstChild("Burn")
    local burnPart = burnFolder and resolveQuestPart(burnFolder:FindFirstChild("Part") or burnFolder)
    local desertIslandPos = WorldResolver.GetLiveIslandPos("Desert")
    local target = (burnPart and (burnPart.CFrame * CFrame.new(0, 2, 0)))
        or (desertIslandPos and CFrame.new(desertIslandPos + Vector3.new(0, 12, 0)))
        or SABER_POINTS.BurnWall
    if travelSaberQuest("bức tường cháy tại Desert", target) then
        task.wait(0.45)
        desert = getIslandMapFolder({"Desert"})
        burnFolder = desert and desert:FindFirstChild("Burn")
        burnPart = burnFolder and resolveQuestPart(burnFolder:FindFirstChild("Part") or burnFolder)
        torch = equipQuestTool("Torch") or torch
        if burnPart then
            toTarget(burnPart.CFrame * CFrame.new(0, 2, 0))
            touchQuestPart(burnPart, torch)
        end
        invokeSaberProgress("DestroyTorch")
        lastSaberProgressCheck = -math.huge
        task.wait(0.8)
    end
end

local function handleSickManStage()
    local cup = findQuestTool("Cup")
    if not cup then
        setSaberQuestStatus("Bước 4/6: Đang lấy Cốc (Cup) tại Sa Mạc", "get_cup")
        invokeSaberProgress("GetCup")
        task.wait(0.5)
        cup = findQuestTool("Cup")
        if not cup then
            local desert = getIslandMapFolder({"Desert"})
            local cupPart = desert and resolveQuestPart(desert:FindFirstChild("Cup", true))
            local target = cupPart and (cupPart.CFrame * CFrame.new(0, 2, 0)) or SABER_POINTS.BurnWall
            if travelSaberQuest("Cup trong căn nhà Desert", target) then
                task.wait(0.4)
                desert = getIslandMapFolder({"Desert"})
                cupPart = desert and resolveQuestPart(desert:FindFirstChild("Cup", true))
                touchQuestPart(cupPart)
                invokeSaberProgress("GetCup")
                task.wait(0.6)
            end
            return
        end
    end

    cup = equipQuestTool("Cup")
    local isFull = cup and (cup:FindFirstChild("Water", true) or cup:FindFirstChild("Liquid", true) or cup:FindFirstChild("Full", true)) ~= nil

    if not isFull then
        setSaberQuestStatus("Bước 4/6: Hứng nước tại Đảo Băng (Frozen Village)", "fill_cup")
        invokeSaberProgress("FillCup", cup)
        task.wait(0.35)
        isFull = cup and (cup:FindFirstChild("Water", true) or cup:FindFirstChild("Liquid", true) or cup:FindFirstChild("Full", true)) ~= nil
        if not isFull then
            if travelSaberQuest("nguồn nước tại Frozen Village", SABER_POINTS.Water) then
                local equippedCup = equipQuestTool("Cup") or cup
                local frozen = getIslandMapFolder({"Frozen Village", "Ice", "Snow"})
                local waterDrop = frozen and frozen:FindFirstChild("Water", true)
                if waterDrop then
                    touchQuestPart(resolveQuestPart(waterDrop), equippedCup)
                end
                invokeSaberProgress("FillCup", equippedCup)
                task.wait(0.8)
            end
            return
        end
    end

    setSaberQuestStatus("Bước 4/6: Đưa nước cho Sick Man (Frozen Village)", "sick_man")
    local sickPos = WorldResolver.FindLiveNpcPos("Sick Man", SABER_POINTS.SickMan.Position, false, "Frozen Village")
    local sickCF = sickPos and CFrame.new(sickPos) or SABER_POINTS.SickMan
    if travelSaberQuest("Sick Man tại Frozen Village", sickCF) then
        local equippedCup = equipQuestTool("Cup") or cup
        invokeSaberProgress("SickMan", equippedCup)
        invokeSaberProgress("SickMan")
        lastSaberProgressCheck = -math.huge
        task.wait(0.7)
    end
end

local function handleRichSonStage(richStatus)
    if richStatus == 0 or tostring(richStatus) == "0" then
        setSaberQuestStatus("Bước 5/6: Đánh Mob Leader tại Mob Island", "mob_leader")
        local mobLeader = findBoss("Mob Leader")
        if mobLeader then
            engageTarget(mobLeader, mobLeader.Name, _G.SelectWeapon, true)
        else
            clearFarmTarget()
            local mlPos = WorldResolver.GetLiveBossPos("Mob Leader", SABER_POINTS.MobLeader.Position)
            travelSaberQuest("Mob Island (Mob Leader)", mlPos and CFrame.new(mlPos) or SABER_POINTS.MobLeader)
            task.wait(0.6)
        end
        return
    end

    setSaberQuestStatus("Bước 5/6: Nói chuyện với Rich Man (Pirate Village) nhận Relic", "rich_man")
    invokeSaberProgress("RichSon")
    task.wait(0.35)
    if findQuestTool("Relic") then
        lastSaberProgressCheck = -math.huge
        return
    end
    local richPos = WorldResolver.FindLiveNpcPos("Rich Man", SABER_POINTS.RichMan.Position, false, "Pirate Village")
    local richCF = richPos and CFrame.new(richPos) or SABER_POINTS.RichMan
    if travelSaberQuest("Rich Man tại Pirate Village", richCF) then
        invokeSaberProgress("RichSon")
        lastSaberProgressCheck = -math.huge
        task.wait(0.7)
    end
end

SaberQuest.Step = function()
    if not _G.AutoSaberQuest then return end
    if WorldSea ~= 1 then
        setSaberQuestStatus("Saber Puzzle chỉ thực hiện tại Biển 1.")
        clearFarmTarget()
        return
    end
    local level = getPlayerLevel()
    if level < 200 then
        setSaberQuestStatus("Cần đạt cấp 200 để làm Saber Puzzle; hiện tại cấp " .. level .. ".")
        clearFarmTarget()
        return
    end
    if playerOwnsSaber() then
        finishSaberQuest()
        return
    end

    -- ĐỌC TRỰC TIẾP TIẾN ĐỘ TỪ SERVER (KHÔNG BAO GIỜ CHỜ CẢ JUNGLE + DESERT CÙNG TẢI!)
    local prog = getServerSaberProgress(false)
    local usedRelic = prog and prog.UsedRelic == true
    local usedTorch = prog and prog.UsedTorch == true

    -- Bước 6: Đã đặt Relic (hoặc phòng Saber Expert đã mở) -> Bay tới Jungle đánh Saber Expert!
    local jungleNow = getIslandMapFolder({"Jungle"})
    local finalFolder = jungleNow and jungleNow:FindFirstChild("Final")
    local finalPart = finalFolder and resolveQuestPart(finalFolder:FindFirstChild("Part") or finalFolder)
    if usedRelic or questPartIsOpen(finalPart) then
        setSaberQuestStatus("Bước 6/6: Đánh trùm Saber Expert tại Jungle!", "saber_expert")
        local saberExpert = findBoss("Saber Expert")
        if saberExpert then
            engageTarget(saberExpert, saberExpert.Name, _G.SelectWeapon, true)
        else
            clearFarmTarget()
            local sePos = WorldResolver.GetLiveBossPos("Saber Expert", SABER_POINTS.SaberExpert.Position)
            travelSaberQuest("phòng Saber Expert (Jungle)", sePos and CFrame.new(sePos) or SABER_POINTS.SaberExpert)
            task.wait(0.6)
        end
        return
    end

    -- Đang cầm Relic -> bay tới Jungle đặt Relic mở phòng Saber Expert
    local relic = findQuestTool("Relic")
    if relic then
        setSaberQuestStatus("Bước 6/6: Mang Relic tới Jungle mở phòng Saber Expert", "place_relic")
        relic = equipQuestTool("Relic")
        if travelSaberQuest("khe đặt Relic tại Jungle", SABER_POINTS.RelicSlot) then
            task.wait(0.35)
            jungleNow = getIslandMapFolder({"Jungle"})
            finalFolder = jungleNow and jungleNow:FindFirstChild("Final")
            finalPart = finalFolder and resolveQuestPart(finalFolder:FindFirstChild("Part") or finalFolder)
            relic = equipQuestTool("Relic") or relic
            touchQuestPart(finalPart, relic)
            invokeSaberProgress("PlaceRelic")
            lastSaberProgressCheck = -math.huge
            task.wait(0.8)
        end
        return
    end

    -- Kiểm tra tiến độ Rich Man / Mob Leader (nếu đã qua bước Sick Man)
    local sickOk, sickStatus = invokeSaberProgress("SickMan")
    local sickDone = sickOk and (sickStatus == 0 or tostring(sickStatus) == "0")
    if sickDone then
        local richOk, richStatus = invokeSaberProgress("RichSon")
        if richOk then
            handleRichSonStage(richStatus)
            return
        end
    end

    -- Nếu đã đốt tường Desert (hoặc đã có Cup trên người) -> làm bước Sick Man
    if usedTorch or findQuestTool("Cup") then
        handleSickManStage()
        return
    end

    -- Nếu đã bấm xong 5 nút Jungle (hoặc đã có Torch trên người) -> lấy Torch & đốt tường Desert
    local platesOpen = platesDoneLocal
    if not platesOpen and jungleNow then
        local plates = jungleNow:FindFirstChild("QuestPlates")
        local plateDoor = plates and resolveQuestPart(plates:FindFirstChild("Door"))
        if questPartIsOpen(plateDoor) then platesOpen = true end
    end
    if platesOpen or findQuestTool("Torch") then
        handleTorchStage()
        return
    end

    -- Bước 1: Bay tới Jungle bấm 5 nút QuestPlates
    pressJunglePlates()
end

SaberQuest.GetStatus = function()
    return lastSaberQuestStatus
end

SaberQuest.PrepareStart = function()
    saberCompletionNotified = false
    cachedSaberOwned = false
    platesDoneLocal = false
    lastSaberStageNotified = ""
    lastSaberInventoryCheck = -math.huge
    lastSaberProgressCheck = -math.huge
    setSaberQuestStatus("Đang kiểm tra tiến độ Saber Puzzle từ server...")
end
end

-- ====== Tự động làm nhiệm vụ & mua Electric V1 (Update 30 — Lower Skylands / Mad Scientist / Missing Lightning Bolt) ======
;(function()
local ElectricV1Quest = {}
local lastElecStatus = "Chờ bật Tự động NV Electric V1"
local lastElecStageNotified = ""
local elecRemoteProbed = false
local talkedToScientist = false
local lightningTurnedIn = false
local lastTravelSea1At = -math.huge
local patrolIndex = 1
local lastPatrolSwitchAt = 0
local lastBeliWarnAt = -math.huge
local scientistAnchorIndex = 1
local anchorWaitStartAt = 0
local anchorFullSweepDone = false
local boltTurnInAttempts = 0
local lastBoltInvCheckAt = 0
local cachedHasBoltInv = false

-- Giữ khóa mục tiêu 1 đám mây bão duy nhất cho tới khi vỡ; tự loại bỏ mây trang trí tĩnh không vỡ sau 6.5s!
local lockedCloudObj = nil
local lockedCloudKind = nil
local lockedCloudSince = 0
local lockedCloudInitSize = 0
local ignoredCloudTargets = setmetatable({}, {__mode = "k"})

local NON_CLOUD_MATERIALS = {
    [Enum.Material.Slate] = true,
    [Enum.Material.Rock] = true,
    [Enum.Material.Cobblestone] = true,
    [Enum.Material.Brick] = true,
    [Enum.Material.Concrete] = true,
    [Enum.Material.Wood] = true,
    [Enum.Material.WoodPlanks] = true,
    [Enum.Material.Grass] = true,
    [Enum.Material.LeafyGrass] = true,
    [Enum.Material.Ground] = true,
    [Enum.Material.Mud] = true,
    [Enum.Material.Sand] = true,
    [Enum.Material.Limestone] = true,
    [Enum.Material.Basalt] = true,
    [Enum.Material.Granite] = true,
    [Enum.Material.Marble] = true,
    [Enum.Material.Pavement] = true,
    [Enum.Material.Metal] = true,
    [Enum.Material.CorrodedMetal] = true,
    [Enum.Material.DiamondPlate] = true,
}

local function getObjectPos(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then
        local hrp = obj:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then return hrp.Position end
        local p = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
        if p then return p.Position end
        local okPiv, piv = pcall(function() return obj:GetPivot() end)
        if okPiv and typeof(piv) == "CFrame" then return piv.Position end
    end
    return nil
end

-- Lấy CHÍNH XÁC tâm đảo Lower Skylands trực tiếp trên server (loại trừ tuyệt đối Upper Skylands Y > 2200!)
local function getLiveLowerSkylandsInfo()
    local center = nil
    local subIslands = {}
    local origin = workspace:FindFirstChild("_WorldOrigin")

    local locations = origin and origin:FindFirstChild("Locations")
    if locations then
        for _, loc in ipairs(locations:GetChildren()) do
            if loc:IsA("BasePart") and loc.Position.Y < 2200 then
                local ln = string.lower(loc.Name)
                if not ln:find("upper", 1, true) and (ln == "skylands" or ln == "lower skylands" or ln == "sky" or ln:find("skyland", 1, true)) then
                    center = loc.Position
                    break
                end
            end
        end
    end

    local spawns = origin and origin:FindFirstChild("EnemySpawns")
    if spawns then
        for _, sp in ipairs(spawns:GetChildren()) do
            local pos = getObjectPos(sp)
            if pos and pos.Y >= 80 and pos.Y < 2000 then
                local ln = string.lower(sp.Name)
                if ln:find("sky bandit", 1, true) or ln:find("dark master", 1, true) then
                    table.insert(subIslands, pos)
                    if not center then center = pos end
                end
            end
        end
    end

    if not center then
        center = Vector3.new(-4860, 715, -2620)
    end
    center = Vector3.new(center.X, math.clamp(center.Y, 180, 1100), center.Z)
    return center, subIslands
end

local function hasSolidGroundAt(pos)
    if not pos then return false, nil end
    local ok, hit = pcall(function()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = Player.Character and { Player.Character } or {}
        return workspace:Raycast(pos + Vector3.new(0, 14, 0), Vector3.new(0, -70, 0), params)
    end)
    if ok and hit and hit.Instance then
        if hit.Material ~= Enum.Material.Water and hit.Position.Y >= 6 then
            return true, hit.Position
        end
    end
    return false, nil
end

-- Quét chân đảo bến tàu (tầng thấp nhất của Skylands Y ≈ 12..110, nơi Mad Scientist đứng sau tảng đá bên trái bến)
local function findLiveSkylandsDockHoverPos(skyCenter)
    local map = workspace:FindFirstChild("Map")
    if map then
        local sumX, sumY, sumZ, count = 0, 0, 0, 0
        for _, folder in ipairs(map:GetChildren()) do
            local fl = string.lower(folder.Name)
            if fl:find("sky", 1, true) and not fl:find("upper", 1, true) then
                local fPos = getObjectPos(folder)
                if (not fPos) or (fPos.Y < 2200 and (Vector3.new(fPos.X, 0, fPos.Z) - Vector3.new(skyCenter.X, 0, skyCenter.Z)).Magnitude <= 2200) then
                    for _, desc in ipairs(folder:GetDescendants()) do
                        if desc:IsA("BasePart") and desc.CanCollide and desc.Material ~= Enum.Material.Water then
                            local p = desc.Position
                            if p.Y >= 10 and p.Y <= 110 and (Vector3.new(p.X, 0, p.Z) - Vector3.new(skyCenter.X, 0, skyCenter.Z)).Magnitude <= 1600 then
                                sumX = sumX + p.X
                                sumY = sumY + p.Y
                                sumZ = sumZ + p.Z
                                count = count + 1
                                if count >= 40 then break end
                            end
                        end
                    end
                end
            end
        end
        if count > 0 then
            return Vector3.new(sumX / count, math.max((sumY / count) + 45, 115), sumZ / count)
        end
    end
    return Vector3.new(skyCenter.X, 130, skyCenter.Z)
end

-- Chỉ dùng 2 điểm neo thực tế ngay trên cột đảo Lower Skylands (KHÔNG bay nhảy 6 tọa độ cũ khắp bản đồ!)
local function getLiveScientistAnchors()
    local skyCenter, subIslands = getLiveLowerSkylandsInfo()
    local dockHover = findLiveSkylandsDockHoverPos(skyCenter)
    local anchors = {
        dockHover,
        Vector3.new(skyCenter.X, math.max(skyCenter.Y + 30, 320), skyCenter.Z),
    }
    if subIslands[1] then
        table.insert(anchors, Vector3.new(subIslands[1].X, math.max(subIslands[1].Y + 35, 220), subIslands[1].Z))
    end
    return anchors
end

-- Vòng tuần tra mây bão gọn & mượt (5 điểm bao quanh đúng viền đảo Lower Skylands thực tế, bán kính <= 300 studs!)
local function getLiveCloudPatrol()
    local skyCenter, subIslands = getLiveLowerSkylandsInfo()
    local baseH = math.clamp(skyCenter.Y + 40, 360, 820)
    local dockHover = findLiveSkylandsDockHoverPos(skyCenter)
    local ring = {
        Vector3.new(dockHover.X, math.max(dockHover.Y + 40, 175), dockHover.Z),
        Vector3.new(skyCenter.X + 240, baseH, skyCenter.Z),
        Vector3.new(skyCenter.X, baseH + 35, skyCenter.Z + 240),
        Vector3.new(skyCenter.X - 240, baseH, skyCenter.Z),
        Vector3.new(skyCenter.X, baseH - 35, skyCenter.Z - 240),
    }
    if subIslands[1] and (subIslands[1] - skyCenter).Magnitude <= 850 then
        ring[3] = Vector3.new(subIslands[1].X, math.clamp(subIslands[1].Y + 45, 220, 880), subIslands[1].Z)
    end
    return ring
end

local function rescueFromWaterIfNeeded()
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return false end
    local okSt, st = pcall(function() return hum:GetState() end)
    local isSwimming = (okSt and st == Enum.HumanoidStateType.Swimming)
    if isSwimming or (hrp.Position.Y < 16 and not hasSolidGroundAt(hrp.Position)) then
        local safePos = Vector3.new(hrp.Position.X, 135, hrp.Position.Z)
        pcall(function()
            hrp.CFrame = CFrame.new(safePos)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        holdWaitHover(safePos)
        return true
    end
    return false
end

local function flyAndHoldSafe(destPos, allowLand, earlyStopFn)
    if not destPos then return false end
    local targetVec = destPos
    if not allowLand then
        targetVec = Vector3.new(destPos.X, math.max(destPos.Y, 115), destPos.Z)
    else
        local okG, groundPos = hasSolidGroundAt(destPos)
        if okG and groundPos then
            targetVec = Vector3.new(destPos.X, math.max(destPos.Y, groundPos.Y + 3.5), destPos.Z)
        else
            targetVec = Vector3.new(destPos.X, math.max(destPos.Y, 45), destPos.Z)
        end
    end

    local arrived = toTarget(CFrame.new(targetVec), earlyStopFn)
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        if (not allowLand) or (not hasSolidGroundAt(hrp.Position)) then
            holdWaitHover(Vector3.new(hrp.Position.X, math.max(hrp.Position.Y, targetVec.Y), hrp.Position.Z))
        end
    end
    return arrived
end

local function setElecStatus(msg, stageKey)
    lastElecStatus = tostring(msg or "Đang xử lý NV Electric V1")
    if stageKey and stageKey ~= lastElecStageNotified then
        lastElecStageNotified = stageKey
        notify("⚡ NV Electric V1", lastElecStatus, 5)
    end
end

local function hasElectricV1()
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({char, bp}) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    if low == "electro" or low == "electric" then
                        return true, item
                    end
                end
            end
        end
    end
    return false, nil
end

local function findLightningBoltTool()
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({char, bp}) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    local tip = string.lower(tostring(item.ToolTip or ""))
                    if tip ~= "blox fruit" and not item:FindFirstChild("EatRemote") then
                        if string.find(low, "lightning bolt", 1, true)
                            or string.find(low, "missing lightning", 1, true)
                            or string.find(low, "tia sét", 1, true)
                            or low == "lightning" or low == "bolt" then
                            return item
                        end
                    end
                end
            end
        end
    end
    return nil
end

-- Kiểm tra cả Material "Lightning Bolt" trong túi đồ server (getInventory) của Update 30!
local function hasLightningBoltInInventory(force)
    local now = os.clock()
    if not force and (now - lastBoltInvCheckAt) < 3.0 then
        return cachedHasBoltInv
    end
    lastBoltInvCheckAt = now
    local found = false
    local ok, inv = safeCommF("getInventory")
    if ok and type(inv) == "table" then
        for _, entry in pairs(inv) do
            local rawName = type(entry) == "table" and tostring(entry.Name or entry.name or "") or tostring(entry or "")
            local low = string.lower(rawName)
            if low:find("lightning bolt", 1, true) or low:find("missing lightning", 1, true) or low == "tia sét" then
                local cnt = type(entry) == "table" and tonumber(entry.Count or entry.count or 1) or 1
                if not cnt or cnt >= 1 then
                    found = true
                    break
                end
            end
        end
    end
    cachedHasBoltInv = found
    return found
end

local function tryBuyElectroRemote()
    local ok = false
    runFeature("Mua Electric V1", function()
        safeCommF("BuyElectro")
        task.wait(0.45)
        if not hasElectricV1() then
            safeCommF("BuyElectro", true)
            task.wait(0.2)
            safeCommF("BuyElectro")
            task.wait(0.45)
        end
        if not hasElectricV1() then
            safeCommF("BuyElectro", "1")
            task.wait(0.15)
            safeCommF("BuyElectro", "2")
            task.wait(0.45)
        end
        ok = hasElectricV1()
    end)
    return ok
end

-- Tìm CHÍNH XÁC Mad Scientist (cả trong workspace.NPCs, ReplicatedStorage.NPCs trước khi stream, và Map.Skylands)
local function findMadScientistNpc()
    local exactNames = {"mad scientist", "electric teacher", "electro teacher", "nhà khoa học điên"}
    local function matchesScientist(name)
        local low = string.lower(tostring(name or ""))
        for _, wanted in ipairs(exactNames) do
            if low == wanted or string.find(low, wanted, 1, true) then
                return true
            end
        end
        return false
    end

    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, child in ipairs(npcs:GetChildren()) do
            if matchesScientist(child.Name) then
                local pos = getObjectPos(child)
                if pos and pos.Y < 2200 then return child, pos end
            end
        end
    end

    -- Quét cả ReplicatedStorage.NPCs (Blox Fruits lưu sẵn CFrame gốc của NPC chưa stream ở đây -> bay thẳng 1 phát trúng đích!)
    local repNpcs = ReplicatedStorage:FindFirstChild("NPCs")
    for _, cont in ipairs({repNpcs, ReplicatedStorage}) do
        if cont then
            for _, child in ipairs(cont:GetChildren()) do
                if child:IsA("Model") and matchesScientist(child.Name) then
                    local pos = getObjectPos(child)
                    if pos and pos.Y < 2200 then
                        -- Trả về nil cho model (vì đang ở ReplicatedStorage) nhưng trả CHÍNH XÁC tọa độ thật để bay thẳng tới cho stream!
                        return nil, pos
                    end
                end
            end
        end
    end

    local map = workspace:FindFirstChild("Map")
    if map then
        for _, folder in ipairs(map:GetChildren()) do
            local fl = string.lower(folder.Name)
            if fl:find("sky", 1, true) and not fl:find("upper", 1, true) then
                for _, desc in ipairs(folder:GetDescendants()) do
                    if desc:IsA("Model") and matchesScientist(desc.Name) then
                        local pos = getObjectPos(desc)
                        if pos and pos.Y < 2200 then return desc, pos end
                    end
                end
            end
        end
    end

    return nil, nil
end

local function advanceScientistDialogue()
    local clicked = false
    pcall(function()
        local pGui = Player:FindFirstChild("PlayerGui")
        local mainGui = pGui and pGui:FindFirstChild("Main")
        local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
        if not dlg or not dlg.Visible then return end
        for _, optName in ipairs({"Option1", "Option2", "Option3"}) do
            local opt = dlg:FindFirstChild(optName) or dlg:FindFirstChild(optName, true)
            if opt and opt:IsA("GuiButton") and opt.Visible then
                local bt = string.lower(tostring(opt.Text or ""))
                for _, d in ipairs(opt:GetDescendants()) do
                    if d:IsA("TextLabel") and type(d.Text) == "string" then
                        bt = bt .. " " .. string.lower(d.Text)
                    end
                end
                if not bt:find("cancel", 1, true) and not bt:find("nevermind", 1, true)
                    and not bt:find("bỏ qua", 1, true) and not bt:find("thôi", 1, true) then
                    local gc = getconnections or (getgenv and getgenv().getconnections)
                    if type(gc) == "function" then
                        for _, sigName in ipairs({"Activated", "MouseButton1Click"}) do
                            local sig = opt[sigName]
                            if sig then
                                for _, conn in ipairs(gc(sig)) do
                                    if conn and type(conn.Fire) == "function" then
                                        pcall(function() conn:Fire() end)
                                        clicked = true
                                    end
                                end
                            end
                        end
                    end
                    if type(firesignal) == "function" then
                        pcall(function() firesignal(opt.MouseButton1Click) end)
                        pcall(function() firesignal(opt.Activated) end)
                        clicked = true
                    end
                    return
                end
            end
        end
    end)
    return clicked
end

local function interactTarget(obj)
    if not obj or not obj.Parent then return end
    local firePrompt = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
    local fireClick = (type(fireclickdetector) == "function" and fireclickdetector)
        or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
    local fireTouch = (type(firetouchinterest) == "function" and firetouchinterest)
        or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)

    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    local prompt = obj:IsA("ProximityPrompt") and obj or obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt and firePrompt then
        pcall(function() firePrompt(prompt) end)
    end
    local cd = obj:IsA("ClickDetector") and obj or obj:FindFirstChildWhichIsA("ClickDetector", true)
    if cd and fireClick then
        pcall(function() fireClick(cd) end)
    end
    if hrp and fireTouch then
        local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
        if part and part:FindFirstChildOfClass("TouchTransmitter") then
            pcall(function()
                fireTouch(hrp, part, 0)
                task.wait(0.05)
                fireTouch(hrp, part, 1)
            end)
        end
    end

    -- Nếu NPC mở thoại bằng click trực tiếp lên model trên màn hình
    local pGui = Player:FindFirstChild("PlayerGui")
    local dlg = pGui and pGui:FindFirstChild("Main") and pGui.Main:FindFirstChild("Dialogue")
    if (not dlg or not dlg.Visible) and obj:IsA("Model") then
        pcall(function()
            local head = obj:FindFirstChild("Head") or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart", true)
            local cam = workspace.CurrentCamera
            if head and cam then
                cam.CFrame = CFrame.lookAt(head.Position + Vector3.new(0, 5, 9), head.Position)
                task.wait(0.08)
                local vp, onScreen = cam:WorldToViewportPoint(head.Position)
                if onScreen then
                    local blocked = false
                    pcall(function()
                        local win = RuntimeEnv.HAOTOOL_WINDOW
                        local root = win and win.Root
                        if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and root and root.Visible == true then
                            local p, s = root.AbsolutePosition, root.AbsoluteSize
                            blocked = (vp.X >= p.X and vp.X <= p.X + s.X and vp.Y >= p.Y and vp.Y <= p.Y + s.Y)
                        end
                    end)
                    if not blocked
                        and os.clock() >= (RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL or 0)
                        and os.clock() >= (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0) then
                        RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
                        VirtualInputManager:SendMouseButtonEvent(math.floor(vp.X), math.floor(vp.Y), 0, true, game, 0)
                        task.wait(0.05)
                        VirtualInputManager:SendMouseButtonEvent(math.floor(vp.X), math.floor(vp.Y), 0, false, game, 0)
                        RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
                    end
                end
            end
        end)
    end

    for step = 1, 5 do
        task.wait(0.26)
        if step > 1 and (not dlg or not dlg.Visible) then break end
        advanceScientistDialogue()
    end
end

local function findDroppedLightningBolt()
    local skyCenter = getLiveLowerSkylandsInfo()
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj ~= workspace:FindFirstChild("Effects") and obj ~= workspace:FindFirstChild("_WorldOrigin") then
            local low = string.lower(obj.Name)
            if (string.find(low, "lightning bolt", 1, true) or low == "lightningbolt" or low == "bolt")
                and not string.find(low, "fruit", 1, true) then
                local pos = getObjectPos(obj)
                if pos and pos.Y < 2000 and (pos - skyCenter).Magnitude <= 2400 then
                    return obj, pos
                end
            end
        end
    end
    return nil, nil
end

local function isDarkStormCloudPart(part)
    if not part or not part:IsA("BasePart") then return false end
    if part.Transparency >= 0.85 then return false end
    if NON_CLOUD_MATERIALS[part.Material] then return false end
    local sz = part.Size.Magnitude
    if sz < 5 or sz > 240 then return false end
    local c = part.Color
    -- Mây thường màu trắng sáng (> 0.78); mây bão chớp xám đậm (0.10..0.58) và KHÔNG phải đá/gỗ/đất!
    return (c.R >= 0.08 and c.R < 0.58 and c.G >= 0.08 and c.G < 0.58 and c.B >= 0.10 and c.B < 0.64)
        and (math.abs(c.R - c.G) < 0.13)
end

local function hasLightningEffect(inst)
    for _, d in ipairs(inst:GetDescendants()) do
        if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Sparkles") or d:IsA("PointLight") then
            return true
        end
        if d:IsA("Sound") then
            local low = string.lower(d.Name)
            if string.find(low, "thunder", 1, true) or string.find(low, "lightning", 1, true) or string.find(low, "zap", 1, true) then
                return true
            end
        end
    end
    return false
end

-- Quét CHÍNH XÁC mây bão Lower Skylands (TUYỆT ĐỐI KHÔNG quét _WorldOrigin / Effects / Upper Skylands để không bay loạn!)
local function findStormCloudTarget()
    local now = os.clock()
    if lockedCloudObj and lockedCloudObj.Parent then
        local lockExpire = ignoredCloudTargets[lockedCloudObj]
        if not lockExpire or now >= lockExpire then
            local p = getObjectPos(lockedCloudObj)
            local part = lockedCloudObj:IsA("BasePart") and lockedCloudObj or lockedCloudObj:FindFirstChildWhichIsA("BasePart", true)
            if p and part and part.Transparency < 0.88 then
                -- Nếu đám mây thu nhỏ dần khi bị đánh -> reset đồng hồ khóa mục tiêu để phá cho tới mảnh cuối!
                if lockedCloudInitSize > 0 and part.Size.Magnitude < (lockedCloudInitSize - 0.4) then
                    lockedCloudInitSize = part.Size.Magnitude
                    lockedCloudSince = now
                end
                if (now - lockedCloudSince) < 6.5 then
                    return lockedCloudObj, p, lockedCloudKind
                else
                    -- Đánh liên tục 6.5s không đổi kích thước/độ trong suốt -> mây trang trí tĩnh, đưa vào blacklist 120s!
                    ignoredCloudTargets[lockedCloudObj] = now + 120
                end
            end
        end
    end
    lockedCloudObj, lockedCloudKind = nil, nil

    local skyCenter = getLiveLowerSkylandsInfo()
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local refPos = hrp and hrp.Position or skyCenter

    -- 1. Kiểm tra workspace.Enemies ở Lower Skylands (loại trừ toàn bộ quái/boss thường như Thunder God, Sky Bandit...)
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, mob in ipairs(enemies:GetChildren()) do
            local exp = ignoredCloudTargets[mob]
            if not exp or now >= exp then
                local low = string.lower(mob.Name)
                local isStandardMob = low:find("thunder god", 1, true) or low:find("sky bandit", 1, true)
                    or low:find("dark master", 1, true) or low:find("god's guard", 1, true)
                    or low:find("shanda", 1, true) or low:find("wysper", 1, true) or low:find("royal", 1, true)
                if not isStandardMob and (low:find("storm", 1, true) or low:find("cloud", 1, true)) then
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    local pos = getObjectPos(mob)
                    if pos and pos.Y >= 30 and pos.Y <= 1700 and (not hum or hum.Health > 0) and (pos - skyCenter).Magnitude <= 2200 then
                        lockedCloudObj, lockedCloudKind, lockedCloudSince = mob, "enemy", now
                        local part = mob:FindFirstChildWhichIsA("BasePart", true)
                        lockedCloudInitSize = part and part.Size.Magnitude or 0
                        return mob, pos, "enemy"
                    end
                end
            end
        end
    end

    -- 2. Chỉ quét thư mục Lower Skylands trong workspace.Map (Y < 2000) & con trực tiếp của workspace (BỎ QUA Effects & _WorldOrigin!)
    local scanRoots = {}
    local map = workspace:FindFirstChild("Map")
    if map then
        for _, child in ipairs(map:GetChildren()) do
            local low = string.lower(child.Name)
            if (low:find("sky", 1, true) or low:find("cloud", 1, true) or low:find("storm", 1, true)) and not low:find("upper", 1, true) then
                local fPos = getObjectPos(child)
                if not fPos or fPos.Y < 2200 then
                    table.insert(scanRoots, child)
                end
            end
        end
    end

    local bestObj, bestPos, bestKind, bestScore = nil, nil, nil, math.huge
    local function inspectCandidate(desc)
        local exp = ignoredCloudTargets[desc]
        if exp and now < exp then return end
        if not (desc:IsA("BasePart") or desc:IsA("Model")) then return end
        local low = string.lower(desc.Name)
        local isExplicitStorm = low:find("stormcloud", 1, true) or low:find("storm_cloud", 1, true)
            or low:find("storm cloud", 1, true) or low:find("darkcloud", 1, true)
            or low:find("dark_cloud", 1, true) or low:find("lightningcloud", 1, true)
            or low:find("thundercloud", 1, true) or low:find("electriccloud", 1, true)
        local isCloudNamed = isExplicitStorm or low:find("cloud", 1, true)
        if not isCloudNamed then return end

        local pos = getObjectPos(desc)
        if not pos or pos.Y < 25 or pos.Y > 1650 then return end
        local horizDist = Vector3.new(pos.X - skyCenter.X, 0, pos.Z - skyCenter.Z).Magnitude
        if horizDist > 2000 then return end

        local part = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart", true)
        if not part or part.Transparency >= 0.85 or NON_CLOUD_MATERIALS[part.Material] then return end

        local hasPrompt = desc:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
            or desc:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
        local hasHum = desc:FindFirstChildOfClass("Humanoid") ~= nil
        local darkColor = isDarkStormCloudPart(part)
        local hasFx = hasLightningEffect(desc)
        local okAttr, hasStormAttr = pcall(function()
            local a = desc:GetAttributes()
            return type(a) == "table" and (a.Storm ~= nil or a.Lightning ~= nil or a.Breakable ~= nil or a.Health ~= nil or a.Hits ~= nil)
        end)

        -- Mây thường trắng sáng bị loại hoàn toàn; chỉ bắt mây có tên Storm rõ ràng, có thuộc tính/prompt/humanoid, hoặc mây màu xám bão!
        if isExplicitStorm or (okAttr and hasStormAttr) or hasPrompt or hasHum or (darkColor and (hasFx or low:find("cloud", 1, true))) then
            local kind = hasHum and "enemy" or (hasPrompt and "interactive" or "breakable")
            local bonus = (isExplicitStorm and -2000 or 0) + ((okAttr and hasStormAttr) and -1400 or 0) + (hasFx and -900 or 0) + (hasPrompt and -700 or 0) + (darkColor and -400 or 0)
            local score = (pos - refPos).Magnitude + bonus
            if score < bestScore then
                bestScore = score
                bestObj, bestPos, bestKind = desc, pos, kind
            end
        end
    end

    for _, root in ipairs(scanRoots) do
        for _, desc in ipairs(root:GetDescendants()) do
            inspectCandidate(desc)
        end
    end
    for _, child in ipairs(workspace:GetChildren()) do
        if child ~= map and child ~= enemies and child ~= workspace:FindFirstChild("Effects")
            and child ~= workspace:FindFirstChild("_WorldOrigin") and child ~= workspace:FindFirstChild("NPCs") then
            inspectCandidate(child)
        end
    end

    if bestObj then
        lockedCloudObj, lockedCloudKind, lockedCloudSince = bestObj, bestKind, now
        local part = bestObj:IsA("BasePart") and bestObj or bestObj:FindFirstChildWhichIsA("BasePart", true)
        lockedCloudInitSize = part and part.Size.Magnitude or 0
    end
    return bestObj, bestPos, bestKind
end

-- Tấn công phá đám mây bão bằng cả đòn thường + RE/RegisterHit trực tiếp + Kỹ năng AoE phá vật cản (Z/X/C)
local lastCloudSkillAt = 0
local cloudWeaponRotateIdx = 1
local function attackStormCloudProp(cloudObj, cloudPos)
    local part = cloudObj:IsA("BasePart") and cloudObj or cloudObj:FindFirstChildWhichIsA("BasePart", true)
    if not part or not part.Parent then return end

    checkHaki()
    local char = Player.Character
    if char and not char:FindFirstChild("HasBuso") then
        safeCommF("Buso")
    end

    local standPos = Vector3.new(cloudPos.X, math.max(cloudPos.Y + 2.5, 55), cloudPos.Z + 4)
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp and (hrp.Position - standPos).Magnitude > 14 then
        flyAndHoldSafe(standPos, false)
    end
    char = Player.Character
    hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        hrp.CFrame = CFrame.lookAt(standPos, cloudPos)
        holdWaitHover(standPos)
    end

    local weaponOrder = {"Melee", "Blox Fruit", "Sword"}
    equipWeapon(weaponOrder[cloudWeaponRotateIdx] or (_G.SelectWeapon or "Melee"))

    interactTarget(cloudObj)
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    local regAtk = net and (net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack"))
    local regHit = net and (net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit"))
    if regAtk and regHit then
        pcall(function()
            regAtk:FireServer(0)
            regHit:FireServer(part, {{cloudObj, part}})
        end)
    end
    pcall(attack)
    local tool = char and char:FindFirstChildOfClass("Tool")
    if tool then pcall(function() tool:Activate() end) end

    -- Mây bão Update 30 yêu cầu chiêu AoE / Destructible Physics để vỡ từng mảnh nhỏ -> tự tung Z/X mỗi 1.1s!
    local now = os.clock()
    if (now - lastCloudSkillAt) >= 1.1 then
        lastCloudSkillAt = now
        cloudWeaponRotateIdx = (cloudWeaponRotateIdx % #weaponOrder) + 1
        pcall(function() useSkills(false) end)
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Z, false, game)
            task.wait(0.06)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Z, false, game)
            task.wait(0.08)
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.X, false, game)
            task.wait(0.06)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.X, false, game)
        end)
    end
end

local function isElecQuestRunning()
    return (_G.AutoElectricV1Quest and modeCanMove("electric_v1"))
        or (_G.AutoFightingStyleQuest and modeCanMove("fighting_style"))
end

local function finishElectricV1Quest()
    if _G.AutoElectricV1Quest then
        _G.AutoElectricV1Quest = false
    end
    clearFarmTarget()
    stopFarmMovement()
    setElecStatus("Hoàn thành: đã sở hữu & trang bị Electric V1!", "done")
end

ElectricV1Quest.Step = function()
    if not isElecQuestRunning() then return end

    -- Bước 0: Đã có Electric V1 -> hoàn thành ngay
    if hasElectricV1() then
        finishElectricV1Quest()
        return
    end

    -- Bước 1: Thử mua thẳng qua remote 1 lần (nếu tài khoản đã mở khóa sẵn -> nhận luôn ở mọi Biển!)
    if not elecRemoteProbed then
        elecRemoteProbed = true
        if getPlayerBeli() >= 500000 then
            setElecStatus("Bước 1/4: Kiểm tra mua nhanh Electric V1 (500.000 Beli)...")
            if tryBuyElectroRemote() then
                finishElectricV1Quest()
                return
            end
        end
    end

    -- Bước 2: Nếu đang ở Biển 2 / Biển 3 -> tự động chuyển về Biển 1 (Lower Skylands)
    if WorldSea ~= 1 then
        setElecStatus("Bước 2/4: Đang chuyển về Biển 1 (Lower Skylands) để làm NV Lightning Bolt với Mad Scientist...", "travel_sea1")
        if (os.clock() - lastTravelSea1At) >= 6 then
            lastTravelSea1At = os.clock()
            saveTeleportState()
            safeCommF("TravelMain")
        end
        return
    end

    if rescueFromWaterIfNeeded() then
        setElecStatus("Đang giữ độ cao an toàn tại Lower Skylands...")
        task.wait(0.15)
        return
    end

    local liveAnchors = getLiveScientistAnchors()
    local livePatrol = getLiveCloudPatrol()

    -- Bước 3: Kiểm tra đã có Lightning Bolt (cả Tool trên tay/Balo LẪN Material trong getInventory!) -> về nộp Mad Scientist
    local boltTool = findLightningBoltTool()
    local hasBoltMat = (not boltTool) and (boltTurnInAttempts < 2) and hasLightningBoltInInventory(false)
    if boltTool or hasBoltMat then
        setElecStatus("Bước 3/4: Đã có Lightning Bolt! Đang bay thẳng về Mad Scientist nộp & mở khóa...", "hand_in_bolt")
        local npc, npcPos = findMadScientistNpc()
        local anchor = liveAnchors[((scientistAnchorIndex - 1) % #liveAnchors) + 1]
        local targetPos = npcPos or anchor
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local arriveRange = npc and 14 or 38
        if hrp and (hrp.Position - targetPos).Magnitude > arriveRange then
            flyAndHoldSafe(targetPos + Vector3.new(0, 3, 0), npc ~= nil)
            anchorWaitStartAt = os.clock()
            return
        end
        if not npc then
            holdWaitHover(Vector3.new(targetPos.X, math.max(targetPos.Y, 115), targetPos.Z))
            if (os.clock() - anchorWaitStartAt) >= 1.5 then
                scientistAnchorIndex = (scientistAnchorIndex % #liveAnchors) + 1
                anchorWaitStartAt = os.clock()
            end
            return
        end
        if hasSolidGroundAt(npcPos) then
            stopFarmMovement()
        else
            holdWaitHover(npcPos + Vector3.new(0, 3.5, 0))
        end
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if boltTool and hum and boltTool.Parent ~= char then
            pcall(function() hum:EquipTool(boltTool) end)
            task.wait(0.25)
        end
        local lvlBefore = getPlayerLevel()
        interactTarget(npc)
        boltTurnInAttempts = boltTurnInAttempts + 1
        task.wait(0.45)
        local stillHasBolt = (findLightningBoltTool() ~= nil) or hasLightningBoltInInventory(true)
        if (not stillHasBolt) or (getPlayerLevel() > lvlBefore) then
            lightningTurnedIn = true
            setElecStatus("Đã nộp Lightning Bolt cho Mad Scientist! Đang mua Electric V1...", "turned_in")
        end
        if getPlayerBeli() >= 500000 and tryBuyElectroRemote() then
            finishElectricV1Quest()
        elseif boltTurnInAttempts >= 2 and getPlayerBeli() >= 500000 then
            lightningTurnedIn = true
        end
        return
    end

    -- Bước 3B: Đã nộp xong Lightning Bolt -> mua Electric V1 (500.000 Beli)
    if lightningTurnedIn then
        local beli = getPlayerBeli()
        if beli < 500000 then
            local msg = "Đã nộp xong Lightning Bolt! Cần 500.000 Beli để mua Electric V1 (hiện có " .. tostring(beli) .. " Beli)."
            setElecStatus(msg, "need_beli")
            if (os.clock() - lastBeliWarnAt) >= 15 then
                lastBeliWarnAt = os.clock()
                notify("⚡ NV Electric V1 — Thiếu Beli", msg, 7)
            end
            stopFarmMovement()
            return
        end
        setElecStatus("Bước 4/4: Đang mua Electric V1 (500.000 Beli) tại Mad Scientist...", "buy_final")
        local npc, npcPos = findMadScientistNpc()
        if npcPos then
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - npcPos).Magnitude > 14 then
                flyAndHoldSafe(npcPos + Vector3.new(0, 3, 0), npc ~= nil)
                return
            end
            if npc then interactTarget(npc) end
        end
        if tryBuyElectroRemote() then
            finishElectricV1Quest()
        end
        return
    end

    -- Bước 2B: Bay thẳng tới Mad Scientist (bến tàu tầng thấp nhất Lower Skylands) để nhận NV Missing Lightning Bolt
    if not talkedToScientist and not anchorFullSweepDone then
        local npc, npcPos = findMadScientistNpc()
        local anchor = liveAnchors[((scientistAnchorIndex - 1) % #liveAnchors) + 1]
        local targetPos = npcPos or anchor
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local dist = hrp and math.floor((hrp.Position - targetPos).Magnitude) or 0
        setElecStatus(
            npcPos and ("Bước 2/4: Đang bay thẳng tới Mad Scientist [" .. dist .. "m]...")
                or ("Bước 2/4: Đang tới chân đảo Lower Skylands tải NPC Mad Scientist (" .. scientistAnchorIndex .. "/" .. #liveAnchors .. ")..."),
            "talk_scientist"
        )
        local arriveRange = npc and 14 or 38
        if hrp and (hrp.Position - targetPos).Magnitude > arriveRange then
            flyAndHoldSafe(targetPos + Vector3.new(0, 3, 0), npc ~= nil, function()
                if not isElecQuestRunning() then return true end
                if not npc then
                    local liveNpc = findMadScientistNpc()
                    if liveNpc ~= nil then return true end
                end
                return false
            end)
            anchorWaitStartAt = os.clock()
            return
        end
        if not npc then
            holdWaitHover(Vector3.new(targetPos.X, math.max(targetPos.Y, 115), targetPos.Z))
            if (os.clock() - anchorWaitStartAt) >= 1.8 then
                if scientistAnchorIndex >= #liveAnchors then
                    anchorFullSweepDone = true
                    scientistAnchorIndex = 1
                    setElecStatus("Bước 3/4: Bắt đầu bay vòng quanh viền Lower Skylands tìm mây bão xám...", "hunt_cloud")
                else
                    scientistAnchorIndex = scientistAnchorIndex + 1
                end
                anchorWaitStartAt = os.clock()
            end
            return
        end
        if hasSolidGroundAt(npcPos) then
            stopFarmMovement()
        else
            holdWaitHover(npcPos + Vector3.new(0, 3.5, 0))
        end
        interactTarget(npc)
        task.wait(0.4)
        if getPlayerBeli() >= 500000 and tryBuyElectroRemote() then
            finishElectricV1Quest()
            return
        end
        talkedToScientist = true
        setElecStatus("Bước 3/4: Đã nhận NV từ Mad Scientist! Đang quét viền đảo Lower Skylands tìm mây bão xám...", "hunt_cloud")
        return
    end

    -- Nếu trong lúc lượn viền đảo mà Mad Scientist vừa stream ra và chưa nói chuyện -> ghé nói chuyện ngay!
    if not talkedToScientist then
        local npc, npcPos = findMadScientistNpc()
        if npc and npcPos then
            setElecStatus("Bước 2/4: Đã thấy Mad Scientist — đang ghé nhận nhiệm vụ...", "talk_scientist")
            flyAndHoldSafe(npcPos + Vector3.new(0, 3, 0), true)
            interactTarget(npc)
            task.wait(0.4)
            if getPlayerBeli() >= 500000 and tryBuyElectroRemote() then
                finishElectricV1Quest()
                return
            end
            talkedToScientist = true
            return
        end
    end

    -- Bước 3A: Nhặt vật phẩm Lightning Bolt nếu rơi ngoài map
    local droppedObj, droppedPos = findDroppedLightningBolt()
    if droppedObj and droppedPos then
        setElecStatus("Bước 3/4: Phát hiện Lightning Bolt rơi — đang bay tới nhặt!", "pickup_bolt")
        flyAndHoldSafe(droppedPos + Vector3.new(0, 2, 0), false)
        interactTarget(droppedObj)
        hasLightningBoltInInventory(true)
        return
    end

    -- Bước 3B: Khóa chặt & phá đám mây bão xám tại Lower Skylands bằng kỹ năng AoE + đòn đánh
    local cloudObj, cloudPos, cloudKind = findStormCloudTarget()
    if cloudObj and cloudPos then
        setElecStatus("Bước 3/4: Đã khóa Mây Bão (" .. tostring(cloudObj.Name) .. ") — đang dùng kỹ năng phá mây!", "break_cloud")
        if cloudKind == "enemy" then
            engageTarget(cloudObj, cloudObj.Name, _G.SelectWeapon, true)
        else
            attackStormCloudProp(cloudObj, cloudPos)
        end
        return
    end

    -- Bước 3C: Bay tuần tra êm quanh đúng 5 điểm viền đảo Lower Skylands (dừng 3.2s mỗi điểm, KHÔNG bay đi đảo khác!)
    local now = os.clock()
    local wp = livePatrol[((patrolIndex - 1) % #livePatrol) + 1] or livePatrol[1]
    setElecStatus("Bước 3/4: Đang quét viền đảo Lower Skylands tìm mây bão xám (Điểm " .. patrolIndex .. "/" .. #livePatrol .. ")...")
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp and (hrp.Position - wp).Magnitude > 38 then
        flyAndHoldSafe(wp, false, function()
            return (not isElecQuestRunning())
                or (findLightningBoltTool() ~= nil)
                or (findStormCloudTarget() ~= nil)
                or (not talkedToScientist and ( select(1, findMadScientistNpc()) ~= nil ))
        end)
        lastPatrolSwitchAt = os.clock()
    elseif (now - lastPatrolSwitchAt) >= 3.2 then
        patrolIndex = (patrolIndex % #livePatrol) + 1
        lastPatrolSwitchAt = now
    else
        holdWaitHover(wp)
    end
end

ElectricV1Quest.GetStatus = function()
    return lastElecStatus
end

ElectricV1Quest.PrepareStart = function()
    lastElecStageNotified = ""
    elecRemoteProbed = false
    talkedToScientist = false
    lightningTurnedIn = false
    anchorFullSweepDone = false
    anchorWaitStartAt = 0
    boltTurnInAttempts = 0
    lastBoltInvCheckAt = 0
    cachedHasBoltInv = false
    lockedCloudObj, lockedCloudKind = nil, nil
    lockedCloudSince = 0
    lockedCloudInitSize = 0
    ignoredCloudTargets = setmetatable({}, {__mode = "k"})
    lastTravelSea1At = -math.huge
    patrolIndex = 1
    scientistAnchorIndex = 1
    setElecStatus("Đang khởi động quy trình NV & mua Electric V1 (Lower Skylands U30)...")
end

RuntimeEnv.HAOTOOL_ELECTRIC_V1 = ElectricV1Quest
end)()

-- ====== HỆ THỐNG TỰ ĐỘNG LÀM NHIỆM VỤ & LẤY TOÀN BỘ VÕ V1 VÀ V2 (DARK STEP • ELECTRIC U30 • WATER KUNG FU • DRAGON BREATH • SUPERHUMAN • DEATH STEP • SHARKMAN KARATE • ELECTRIC CLAW • DRAGON TALON) ======
;(function()
local FightingStyleAuto = {}
local fsStatus = "Chờ bật Auto Làm Nhiệm Vụ Lấy Võ V1 / V2"
local lastFsNotifyKey = ""
local lastSeaTravelAt = -math.huge
local lastRemoteProbeAt = {}
local lastInvScanAt = 0
local cachedInventory = {}
local lastBoneRollAt = -math.huge
local boneRollCooldownUntil = 0
local lastBossHopAt = -math.huge
local lastFragWarnAt = -math.huge
local fsCampIdx = 1
local fsLastCampSwitchAt = 0
local fsCampEmptySince = 0
local eclawQuestStartedAt = 0
local eclawReachedMansion = false
local libraryDoorUnlockedSession = false

local STYLE_OPTIONS = {
    { Id = "All_V1_V2",       Label = "🔥 Tự động lấy TẤT CẢ Võ V1 -> V2 (Trọn gói A-Z)" },
    { Id = "All_V1",          Label = "⚡ Lấy đủ 4 Võ V1 (Dark Step • Electric • Water Kung Fu • Dragon Breath)" },
    { Id = "Dark Step",       Label = "[V1] Dark Step (150k Beli — Biển 1/2)" },
    { Id = "Electric",        Label = "[V1] Electric (500k Beli + NV Tia Sét Mad Scientist U30)" },
    { Id = "Water Kung Fu",   Label = "[V1] Water Kung Fu (750k Beli — Underwater City)" },
    { Id = "Dragon Breath",   Label = "[V1] Dragon Breath (1.500 Mảnh — Sabi Biển 2/3)" },
    { Id = "Superhuman",      Label = "[V2] Superhuman (3M Beli — Tự luyện 300 Mastery 4 Võ V1)" },
    { Id = "Death Step",      Label = "[V2] Death Step (2.5M + 5k Mảnh — 400 Dark Step + Library Key)" },
    { Id = "Sharkman Karate", Label = "[V2] Sharkman Karate (2.5M + 5k Mảnh — 400 Water Kung Fu + Water Key)" },
    { Id = "Electric Claw",   Label = "[V2] Electric Claw (3M + 5k Mảnh — 400 Electric + NV 30s Previous Hero)" },
    { Id = "Dragon Talon",    Label = "[V2] Dragon Talon (3M + 5k Mảnh — 400 Dragon Breath + Fire Essence Uzoth)" },
}

local OPTION_LABELS = {}
local ID_BY_LABEL = {}
local LABEL_BY_ID = {}
for _, opt in ipairs(STYLE_OPTIONS) do
    table.insert(OPTION_LABELS, opt.Label)
    ID_BY_LABEL[opt.Label] = opt.Id
    LABEL_BY_ID[opt.Id] = opt.Label
end

local ALL_V1_ORDER = { "Dark Step", "Electric", "Water Kung Fu", "Dragon Breath" }
local FULL_PROGRESSION_ORDER = {
    "Dark Step", "Electric", "Water Kung Fu", "Dragon Breath",
    "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw", "Dragon Talon",
}

local STYLE_ALIASES = {
    ["Dark Step"]       = { "black leg", "dark step" },
    ["Electric"]        = { "electro", "electric" },
    ["Water Kung Fu"]   = { "fishman karate", "water kung fu", "water kung-fu" },
    ["Dragon Breath"]   = { "dragon claw", "dragon breath" },
    ["Superhuman"]      = { "superhuman" },
    ["Death Step"]      = { "death step" },
    ["Sharkman Karate"] = { "sharkman karate" },
    ["Electric Claw"]   = { "electric claw" },
    ["Dragon Talon"]    = { "dragon talon" },
    ["Godhuman"]        = { "godhuman" },
    ["Sanguine Art"]    = { "sanguine art" },
}

local STYLE_META = {
    ["Dark Step"] = {
        Tier = "V1", Beli = 150000, Fragments = 0, MinLevel = 1, HomeSea = 1,
        Command = "BuyBlackLeg",
        Teachers = { "dark step teacher" },
        HomePos = Vector3.new(-1182, 24, 3851),
    },
    ["Electric"] = {
        Tier = "V1", Beli = 500000, Fragments = 0, MinLevel = 1, HomeSea = 1,
        Command = "BuyElectro",
        Teachers = { "mad scientist", "electric teacher", "electro teacher" },
        HomePos = Vector3.new(-4839, 720, -2620),
    },
    ["Water Kung Fu"] = {
        Tier = "V1", Beli = 750000, Fragments = 0, MinLevel = 1, HomeSea = 1,
        Command = "BuyFishmanKarate",
        Teachers = { "water kung-fu teacher", "water kung fu teacher" },
        HomePos = Vector3.new(61163, 24, 1819),
        Portal = Vector3.new(61163.852, 11.680, 1819.785),
    },
    ["Dragon Breath"] = {
        Tier = "V1", Beli = 0, Fragments = 1500, MinLevel = 700, HomeSea = 2,
        Special = "DragonBreath",
        Teachers = { "sabi" },
        HomePos = Vector3.new(-360, 75, 390),
    },
    ["Superhuman"] = {
        Tier = "V2", Beli = 3000000, Fragments = 0, MinLevel = 700, HomeSea = 2,
        Command = "BuySuperhuman",
        Teachers = { "martial arts master" },
        HomePos = Vector3.new(1375, 250, -4900),
        Prereqs = {
            { Style = "Dark Step", Mastery = 300 },
            { Style = "Electric", Mastery = 300 },
            { Style = "Water Kung Fu", Mastery = 300 },
            { Style = "Dragon Breath", Mastery = 300 },
        },
    },
    ["Death Step"] = {
        Tier = "V2", Beli = 2500000, Fragments = 5000, MinLevel = 700, HomeSea = 2,
        Command = "BuyDeathStep",
        Teachers = { "phoeyu, the reformed", "phoeyu" },
        HomePos = Vector3.new(6371, 297, -6839),
        Prereqs = { { Style = "Dark Step", Mastery = 400 } },
    },
    ["Sharkman Karate"] = {
        Tier = "V2", Beli = 2500000, Fragments = 5000, MinLevel = 700, HomeSea = 2,
        Command = "BuySharkmanKarate", AskFirst = true,
        Teachers = { "daigrock, the sharkman", "daigrock", "sharkman teacher" },
        HomePos = Vector3.new(-2604, 240, -10315),
        Prereqs = { { Style = "Water Kung Fu", Mastery = 400 } },
    },
    ["Electric Claw"] = {
        Tier = "V2", Beli = 3000000, Fragments = 5000, MinLevel = 1500, HomeSea = 3,
        Command = "BuyElectricClaw",
        Teachers = { "previous hero" },
        HomePos = Vector3.new(-10371, 332, -10131),
        Prereqs = { { Style = "Electric", Mastery = 400 } },
    },
    ["Dragon Talon"] = {
        Tier = "V2", Beli = 3000000, Fragments = 5000, MinLevel = 1500, HomeSea = 3,
        Command = "BuyDragonTalon", AskFirst = true,
        Teachers = { "uzoth" },
        HomePos = Vector3.new(5661, 1210, 863),
        AltPos = Vector3.new(-9516, 172, 5765),
        Portal = Vector3.new(5749, 612, -276),
        Prereqs = { { Style = "Dragon Breath", Mastery = 400 } },
    },
}

-- Sổ lưu tiến độ Võ V1/V2 & Mastery theo từng tài khoản (giữ nguyên qua mọi lần đổi Biển / đổi server!)
local FSLedger = (function()
    local uid = tostring((Player and Player.UserId) or 0)
    local folder = "HaoToolHub"
    local filePath = folder .. "/fighting_styles_" .. uid .. ".json"

    RuntimeEnv.HAOTOOL_FS_LEDGER = RuntimeEnv.HAOTOOL_FS_LEDGER or {}
    local store = RuntimeEnv.HAOTOOL_FS_LEDGER[uid]
    if type(store) ~= "table" then
        store = { Owned = {}, Mastery = {}, QuestUnlocked = {} }
        RuntimeEnv.HAOTOOL_FS_LEDGER[uid] = store
    end
    store.Owned = type(store.Owned) == "table" and store.Owned or {}
    store.Mastery = type(store.Mastery) == "table" and store.Mastery or {}
    store.QuestUnlocked = type(store.QuestUnlocked) == "table" and store.QuestUnlocked or {}

    local function flush()
        if type(writefile) ~= "function" then return end
        pcall(function()
            if makefolder and (not isfolder or not isfolder(folder)) then
                makefolder(folder)
            end
            writefile(filePath, game:GetService("HttpService"):JSONEncode(store))
        end)
    end

    pcall(function()
        if type(readfile) == "function" and (type(isfile) ~= "function" or isfile(filePath)) then
            local raw = readfile(filePath)
            if type(raw) == "string" and #raw > 2 then
                local dec = game:GetService("HttpService"):JSONDecode(raw)
                if type(dec) == "table" then
                    if type(dec.Owned) == "table" then
                        for k, v in pairs(dec.Owned) do
                            if v == true then store.Owned[k] = true end
                        end
                    end
                    if type(dec.Mastery) == "table" then
                        for k, v in pairs(dec.Mastery) do
                            local n = tonumber(v)
                            if n and n > (store.Mastery[k] or 0) then store.Mastery[k] = n end
                        end
                    end
                    if type(dec.QuestUnlocked) == "table" then
                        for k, v in pairs(dec.QuestUnlocked) do
                            if v == true then store.QuestUnlocked[k] = true end
                        end
                    end
                end
            end
        end
    end)

    return {
        Store = store,
        RecordStyle = function(styleId, masteryVal)
            if not styleId then return end
            local changed = false
            if store.Owned[styleId] ~= true then
                store.Owned[styleId] = true
                changed = true
            end
            local m = tonumber(masteryVal) or 0
            if m > (store.Mastery[styleId] or 0) then
                store.Mastery[styleId] = m
                changed = true
            end
            if changed then flush() end
        end,
        MarkQuestUnlocked = function(styleId)
            if styleId and store.QuestUnlocked[styleId] ~= true then
                store.QuestUnlocked[styleId] = true
                flush()
            end
        end,
        IsOwned = function(styleId)
            return styleId ~= nil and store.Owned[styleId] == true
        end,
        GetMastery = function(styleId)
            return tonumber(store.Mastery[styleId]) or 0
        end,
        Reset = function()
            table.clear(store.Owned)
            table.clear(store.Mastery)
            table.clear(store.QuestUnlocked)
            flush()
        end,
    }
end)()

local function setFsStatus(msg, notifyKey)
    fsStatus = tostring(msg or fsStatus)
    RuntimeEnv.HAOTOOL_FARM_STATUS = fsStatus
    if notifyKey and notifyKey ~= lastFsNotifyKey then
        lastFsNotifyKey = notifyKey
        notify("🥊 Auto Võ V1 & V2", fsStatus, 6)
    end
end

local function readToolMastery(tool)
    if not tool then return 1 end
    local lvVal = tool:FindFirstChild("Level") or tool:FindFirstChild("Mastery")
    if lvVal and (lvVal:IsA("IntValue") or lvVal:IsA("NumberValue")) then
        return tonumber(lvVal.Value) or 1
    end
    local okA, attrLv = pcall(function()
        return tool:GetAttribute("Level") or tool:GetAttribute("Mastery")
    end)
    if okA and tonumber(attrLv) then
        return tonumber(attrLv)
    end
    return 1
end

local function inspectCurrentStyleTool()
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({ char, bp }) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    for styleId, aliases in pairs(STYLE_ALIASES) do
                        for _, al in ipairs(aliases) do
                            if low == al then
                                local mas = readToolMastery(item)
                                FSLedger.RecordStyle(styleId, mas)
                                return styleId, item, mas
                            end
                        end
                    end
                end
            end
        end
    end
    return nil, nil, 0
end

local function waitForSpecificStyle(styleId, timeoutSec)
    local tEnd = os.clock() + (timeoutSec or 1.4)
    repeat
        local curId, tool, mas = inspectCurrentStyleTool()
        if curId == styleId and tool then
            return tool, mas
        end
        task.wait(0.1)
    until os.clock() >= tEnd
    local curId, tool, mas = inspectCurrentStyleTool()
    if curId == styleId then return tool, mas end
    return nil, 0
end

local function refreshInventoryCache(force)
    local now = os.clock()
    if not force and (now - lastInvScanAt) < 3.0 then
        return cachedInventory
    end
    lastInvScanAt = now
    local ok, inv = safeCommF("getInventory")
    if ok and type(inv) == "table" then
        cachedInventory = inv
    end
    return cachedInventory
end

local function findKeyOrMaterial(wantedNames, forceInv)
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({ char, bp }) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    for _, w in ipairs(wantedNames) do
                        if low == w or low:find(w, 1, true) then
                            return true, item, 1
                        end
                    end
                end
            end
        end
    end
    local inv = refreshInventoryCache(forceInv)
    for _, entry in pairs(inv) do
        local nm = string.lower(type(entry) == "table" and tostring(entry.Name or entry.name or "") or tostring(entry or ""))
        if nm ~= "" then
            for _, w in ipairs(wantedNames) do
                if nm == w or nm:find(w, 1, true) then
                    local cnt = type(entry) == "table" and tonumber(entry.Count or entry.count or 1) or 1
                    if not cnt or cnt >= 1 then
                        return true, nil, cnt or 1
                    end
                end
            end
        end
    end
    return false, nil, 0
end

local function getBoneCount(forceInv)
    local _, _, cnt = findKeyOrMaterial({ "bones" }, forceInv)
    return tonumber(cnt) or 0
end

local function invokeBuyRemoteForStyle(styleId)
    local meta = STYLE_META[styleId]
    if not meta then return false end
    if meta.Special == "DragonBreath" then
        safeCommF("BlackbeardReward", "DragonClaw", "1")
        task.wait(0.18)
        safeCommF("BlackbeardReward", "DragonClaw", "2")
    else
        if meta.AskFirst then
            safeCommF(meta.Command, true)
            task.wait(0.18)
        end
        safeCommF(meta.Command)
        local tool = waitForSpecificStyle(styleId, 0.7)
        if tool then return true end
        if not meta.AskFirst then
            safeCommF(meta.Command, true)
            task.wait(0.18)
            safeCommF(meta.Command)
            tool = waitForSpecificStyle(styleId, 0.6)
            if tool then return true end
        end
        safeCommF(meta.Command, "1")
        task.wait(0.15)
        safeCommF(meta.Command, "2")
    end
    local verified = waitForSpecificStyle(styleId, 0.8)
    return verified ~= nil
end

local function findLiveNpcByKeywords(kwList)
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local myPos = hrp and hrp.Position or nil
    local bestNpc, bestPart, bestD = nil, nil, math.huge

    local function matchesKw(rawName)
        local low = string.lower(tostring(rawName or ""))
        for _, kw in ipairs(kwList or {}) do
            if low == kw or low:find(kw, 1, true) then
                return true
            end
        end
        return false
    end

    local npcs = workspace:FindFirstChild("NPCs")
    local repNpcs = ReplicatedStorage:FindFirstChild("NPCs")
    for idx, cont in ipairs({ npcs, repNpcs, ReplicatedStorage }) do
        if cont then
            for _, obj in ipairs(cont:GetChildren()) do
                if obj:IsA("Model") and matchesKw(obj.Name) then
                    local p = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                    if p then
                        local d = myPos and (p.Position - myPos).Magnitude or 0
                        if idx == 1 and d < bestD then
                            bestD = d
                            bestNpc = obj
                            bestPart = p
                        elseif not bestPart then
                            bestPart = p
                        end
                    end
                end
            end
            if bestNpc and bestPart then
                return bestNpc, bestPart, true
            end
        end
    end
    return nil, bestPart, false
end

local function triggerNpcDialogueAndBuy(npcModel, npcPart, acceptKeywords)
    if not npcPart then return end
    local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
    local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
        or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)

    if npcModel and npcModel.Parent then
        local pr = npcModel:FindFirstChildWhichIsA("ProximityPrompt", true)
        if pr and type(promptFn) == "function" then
            local oldH = pr.HoldDuration
            pcall(function() pr.HoldDuration = 0; promptFn(pr); pr.HoldDuration = oldH end)
        end
        local cd = npcModel:FindFirstChildWhichIsA("ClickDetector", true)
        if cd and type(clickFn) == "function" then
            pcall(function() clickFn(cd) end)
        end
    end

    local kw = acceptKeywords or { "learn", "buy", "yes", "talk", "accept", "start", "sure", "ok", "next", "học", "mua", "có", "nói chuyện", "tiếp", "bắt đầu", "đồng ý" }
    for _ = 1, 4 do
        task.wait(0.22)
        pcall(function()
            local pg = Player:FindFirstChildOfClass("PlayerGui")
            local mainG = pg and pg:FindFirstChild("Main")
            local dlg = mainG and mainG:FindFirstChild("Dialogue")
            if not dlg or not dlg.Visible then return end
            for _, optName in ipairs({ "Option1", "Option2", "Option3" }) do
                local btn = dlg:FindFirstChild(optName) or dlg:FindFirstChild(optName, true)
                if btn and btn:IsA("GuiButton") and btn.Visible then
                    local bt = string.lower(tostring(btn.Text or ""))
                    for _, sub in ipairs(btn:GetDescendants()) do
                        if sub:IsA("TextLabel") then bt = bt .. " " .. string.lower(tostring(sub.Text or "")) end
                    end
                    local matched = false
                    for _, w in ipairs(kw) do
                        if bt:find(w, 1, true) then matched = true; break end
                    end
                    if matched or optName == "Option1" then
                        local gc = getconnections or (getgenv and getgenv().getconnections)
                        local fireSig = (getgenv and getgenv().firesignal) or nil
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
                            pcall(function() fireSig(btn.Activated) end)
                            pcall(function() fireSig(btn.MouseButton1Click) end)
                        end
                        break
                    end
                end
            end
        end)
    end
end

-- Farm nhiệm vụ quái theo cấp hiện tại bằng Cận chiến (Melee) để vừa luyện Mastery (300/400) vừa kiếm đủ Beli / Cấp mở Biển!
local function runQuestGrindWithMeleeStep(reasonBanner)
    local level = getPlayerLevel()
    local quest = getQuestData(level)
    if not quest then
        local nearMob = findMob("", true)
        if nearMob then
            setFsStatus(reasonBanner .. " • Đang đánh " .. tostring(nearMob.Name))
            engageTarget(nearMob, nearMob.Name, "Melee")
        end
        return
    end

    QuestTracker.TrackCombatProgress(quest)
    local expectedSig = questSignature(quest)
    if hasActiveQuest() and acceptedQuestSignature ~= nil and acceptedQuestSignature ~= expectedSig then
        clearFarmTarget()
        abandonQuest()
        acceptedQuestSignature = nil
        task.wait(0.3)
        return
    end
    if not hasActiveQuest() then
        setFsStatus(reasonBanner .. " • Đang nhận NV " .. tostring(quest.MobName) .. "...")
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
        fsCampEmptySince = 0
        setFsStatus(reasonBanner .. " • Đang đánh " .. tostring(targetMob.Name) .. QuestTracker.GetProgressText())
        engageTarget(targetMob, targetMob.Name, "Melee")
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
        if fsCampEmptySince == 0 then fsCampEmptySince = now end
        if (now - fsCampEmptySince) >= 0.45 and (now - fsLastCampSwitchAt) >= 1.5 then
            for step = 1, #clusters do
                local idx = ((fsCampIdx + step - 1) % #clusters) + 1
                local cand = clusters[idx]
                if Vector3.new(hrp.Position.X - cand.X, 0, hrp.Position.Z - cand.Z).Magnitude >= 95 then
                    fsCampIdx = idx
                    fsLastCampSwitchAt = now
                    fsCampEmptySince = 0
                    local safeCamp = WorldResolver.EnsureSafeAboveWater(cand, isSub, waitLift)
                    toTarget(CFrame.new(safeCamp), function()
                        return (not _G.AutoFightingStyleQuest) or (findMob(quest.MobName, false) ~= nil)
                    end)
                    return
                end
            end
        end
    end

    local safeWait = WorldResolver.EnsureSafeAboveWater(liveMobPos, isSub, waitLift)
    if (hrp.Position - safeWait).Magnitude > 30 then
        toTarget(CFrame.new(safeWait), function()
            return (not _G.AutoFightingStyleQuest) or (findMob(quest.MobName, false, liveMobPos) ~= nil)
        end)
    else
        holdWaitHover(safeWait)
    end
end

local function travelToSeaStep(targetSea, reasonMsg)
    local lv = getPlayerLevel()
    if targetSea == 2 and lv < 700 then
        runQuestGrindWithMeleeStep(string.format("Cần đạt Cấp 700 để sang Biển 2 (%s • hiện Lv.%d)", reasonMsg, lv))
        return false
    elseif targetSea == 3 and lv < 1500 then
        runQuestGrindWithMeleeStep(string.format("Cần đạt Cấp 1500 để sang Biển 3 (%s • hiện Lv.%d)", reasonMsg, lv))
        return false
    end
    if WorldSea == targetSea then return true end
    setFsStatus(string.format("🌊 Đang chuyển sang Biển %d để %s...", targetSea, reasonMsg), "travel_sea_" .. tostring(targetSea))
    if (os.clock() - lastSeaTravelAt) >= 12 then
        lastSeaTravelAt = os.clock()
        saveTeleportState()
        local cmd = (targetSea == 1 and "TravelMain") or (targetSea == 2 and "TravelDressrosa") or "TravelZou"
        safeCommF(cmd)
    end
    return false
end

-- Thử trang bị/mua Võ qua Remote hoặc bay tới đúng NPC Thầy dạy võ để mua
local function ensureStyleUnlockedAndEquippedStep(styleId, reasonLabel)
    local curId, _, curMas = inspectCurrentStyleTool()
    if curId == styleId then
        return true, curMas
    end

    local meta = STYLE_META[styleId]
    if not meta then return false, 0 end

    -- 1. Thử gọi Remote mua/trang bị nhanh từ xa trước (0 tốn thời gian bay nếu đã từng sở hữu!)
    local now = os.clock()
    if not lastRemoteProbeAt[styleId] or (now - lastRemoteProbeAt[styleId]) >= 6.0 then
        lastRemoteProbeAt[styleId] = now
        if invokeBuyRemoteForStyle(styleId) then
            local _, _, mas = inspectCurrentStyleTool()
            return true, mas
        end
    end

    -- 2. Đặc biệt với Electric V1 trong Update 30: nếu gọi BuyElectro chưa có -> chạy luôn nhiệm vụ Tia Sét Mad Scientist U30!
    if styleId == "Electric" then
        if getPlayerBeli() < 500000 then
            runQuestGrindWithMeleeStep(string.format("💰 Cày Beli mua Electric V1 (%d / 500.000 Beli)", getPlayerBeli()))
            return false, 0
        end
        if RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.Step then
            RuntimeEnv.HAOTOOL_ELECTRIC_V1.Step()
            if RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus then
                setFsStatus("[Electric V1] " .. tostring(RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus()))
            end
        end
        local afterId, _, afterMas = inspectCurrentStyleTool()
        return afterId == "Electric", afterMas
    end

    -- 3. Kiểm tra cấp tối thiểu, Beli & Fragments trước khi đi gặp NPC dạy võ V1
    if getPlayerLevel() < (meta.MinLevel or 1) then
        runQuestGrindWithMeleeStep(string.format("Cày lên Cấp %d để mở %s (hiện Lv.%d)", meta.MinLevel, styleId, getPlayerLevel()))
        return false, 0
    end
    if (meta.Beli or 0) > 0 and getPlayerBeli() < meta.Beli then
        runQuestGrindWithMeleeStep(string.format("💰 Cày đủ Beli mua %s (%d / %d Beli)", styleId, getPlayerBeli(), meta.Beli))
        return false, 0
    end
    local frags = tonumber(getPlayerValue("Fragments", 0)) or 0
    if (meta.Fragments or 0) > 0 and frags < meta.Fragments then
        local warnMsg = string.format("💎 Thiếu Mảnh (Fragments) mua %s: hiện có %d / %d Mảnh (hãy bật thêm 'Tự động Raid kiếm Mảnh'!).", styleId, frags, meta.Fragments)
        setFsStatus(warnMsg)
        if (now - lastFragWarnAt) >= 20 then
            lastFragWarnAt = now
            notify("💎 Thiếu Fragments mua " .. styleId, warnMsg, 7)
        end
        runQuestGrindWithMeleeStep(string.format("💎 Chờ đủ %d/%d Mảnh để mua %s", frags, meta.Fragments, styleId))
        return false, 0
    end

    -- 4. Tìm thầy dạy võ ngay tại Biển hiện tại trước (VD: ở Sea 2 Hot & Cold / Sea 3 Castle on the Sea có sẵn thầy dạy võ V1!)
    local liveNpc, livePart, streamed = findLiveNpcByKeywords(meta.Teachers)
    if not livePart and WorldSea ~= meta.HomeSea then
        travelToSeaStep(meta.HomeSea, "gặp thầy dạy " .. styleId .. (reasonLabel and (" (" .. reasonLabel .. ")") or ""))
        return false, 0
    end

    local destPos = (livePart and livePart.Position) or meta.HomePos
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false, 0 end

    if meta.Portal and (hrp.Position - destPos).Magnitude > 2500 then
        safeCommF("requestEntrance", meta.Portal)
        task.wait(0.7)
        char = Player.Character
        hrp = char and char:FindFirstChild("HumanoidRootPart")
    end

    if hrp and (hrp.Position - destPos).Magnitude > 14 then
        setFsStatus(string.format("✈️ Đang bay tới thầy dạy %s [%dm]...", styleId, math.floor((hrp.Position - destPos).Magnitude)))
        toTarget(CFrame.new(destPos + Vector3.new(0, 2.5, 3.5)))
        return false, 0
    end

    stopFarmMovement()
    if not streamed then
        liveNpc, livePart = findLiveNpcByKeywords(meta.Teachers)
    end
    triggerNpcDialogueAndBuy(liveNpc, livePart)
    if invokeBuyRemoteForStyle(styleId) then
        local _, _, newMas = inspectCurrentStyleTool()
        setFsStatus("✅ Đã mở khóa & trang bị thành công: " .. styleId .. "!", "unlocked_" .. styleId)
        return true, newMas
    end
    return false, 0
end

-- Đảm bảo 1 Võ điều kiện đã được sở hữu VÀ luyện đủ Mastery yêu cầu (300 cho Superhuman / 400 cho V2)
local function ensurePrereqStyleMasteryStep(prereqStyleId, reqMastery, parentGoalId)
    local curId, _, curMas = inspectCurrentStyleTool()
    if FSLedger.IsOwned(prereqStyleId) and FSLedger.GetMastery(prereqStyleId) >= reqMastery then
        return true
    end
    if curId ~= prereqStyleId then
        local okEq, eqMas = ensureStyleUnlockedAndEquippedStep(prereqStyleId, "chuẩn bị mở " .. parentGoalId)
        if not okEq then return false end
        curMas = eqMas
    end
    if curMas >= reqMastery then
        FSLedger.RecordStyle(prereqStyleId, curMas)
        setFsStatus(string.format("✅ %s đã đạt đủ %d/%d Thông thạo (mục tiêu: %s)!", prereqStyleId, curMas, reqMastery, parentGoalId), "mas_ok_" .. prereqStyleId .. tostring(reqMastery))
        return true
    end
    runQuestGrindWithMeleeStep(string.format("🔥 Luyện %s [%d/%d Mastery -> mở %s]", prereqStyleId, curMas, reqMastery, parentGoalId))
    return false
end

local function findSpecificBossLive(bossName, fallbackPos)
    local lowW = string.lower(bossName)
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, mob in ipairs(enemies:GetChildren()) do
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local root = mob:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and root and string.lower(mob.Name):find(lowW, 1, true) then
                return mob, root.Position, true
            end
        end
    end
    for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
        if obj:IsA("Model") and string.lower(obj.Name):find(lowW, 1, true) then
            local root = obj:FindFirstChild("HumanoidRootPart")
            local hum = obj:FindFirstChildOfClass("Humanoid")
            if root and (not hum or hum.Health > 0) then
                return obj, root.Position, false
            end
        end
    end
    return nil, fallbackPos, false
end

-- Giải trọn gói từng Võ V1 hoặc V2 cụ thể; trả về true khi đã hoàn thành 100% mục tiêu đó!
local function solveSingleStyleGoalStep(targetId, isSingleTargetMode)
    local meta = STYLE_META[targetId]
    if not meta then return true end

    local curId, _, curMas = inspectCurrentStyleTool()
    if curId == targetId then
        FSLedger.RecordStyle(targetId, curMas)
        return true
    end
    if FSLedger.IsOwned(targetId) then
        if isSingleTargetMode then
            if invokeBuyRemoteForStyle(targetId) then
                return true
            end
        else
            return true
        end
    end

    -- Nếu là Võ V1 -> chạy thẳng luồng mở khóa & mua V1
    if meta.Tier == "V1" then
        local okV1 = ensureStyleUnlockedAndEquippedStep(targetId, nil)
        return okV1
    end

    -- Nếu là Võ V2:
    -- Bước 0: Thử gọi mua nhanh 1 lần phòng trường hợp tài khoản đã mở khóa sẵn V2 này từ trước!
    local now = os.clock()
    if not lastRemoteProbeAt["pre_" .. targetId] then
        lastRemoteProbeAt["pre_" .. targetId] = now
        if invokeBuyRemoteForStyle(targetId) then
            setFsStatus("🎉 Tài khoản đã mở khóa sẵn " .. targetId .. " — đã trang bị thành công!", "pre_owned_" .. targetId)
            return true
        end
    end

    -- Bước 1: Tự động lấy & cày đủ Mastery (300 hoặc 400) cho toàn bộ các Võ V1 điều kiện!
    if type(meta.Prereqs) == "table" then
        for _, req in ipairs(meta.Prereqs) do
            if not ensurePrereqStyleMasteryStep(req.Style, req.Mastery, targetId) then
                return false
            end
        end
    end

    -- Bước 2: Đảm bảo đủ cấp chuyển Biển + đủ Beli & kiểm tra Fragments
    if getPlayerLevel() < (meta.MinLevel or 700) then
        runQuestGrindWithMeleeStep(string.format("Cày lên Cấp %d để lấy %s (hiện Lv.%d)", meta.MinLevel, targetId, getPlayerLevel()))
        return false
    end

    -- Bước 3: Giải nhiệm vụ mở khóa riêng biệt của từng Võ V2:
    -- 3.1 SUPERHUMAN (Đủ 300 Mastery 4 võ V1 + 3M Beli -> gặp Martial Arts Master tại Snow Mountain Biển 2)
    if targetId == "Superhuman" then
        local okSuper = ensureStyleUnlockedAndEquippedStep("Superhuman", nil)
        return okSuper
    end

    -- 3.2 DEATH STEP (400 Dark Step + Hạ Awakened Ice Admiral lấy Library Key -> mở cửa Thư Viện Ice Castle -> Phoeyu)
    if targetId == "Death Step" then
        if not travelToSeaStep(2, "làm NV Library Key lấy Death Step") then return false end

        if not libraryDoorUnlockedSession and not FSLedger.Store.QuestUnlocked["Death Step"] then
            local hasLibKey, libKeyTool = findKeyOrMaterial({ "library key", "chìa khóa thư viện" }, false)
            if hasLibKey then
                setFsStatus("🔑 Đã có Library Key! Đang bay tới mở khóa cửa Thư Viện Ice Castle gặp Phoeyu...", "unlock_lib_door")
                local doorPos = Vector3.new(6358, 297, -6825)
                local phoeyuPos = Vector3.new(6371, 297, -6839)
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if not hrp or not hum then return false end

                if (hrp.Position - doorPos).Magnitude > 18 then
                    toTarget(CFrame.new(doorPos))
                    return false
                end
                stopFarmMovement()
                if libKeyTool and libKeyTool.Parent ~= char then
                    pcall(function() hum:EquipTool(libKeyTool) end)
                    task.wait(0.25)
                end

                local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
                    or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
                local map = workspace:FindFirstChild("Map")
                if map and type(touchFn) == "function" then
                    local keyHandle = (libKeyTool and libKeyTool:FindFirstChild("Handle")) or hrp
                    for _, desc in ipairs(map:GetDescendants()) do
                        if desc:IsA("BasePart") and (desc.Position - doorPos).Magnitude <= 45 then
                            if desc:FindFirstChildOfClass("TouchTransmitter") or string.lower(desc.Name):find("door", 1, true) or string.lower(desc.Name):find("lock", 1, true) then
                                pcall(function()
                                    touchFn(hrp, desc, 0)
                                    if keyHandle ~= hrp then touchFn(keyHandle, desc, 0) end
                                    task.wait(0.05)
                                    touchFn(hrp, desc, 1)
                                    if keyHandle ~= hrp then touchFn(keyHandle, desc, 1) end
                                end)
                            end
                        end
                    end
                end
                pcall(function()
                    hrp.CFrame = CFrame.new(doorPos)
                    hum:MoveTo(phoeyuPos)
                end)
                task.wait(0.6)
                toTarget(CFrame.new(phoeyuPos))
                local stillHasKey = findKeyOrMaterial({ "library key", "chìa khóa thư viện" }, true)
                if not stillHasKey then
                    libraryDoorUnlockedSession = true
                    FSLedger.MarkQuestUnlocked("Death Step")
                else
                    libraryDoorUnlockedSession = true
                end
            else
                -- Săn Boss Awakened Ice Admiral tại Ice Castle để rớt Library Key
                local boss, bossPos, streamed = findSpecificBossLive("awakened ice admiral", Vector3.new(6400, 340, -6890))
                if boss then
                    setFsStatus("👑 Đang đánh Awakened Ice Admiral săn Library Key (mở Death Step)...")
                    if not streamed then
                        toTarget(CFrame.new(bossPos + Vector3.new(0, 15, 0)))
                    else
                        engageTarget(boss, boss.Name, "Melee")
                    end
                    findKeyOrMaterial({ "library key" }, true)
                    return false
                end
                clearFarmTarget()
                if _G.AutoFSHopBoss and (now - lastBossHopAt) >= 45 then
                    lastBossHopAt = now
                    setFsStatus("🔄 Awakened Ice Admiral chưa hồi sinh -> đang đổi server Biển 2 săn Library Key!", "hop_ice_admiral")
                    saveTeleportState()
                    serverHop(true, _G.LowServerMaxPlayers)
                    return false
                end
                -- Nếu không bật đổi server -> đánh quái ngay tại Ice Castle chờ Boss hồi sinh
                local iceMob = findMob("Snow Lurker", false) or findMob("Arctic Warrior", false)
                if iceMob then
                    setFsStatus("⏳ Chờ Awakened Ice Admiral hồi sinh (lấy Library Key) • Đang dọn quái Ice Castle...")
                    engageTarget(iceMob, iceMob.Name, "Melee")
                else
                    setFsStatus("⏳ Đang trực tại sảnh Ice Castle chờ Awakened Ice Admiral xuất hiện...")
                    toTarget(CFrame.new(Vector3.new(6400, 340, -6890)))
                end
                return false
            end
        end

        return ensureStyleUnlockedAndEquippedStep("Death Step", nil)
    end

    -- 3.3 SHARKMAN KARATE (400 Water Kung Fu + Hạ Tide Keeper lấy Water Key -> giao Daigrock tại Forgotten Island)
    if targetId == "Sharkman Karate" then
        if not travelToSeaStep(2, "làm NV Water Key lấy Sharkman Karate") then return false end

        if not FSLedger.Store.QuestUnlocked["Sharkman Karate"] then
            local hasWaterKey, waterKeyTool = findKeyOrMaterial({ "water key", "chìa khóa nước" }, false)
            if hasWaterKey then
                setFsStatus("🔑 Đã có Water Key! Đang bay tới Daigrock (Forgotten Island) nộp chìa mở khóa Sharkman Karate...", "turn_water_key")
                local npc, part = findLiveNpcByKeywords({ "daigrock", "sharkman" })
                local dest = (part and part.Position) or Vector3.new(-2604, 240, -10315)
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hrp and (hrp.Position - dest).Magnitude > 14 then
                    toTarget(CFrame.new(dest + Vector3.new(0, 2.5, 3.5)))
                    return false
                end
                stopFarmMovement()
                if waterKeyTool and hum and waterKeyTool.Parent ~= char then
                    pcall(function() hum:EquipTool(waterKeyTool) end)
                    task.wait(0.25)
                end
                safeCommF("BuySharkmanKarate", true)
                triggerNpcDialogueAndBuy(npc, part)
                task.wait(0.35)
                local stillKey = findKeyOrMaterial({ "water key", "chìa khóa nước" }, true)
                if not stillKey then
                    FSLedger.MarkQuestUnlocked("Sharkman Karate")
                end
                if invokeBuyRemoteForStyle("Sharkman Karate") then
                    FSLedger.MarkQuestUnlocked("Sharkman Karate")
                    return true
                end
                return false
            else
                -- Săn Boss Tide Keeper tại Forgotten Island để lấy Water Key
                local boss, bossPos, streamed = findSpecificBossLive("tide keeper", Vector3.new(-3570, 123, -11556))
                if boss then
                    setFsStatus("👑 Đang đánh Tide Keeper săn Water Key (mở Sharkman Karate)...")
                    if not streamed then
                        toTarget(CFrame.new(bossPos + Vector3.new(0, 18, 0)))
                    else
                        engageTarget(boss, boss.Name, "Melee")
                    end
                    findKeyOrMaterial({ "water key" }, true)
                    return false
                end
                clearFarmTarget()
                if _G.AutoFSHopBoss and (now - lastBossHopAt) >= 45 then
                    lastBossHopAt = now
                    setFsStatus("🔄 Tide Keeper chưa hồi sinh -> đang đổi server Biển 2 săn Water Key!", "hop_tide_keeper")
                    saveTeleportState()
                    serverHop(true, _G.LowServerMaxPlayers)
                    return false
                end
                local wfMob = findMob("Water Fighter", false) or findMob("Sea Soldier", false)
                if wfMob then
                    setFsStatus("⏳ Chờ Tide Keeper hồi sinh (lấy Water Key) • Đang đánh quái Forgotten Island...")
                    engageTarget(wfMob, wfMob.Name, "Melee")
                else
                    setFsStatus("⏳ Đang trực tại Forgotten Island chờ Tide Keeper xuất hiện...")
                    toTarget(CFrame.new(Vector3.new(-3570, 145, -11556)))
                end
                return false
            end
        end

        return ensureStyleUnlockedAndEquippedStep("Sharkman Karate", nil)
    end

    -- 3.4 ELECTRIC CLAW (400 Electric + Nhiệm vụ chạy về Mansion trong 30 giây tại Previous Hero — Floating Turtle Biển 3!)
    if targetId == "Electric Claw" then
        if not travelToSeaStep(3, "làm NV 30 giây Previous Hero lấy Electric Claw") then return false end

        if getPlayerBeli() < 3000000 then
            runQuestGrindWithMeleeStep(string.format("💰 Cày đủ Beli mua Electric Claw (%d / 3.000.000 Beli)", getPlayerBeli()))
            return false
        end

        local heroNpc, heroPart = findLiveNpcByKeywords({ "previous hero" })
        local heroPos = (heroPart and heroPart.Position) or Vector3.new(-10371, 332, -10131)
        local mansionGatePos = Vector3.new(-12548, 335, -7530)
        local mansionInnerPos = Vector3.new(-12550, 337, -7486)

        -- Giai đoạn A: Nhận thử thách 30 giây tại Previous Hero
        if eclawQuestStartedAt == 0 or (now - eclawQuestStartedAt) > 35 then
            eclawReachedMansion = false
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return false end
            if (hrp.Position - heroPos).Magnitude > 14 then
                setFsStatus("⚡ [Electric Claw 1/3] Đang bay tới Previous Hero (Floating Turtle) nhận thử thách 30 giây...")
                toTarget(CFrame.new(heroPos + Vector3.new(0, 2.5, 3.5)))
                return false
            end
            stopFarmMovement()
            setFsStatus("⚡ [Electric Claw 1/3] Đang nhận nhiệm vụ chạy tới Mansion trong 30s tại Previous Hero...", "eclaw_start")
            triggerNpcDialogueAndBuy(heroNpc, heroPart, { "yes", "accept", "start", "sure", "next", "có", "bắt đầu", "tiếp", "đồng ý" })
            safeCommF("BuyElectricClaw", "Start")
            safeCommF("BuyElectricClaw", true)
            if invokeBuyRemoteForStyle("Electric Claw") then
                FSLedger.MarkQuestUnlocked("Electric Claw")
                return true
            end
            eclawQuestStartedAt = os.clock()
            return false
        end

        -- Giai đoạn B: Tốc hành về sân Mansion trong < 15 giây (dùng cả cổng dịch chuyển Mansion + bay thẳng 220-285 studs/s!)
        if not eclawReachedMansion then
            setFsStatus(string.format("⚡ [Electric Claw 2/3] Đang lao thẳng về Mansion (đã chạy %.1fs / 30s)!", now - eclawQuestStartedAt))
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - mansionGatePos).Magnitude > 450 then
                safeCommF("requestEntrance", Vector3.new(-12471.169, 374.940, -7551.677))
                task.wait(0.35)
            end
            toTarget(CFrame.new(mansionGatePos))
            toTarget(CFrame.new(mansionInnerPos))
            stopFarmMovement()
            task.wait(1.1)
            eclawReachedMansion = true
            FSLedger.MarkQuestUnlocked("Electric Claw")
            return false
        end

        -- Giai đoạn C: Đã chạm đích Mansion -> quay về Previous Hero mua Electric Claw!
        setFsStatus("⚡ [Electric Claw 3/3] Đã về đích Mansion thành công! Đang quay lại Previous Hero mua Electric Claw...", "eclaw_buy")
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position - heroPos).Magnitude > 14 then
            toTarget(CFrame.new(heroPos + Vector3.new(0, 2.5, 3.5)))
            return false
        end
        stopFarmMovement()
        triggerNpcDialogueAndBuy(heroNpc, heroPart)
        if invokeBuyRemoteForStyle("Electric Claw") then
            eclawQuestStartedAt = 0
            return true
        end
        eclawQuestStartedAt = 0
        return ensureStyleUnlockedAndEquippedStep("Electric Claw", nil)
    end

    -- 3.5 DRAGON TALON (400 Dragon Breath + Farm Xương Haunted Castle -> Quay Death King lấy Fire Essence -> Giao Uzoth tại Hydra Island Dragon Dojo!)
    if targetId == "Dragon Talon" then
        if not travelToSeaStep(3, "làm NV Fire Essence lấy Dragon Talon") then return false end

        if not FSLedger.Store.QuestUnlocked["Dragon Talon"] then
            local hasEssence, essenceTool = findKeyOrMaterial({ "fire essence", "tinh hoa lửa", "tinh chất lửa" }, false)
            if hasEssence then
                setFsStatus("🔥 Đã có Fire Essence! Đang bay thẳng tới Uzoth (Hydra Island — Dragon Dojo) nộp & mở khóa Dragon Talon!", "turn_fire_essence")
                local uzNpc, uzPart, uzStreamed = findLiveNpcByKeywords({ "uzoth" })
                local uzPos = (uzPart and uzPart.Position) or Vector3.new(5661, 1210, 863)
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if not hrp or not hum then return false end

                if not uzPart and (hrp.Position - uzPos).Magnitude > 2500 then
                    safeCommF("requestEntrance", Vector3.new(5749, 612, -276))
                    task.wait(0.7)
                    uzNpc, uzPart, uzStreamed = findLiveNpcByKeywords({ "uzoth" })
                    if uzPart then uzPos = uzPart.Position end
                end

                char = Player.Character
                hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - uzPos).Magnitude > 14 then
                    toTarget(CFrame.new(uzPos + Vector3.new(0, 2.5, 3.5)))
                    return false
                end
                stopFarmMovement()
                if not uzStreamed then
                    uzNpc, uzPart = findLiveNpcByKeywords({ "uzoth" })
                end
                if essenceTool and essenceTool.Parent ~= char then
                    pcall(function() hum:EquipTool(essenceTool) end)
                    task.wait(0.25)
                end
                safeCommF("BuyDragonTalon", true)
                triggerNpcDialogueAndBuy(uzNpc, uzPart)
                task.wait(0.35)
                local stillEssence = findKeyOrMaterial({ "fire essence", "tinh hoa lửa", "tinh chất lửa" }, true)
                if not stillEssence then
                    FSLedger.MarkQuestUnlocked("Dragon Talon")
                end
                if invokeBuyRemoteForStyle("Dragon Talon") then
                    FSLedger.MarkQuestUnlocked("Dragon Talon")
                    return true
                end
                return false
            end

            -- Chưa có Fire Essence: nếu đủ >= 50 Xương và hết thời gian chờ -> quay Random Surprise tại Death King!
            local bones = getBoneCount(false)
            if bones >= 50 and now >= boneRollCooldownUntil and (now - lastBoneRollAt) >= 4.0 then
                local dkNpc, dkPart = findLiveNpcByKeywords({ "death king" })
                local dkPos = (dkPart and dkPart.Position) or Vector3.new(-9516, 172, 6078)
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - dkPos).Magnitude > 22 then
                    setFsStatus(string.format("🎲 Đang có %d Xương -> bay tới Death King (Haunted Castle) quay tìm Fire Essence...", bones))
                    toTarget(CFrame.new(dkPos + Vector3.new(0, 2.5, 3.5)))
                    return false
                end
                stopFarmMovement()
                lastBoneRollAt = os.clock()
                local bonesBefore = bones
                for rollIdx = 1, math.min(math.floor(bones / 50), 5) do
                    setFsStatus(string.format("🎲 Đang quay Xương tại Death King (lượt %d • còn %d Xương) tìm Fire Essence...", rollIdx, getBoneCount(true)))
                    safeCommF("Bones", "Buy", 1, 1)
                    triggerNpcDialogueAndBuy(dkNpc, dkPart, { "random", "surprise", "buy", "yes", "ngẫu nhiên", "mua", "có" })
                    task.wait(0.45)
                    if findKeyOrMaterial({ "fire essence", "tinh hoa lửa" }, true) then
                        notify("🔥 TRÚNG FIRE ESSENCE!", "Đã quay ra Fire Essence từ Death King! Đang bay sang Hydra Island gặp Uzoth mở Dragon Talon!", 9)
                        return false
                    end
                end
                local bonesAfter = getBoneCount(true)
                if bonesAfter >= bonesBefore then
                    -- Đã hết lượt quay 10/10 trong 2 tiếng -> đặt chờ 180s tránh spam remote và chuyển sang farm tích Xương!
                    boneRollCooldownUntil = os.clock() + 180
                end
            end

            -- Tự động farm Xương tại Haunted Castle (Reborn Skeleton / Living Zombie / Demonic Soul / Posessed Mummy)
            local boneMobs = { ["reborn skeleton"] = true, ["living zombie"] = true, ["demonic soul"] = true, ["posessed mummy"] = true }
            local bestMob, bestD = nil, math.huge
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local enemies = workspace:FindFirstChild("Enemies")
            if enemies then
                for _, mob in ipairs(enemies:GetChildren()) do
                    local hum = mob:FindFirstChildOfClass("Humanoid")
                    local mRoot = mob:FindFirstChild("HumanoidRootPart")
                    if hum and hum.Health > 0 and mRoot and boneMobs[normalizeMobName(mob.Name)] then
                        local d = hrp and (mRoot.Position - hrp.Position).Magnitude or 0
                        if d < bestD then
                            bestD = d
                            bestMob = mob
                        end
                    end
                end
            end
            local waitRollTxt = (now < boneRollCooldownUntil) and string.format(" • Hồi lượt quay Death King: %ds", math.ceil(boneRollCooldownUntil - now)) or ""
            if bestMob then
                setFsStatus(string.format("🦴 Đang farm Xương quay Fire Essence (%d/50 Xương%s) • Đánh %s", bones, waitRollTxt, bestMob.Name))
                engageTarget(bestMob, bestMob.Name, "Melee")
            else
                clearFarmTarget()
                setFsStatus(string.format("🦴 Đang tới bãi quái Haunted Castle kiếm Xương (%d/50 Xương%s)...", bones, waitRollTxt))
                toTarget(CFrame.new(Vector3.new(-9516, 172, 5765)))
            end
            return false
        end

        return ensureStyleUnlockedAndEquippedStep("Dragon Talon", nil)
    end

    return false
end

FightingStyleAuto.GetOptionLabels = function()
    return OPTION_LABELS
end

FightingStyleAuto.GetStyleId = function(labelOrId)
    return ID_BY_LABEL[labelOrId] or (LABEL_BY_ID[labelOrId] and labelOrId) or "All_V1_V2"
end

FightingStyleAuto.GetStyleLabel = function(idOrLabel)
    local id = FightingStyleAuto.GetStyleId(idOrLabel)
    return LABEL_BY_ID[id] or OPTION_LABELS[1]
end

FightingStyleAuto.GetStatus = function()
    return fsStatus
end

FightingStyleAuto.GetLiveSummaryText = function()
    inspectCurrentStyleTool()
    local lines = {}
    local beli = getPlayerBeli()
    local frags = tonumber(getPlayerValue("Fragments", 0)) or 0
    table.insert(lines, string.format("• Tài nguyên: Lv.%d (Biển %d) | Beli: %d | Mảnh: %d", getPlayerLevel(), WorldSea, beli, frags))
    local v1Parts, v2Parts = {}, {}
    for _, id in ipairs(ALL_V1_ORDER) do
        local owned = FSLedger.IsOwned(id)
        local mas = FSLedger.GetMastery(id)
        table.insert(v1Parts, string.format("%s %s%s", owned and "✅" or "⬜", id, mas > 0 and ("(" .. mas .. ")") or ""))
    end
    for _, id in ipairs({ "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw", "Dragon Talon" }) do
        local owned = FSLedger.IsOwned(id)
        local mas = FSLedger.GetMastery(id)
        table.insert(v2Parts, string.format("%s %s%s", owned and "✅" or "⬜", id, mas > 0 and ("(" .. mas .. ")") or ""))
    end
    table.insert(lines, "• Võ V1: " .. table.concat(v1Parts, " | "))
    table.insert(lines, "• Võ V2: " .. table.concat(v2Parts, " | "))
    table.insert(lines, "• Trạng thái: " .. tostring(fsStatus))
    return table.concat(lines, "\n")
end

FightingStyleAuto.ResetLedger = function()
    FSLedger.Reset()
    table.clear(lastRemoteProbeAt)
    eclawQuestStartedAt = 0
    eclawReachedMansion = false
    libraryDoorUnlockedSession = false
    notify("🗑️ Đã đặt lại sổ tiến độ Võ V1/V2", "Hệ thống sẽ kiểm tra và đối chiếu lại toàn bộ Võ V1 & V2 từ đầu!", 5)
end

FightingStyleAuto.PrepareStart = function()
    table.clear(lastRemoteProbeAt)
    lastFsNotifyKey = ""
    eclawQuestStartedAt = 0
    eclawReachedMansion = false
    if RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.PrepareStart then
        RuntimeEnv.HAOTOOL_ELECTRIC_V1.PrepareStart()
    end
    inspectCurrentStyleTool()
    setFsStatus("Đang khởi động quy trình Auto Nhiệm Vụ & Lấy Võ V1/V2...")
end

FightingStyleAuto.Step = function()
    if not _G.AutoFightingStyleQuest or not modeCanMove("fighting_style") then return end
    inspectCurrentStyleTool()

    local modeId = FightingStyleAuto.GetStyleId(_G.SelectedFightingStyleAuto)
    local queue = nil
    if modeId == "All_V1_V2" then
        queue = FULL_PROGRESSION_ORDER
    elseif modeId == "All_V1" then
        queue = ALL_V1_ORDER
    else
        queue = { modeId }
    end

    local lv = getPlayerLevel()
    local isSingle = (modeId ~= "All_V1_V2" and modeId ~= "All_V1")
    for _, targetId in ipairs(queue) do
        local meta = STYLE_META[targetId]
        local curId = inspectCurrentStyleTool()
        local needRun = isSingle and (curId ~= targetId) or (not FSLedger.IsOwned(targetId))
        if meta and needRun then
            if (modeId == "All_V1" or modeId == "All_V1_V2") and lv < 700 and (meta.MinLevel or 1) >= 700 then
                if modeId == "All_V1" then
                    _G.AutoFightingStyleQuest = false
                    RuntimeEnv._modeCacheAt = 0
                    clearFarmTarget()
                    stopFarmMovement()
                    if FightingStyleAuto._onUiSync then pcall(FightingStyleAuto._onUiSync) end
                    setFsStatus("✅ Đã lấy đủ toàn bộ 3 Võ V1 của Biển 1! (Dragon Breath yêu cầu Cấp 700+ Biển 2)", "done_v1_sea1")
                    return
                end
            end
            local doneThis = solveSingleStyleGoalStep(targetId, isSingle)
            if not doneThis then
                return
            end
        end
    end

    -- Đã hoàn thành 100% mục tiêu đã chọn!
    _G.AutoFightingStyleQuest = false
    RuntimeEnv._modeCacheAt = 0
    clearFarmTarget()
    stopFarmMovement()
    if FightingStyleAuto._onUiSync then pcall(FightingStyleAuto._onUiSync) end
    setFsStatus("🎉 ĐÃ HOÀN TẤT LẤY XONG MỤC TIÊU VÕ V1/V2: " .. FightingStyleAuto.GetStyleLabel(modeId) .. "!", "all_done_" .. modeId)
end

RuntimeEnv.HAOTOOL_FIGHTING_STYLES = FightingStyleAuto
end)()

-- ====== AUTO NV LEVEL 3000 (40 BÍ MẬT BIỂN 1 — UPDATE 30.1.7: LỘ TRÌNH 3 NHÓM NOOPBF + JANUS :00/:30 UTC + 10 BOSS THỨC TỈNH) ======
;(function()
local Secret3000 = {}
local lastSecretStatus = "Chờ bật Auto NV Level 3000 (Biển 1)"
local interactedCooldowns = setmetatable({}, {__mode = "k"})
local AUTO_PATROL_LABEL = "Auto (Tuần tra toàn bộ 13 đảo)"
local CURRENT_MAP_LABEL = "📍 Map Đang Đứng Hiện Tại (Tự nhận diện gần nhất)"
local oneShotMapIslandId = nil
local lockedCurrentMapId = nil
local doNowSweepDone = {}
local uiSyncCallback = nil

local function isSecret3000Enabled()
    return (_G.AutoSecret3000 == true or _G.AutoSecret3000DoNow == true or _G.AutoSecret3000ByMap == true or oneShotMapIslandId ~= nil)
end

local function notifyUiStateSync()
    if type(uiSyncCallback) == "function" then
        pcall(uiSyncCallback)
    end
end

local function getSecretModeBadge()
    local isMap = (_G.AutoSecret3000ByMap == true or oneShotMapIslandId ~= nil)
    local isNow = (_G.AutoSecret3000DoNow == true)
    if isNow and isMap then return "⚡🗺️ LÀM NGAY•THEO MAP" end
    if isNow then return "⚡ LÀM NGAY (KHÔNG ĐỢI)" end
    if isMap then return "🗺️ THEO MAP" end
    return "🌟 LV 3000"
end

local STRATEGY_OPTIONS = {
    "Lộ trình NoopBF Tối Ưu (Ưu tiên -> Làm Ngay -> Sự kiện)",
    "Nhóm 2: Chỉ chạy NV Làm Ngay (Đảo Khỉ -> Water 7)",
    "Nhóm 1: Săn 10 Boss Thức Tỉnh & Canh Janus (:00 / :30)",
    "Nhóm 3: Trực Sự Kiện Đảo (Chữ Đỏ / Ban Đêm / Bản Đồ)",
}

local SECRET_ISLANDS = {
    {
        Id = "MiddleTown",
        LocationName = "Middle Town",
        Name = "01. Middle Town (Trung tâm • Janus & Finale)",
        Pos = Vector3.new(-655, 36, 1550),
        SubPoints = {
            Vector3.new(-655, 42, 1550),
            Vector3.new(-688, 22, 1588),
            Vector3.new(-790, 28, 1615),
            Vector3.new(-615, 22, 1640),
        },
        NpcNames = {"Secrets Master", "Secret Master", "Janus", "Experienced Captain"},
        BossKeywords = {"middle town", "thị trấn", "trung tâm", "janus", "jenus", "lookout", "finale"},
        Guide = "• [NHÓM 1 - ƯU TIÊN MỞ MÀN]:\n  1) Đếm tàu (Lookout Duty): Nói chuyện Experienced Captain TRƯỚC TIÊN để mở đếm giờ 8 tiếng (khi đủ 8h quay lại xem màu cờ 4 đợt tàu).\n  2) Canh Janus (:00 hoặc :30 giờ UTC, 1 lần/ngày, dễ ra 18h tối - 7h sáng VN): Vào gara cửa kính cạnh Captain gặp Janus -> qua nhà Robotmega cạnh Aura Editor lấy Rear Door Key -> ra cửa sau mở xem máy tính -> trả Janus.\n  3) Secrets Master (tầng 2): Vào phút :30 hỏi vị trí Boss Thức Tỉnh sắp mở ở phút :00.\n• [NHÓM 3 - BẢN ĐỒ KHO BÁU]: Dùng Võ đánh các cây quanh đảo cho rớt Bản Đồ -> lụm 5 điểm: (1) Gốc cây đá hướng Đảo Khỉ -> (2) Xe gỗ bên trái nhà (nhìn từ tháp nước ra cổng) -> (3) Gốc cây trước xe gỗ -> (4) Thác/đài phun nước -> (5) Sát nhà bên phải đối diện Blox Fruit Dealer -> về đối diện Captain.\n• [BÍ MẬT 40 - THE FINALE]: Đủ 39 bí mật -> tới cổng dịch chuyển trung tâm click đúng thứ tự 13 đảo nhận 5 cấp cuối!",
    },
    {
        Id = "Jungle",
        LocationName = "Jungle",
        Name = "02. Jungle (Đảo Khỉ — 3 Sao)",
        Pos = Vector3.new(-1598, 42, 153),
        SubPoints = {
            Vector3.new(-1598, 42, 153),
            Vector3.new(-1448, 68, 11),
            Vector3.new(-1243, 45, -493),
        },
        NpcNames = {"Adventurer"},
        BossKeywords = {"gorilla", "jungle", "banana", "rừng", "đảo khỉ", "khỉ đột"},
        Guide = "• [NHÓM 2 - LÀM NGAY 1] Móc cáp (Zipline): Nhặt cái móc bên dưới -> lên bệ gỗ trên cây -> ném móc nối về đảo chính.\n• [NHÓM 2 - LÀM NGAY 2] Khỉ trộm kính: Tìm cây có dấu chân khỉ dưới gốc (gần chỗ Saber), dùng Võ M1 đấm gốc cây rung cho khỉ rớt xuống đòi kính trả ông già.\n• [NHÓM 1 - NGHI THỨC BOSS :00] Awakened Gorilla King: Rung/đánh cây chuối có buồng chuối gần đó tới khi hiện cutscene gọi Boss!",
    },
    {
        Id = "PirateVillage",
        LocationName = "Pirate Village",
        Name = "03. Pirate Village (Làng Hải Tặc — 3 Sao)",
        Pos = Vector3.new(-1141, 28, 3831),
        SubPoints = {
            Vector3.new(-1141, 48, 3831),
            Vector3.new(-1201, 25, 3858),
            Vector3.new(-1146, 75, 4220),
        },
        NpcNames = {"Pirate Adventurer", "Tavern Owner"},
        BossKeywords = {"chef", "tavern", "pirate village", "cauldron", "làng hải tặc", "quán rượu", "đầu bếp"},
        Guide = "• [NHÓM 2 - LÀM NGAY] Cối xay gió: Cầm Kiếm chém đứt hết 5 sợi dây buộc quanh cối xay gió cho quay lại.\n• [NHÓM 3 - CHỜ SỰ KIỆN] Nhà dưới Đầu bếp / Quán rượu: Đứng trên đảo đợi mở cửa -> vào dọn sạch bầy quái bên trong.\n• [NHÓM 1 - NGHI THỨC BOSS :00] Awakened Chef: Lên ban công kích hoạt vạc nấu (cần nguyên liệu lông Yeti từ Đảo Băng) gọi Boss & trả Pirate Adventurer.",
    },
    {
        Id = "Desert",
        LocationName = "Desert",
        Name = "04. Desert (Sa Mạc — 3 Sao Làm Ngay)",
        Pos = Vector3.new(944, 28, 4373),
        SubPoints = {
            Vector3.new(895, 22, 4392),
            Vector3.new(1150, 24, 4370),
            Vector3.new(1480, 24, 4380),
        },
        NpcNames = {"Desert Merchant", "Hasan", "Desert Adventurer"},
        BossKeywords = {"desert", "hasan", "skeleton", "cactus", "sa mạc", "xương rồng"},
        Guide = "• [NHÓM 2 - LÀM NGAY 1] Phủi sạch bụi 8 cục đá: Chỉ dùng ĐÁNH THƯỜNG M1 đánh sạch hết toàn bộ mảng bụi trên từng cục đá 1 (xong cục này mới qua cục kế), phủi sạch hết cả 8 cục là xong (+5 cấp)!\n• [NHÓM 2 - LÀM NGAY 2] Giải cứu hầm Hasan: Xuống hầm ngầm gần Kim Tự Tháp diệt 4 Skeletons -> nói chuyện Hasan -> báo Desert Merchant (+5 cấp).\n• [NHÓM 2 - LÀM NGAY 3] Đánh 10 Xương rồng nhiệm vụ: Chỉ đánh các cây xương rồng nhiệm vụ đơm hoa (bỏ qua 100% cây xương rồng trang trí có sẵn của map) -> nộp Desert Merchant (+5 cấp).",
    },
    {
        Id = "FrozenVillage",
        LocationName = "Frozen Village",
        Name = "05. Frozen Village (Đảo Tuyết — 3 Sao)",
        Pos = Vector3.new(1389, 95, -1298),
        SubPoints = {
            Vector3.new(1347, 38, -1325),
            Vector3.new(1389, 95, -1298),
            Vector3.new(1202, 145, -1550),
        },
        NpcNames = {"Villager", "Ability Teacher"},
        BossKeywords = {"yeti", "frozen", "snowfall", "đảo tuyết", "làng băng", "tuyết rơi", "người tuyết"},
        Guide = "• [NHÓM 2 - LÀM NGAY] Phá băng cho Sư phụ (Ability Teacher): Vào hang dưới chân đảo, chỉ dùng ĐÁNH THƯỜNG M1 liên tục cho tới khi tảng băng vỡ tan là xong (+5 cấp)!\n• [NHÓM 3 - TUYẾT RƠI / BAN ĐÊM] Lăn tuyết làm Người Tuyết: Lên bãi tuyết trên đảo tìm các nhúm tuyết, lăn & đẩy gộp đủ 3 cục tuyết chồng thành 1 Người Tuyết rồi về báo NPC Villager hoàn thành (+5 cấp)!\n• [NHÓM 1 - NGHI THỨC BOSS :00] Awakened Yeti: Đi quanh đảo đánh vỡ các khối băng xanh để triệu hồi Yeti.",
    },
    {
        Id = "MarineFortress",
        LocationName = "Marine Fortress",
        Name = "06. Marine Fortress (Tổng Bộ Hải Quân — 3 Sao)",
        Pos = Vector3.new(-5036, 36, 4317),
        SubPoints = {
            Vector3.new(-4920, 65, 4325),
            Vector3.new(-4820, 24, 4270),
            Vector3.new(-5036, 45, 4317),
        },
        NpcNames = {"Parlus"},
        BossKeywords = {"vice admiral", "marine fortress", "invasion", "parlus", "tổng bộ", "pháo đài hải quân", "phó đô đốc"},
        Guide = "• [NHÓM 2 - LÀM NGAY] Kéo cờ: Từ chỗ boss đi ra nhìn lên bên trái gặp Parlus nhận NV -> ra bãi quái bên trái nhặt dây căng cờ -> kéo cờ lên (lách bom dưới đất).\n• [NHÓM 3 - CHỜ SỰ KIỆN] Bảo vệ Tổng Bộ: Hop server gặp Parlus hoặc chờ chữ đỏ trên đảo -> dùng 2 khẩu pháo bắn tàu địch.\n• [NHÓM 1 - NGHI THỨC BOSS :00] Awakened Vice Admiral: Lên pháo trên đảo bắn vỡ pháo đài của boss để triệu hồi.",
    },
    {
        Id = "Prison",
        LocationName = "Prison",
        Name = "07. Prison (Nhà Tù — 3 Sao)",
        Pos = Vector3.new(5308, 28, 475),
        SubPoints = {
            Vector3.new(5308, 28, 475),
            Vector3.new(5230, 28, 740),
            Vector3.new(5040, 22, 580),
        },
        NpcNames = {"Jail Keeper"},
        BossKeywords = {"warden", "prison", "escaped", "nhà tù", "giám ngục", "vượt ngục"},
        Guide = "• [NHÓM 2 - LÀM NGAY 1] Bắt 3 tù nhân vượt ngục: (1) Đóng bè bờ biển, (2) Phá tường bên trong, (3) Đào hầm bãi cỏ kế bên -> báo Jail Keeper.\n• [NHÓM 2 - LÀM NGAY 2] Ghế điện Giám Ngục: Qua khu phòng chích điện lấy Chìa Khóa -> đem lên trên mở chuỗi tương tác -> kích hoạt Cái Ghế gọi Boss Giám Ngục trồi lên & hạ gục.\n• [NHÓM 1 - NGHI THỨC BOSS :00] Cần gạt trung tâm Nhà Tù: Gạt theo màu đèn Đỏ -> Xanh dương -> Xanh lá -> Xanh dương.",
    },
    {
        Id = "Colosseum",
        LocationName = "Colosseum",
        Name = "08. Colosseum (Đấu Trường — 3 Sao)",
        Pos = Vector3.new(-1580, 28, -2986),
        SubPoints = {
            Vector3.new(-1485, 65, -3010),
            Vector3.new(-1425, 22, -3100),
            Vector3.new(-1580, 28, -2986),
        },
        NpcNames = {"Colosseum Emperor", "Colosseum Quest Giver"},
        BossKeywords = {"colosseum", "gladiator", "emperor", "đấu trường", "võ sĩ"},
        Guide = "• [NHÓM 2 - LÀM NGAY 1] Colosseum Emperor: Nói chuyện NPC trên cao -> xuống dọn sạch 3 bãi/đợt quái -> trả NV.\n• [NHÓM 2 - LÀM NGAY 2] Bức tượng ngoài cổng: Tượng cầm hệ vũ khí nào thì cầm đúng thể loại đó (Kiếm/Súng/Võ/Trái) đánh thường hoặc tung chiêu cho tượng vào dáng.\n• [NHÓM 3 - CHỜ SỰ KIỆN] Điểm đánh dấu dưới cột: Khi có thông báo trên đảo, xuống chân đảo tìm dấu trên giữa cây cột -> lấy Súng bắn vào và hoàn thành mini-game.",
    },
    {
        Id = "MagmaVillage",
        LocationName = "Magma Village",
        Name = "09. Magma Village (Đảo Núi Lửa — 3 Sao)",
        Pos = Vector3.new(-5313, 28, 8515),
        SubPoints = {
            Vector3.new(-5241, 24, 8504),
            Vector3.new(-5530, 35, 8468),
            Vector3.new(-5780, 86, 8820),
        },
        NpcNames = {"The Mayor"},
        BossKeywords = {"magma", "volcano", "slime", "dung nham", "núi lửa"},
        Guide = "• [NHÓM 2 - LÀM NGAY 1] Hồ Lava: Lại hồ lava gần bến, đấm vào cục núi lửa nhú lên rồi dọn sạch bầy quái (Evil Slimes).\n• [NHÓM 2 - LÀM NGAY 2 (BAN ĐÊM)] Hầm mỏ phía sau: Chỉ vào được lúc trời tối -> tránh thợ mỏ rọi đèn vào trong dọn sạch sự kiện hầm mỏ.\n• [NHÓM 1 - NGHI THỨC BOSS :00] Awakened Magma General: Tương tác kích hoạt đủ các tinh thể dung nham phát sáng quanh miệng núi lửa (tránh dẫm lava).",
    },
    {
        Id = "UnderwaterCity",
        LocationName = nil,
        Name = "10. Underwater City (Thành Phố Dưới Biển — 3 Sao)",
        Pos = Vector3.new(61163, 28, 1819),
        Entrance = Vector3.new(61163.852, 11.680, 1819.785),
        SubPoints = {
            Vector3.new(61122, 24, 1569),
            Vector3.new(60878, 24, 1543),
            Vector3.new(61350, 34, 1113),
        },
        NpcNames = {"King Neptune"},
        BossKeywords = {"fishman lord", "underwater", "bubble", "wraith", "dưới biển", "người cá", "thủy cung"},
        Guide = "• [NHÓM 2 - LÀM NGAY 1] Bong bóng bí mật: Đứng trong bong bóng vài giây để dịch chuyển vào phòng ẩn -> mở rương -> dọn sạch bãi quái -> ra trả NV.\n• [NHÓM 2 - LÀM NGAY 2] Xoay gương chiếu sáng: Từ NPC nhiệm vụ nhìn qua góc phải (chỗ Karate Người Cá), tắt vũ khí xoay các tấm gương chiếu thông tia sáng tới tường.\n• [NHÓM 1 - NGHI THỨC BOSS :00] Awakened Fishman Lord: Đi mở nắp các con sò ngọc trai quanh đảo để kích hoạt Boss.",
    },
    {
        Id = "LowerSkylands",
        LocationName = "Skylands",
        Name = "11. Lower Skylands (Đảo Trời Thấp — 3 Sao)",
        Pos = Vector3.new(-4839, 725, -2620),
        SubPoints = {
            Vector3.new(-4839, 725, -2620),
            Vector3.new(-4955, 385, -2908),
            Vector3.new(-5148, 450, -2332),
        },
        NpcNames = {"Mad Scientist", "Sky Adventurer"},
        BossKeywords = {"lower skylands", "lightning bolt", "unexpected guest", "golden cloud", "mây vàng", "lâu đài trên không"},
        Guide = "• [NHÓM 2 - LÀM NGAY] Đám mây tích điện: Tìm mây xám tích điện quanh đảo, dùng chiêu Kiếm chém vỡ lấy Lightning Bolt nộp Mad Scientist.\n• [NHÓM 3 - CHỜ CHỮ ĐỎ 1] Đám mây vàng: Đứng trên đảo đợi thông báo đỏ -> bay dí theo đám mây vàng, dọn quái & mở rương.\n• [NHÓM 3 - CHỜ CHỮ ĐỎ 2] Đột nhập lâu đài: Vào lâu đài dọn sạch bầy quái -> lấy mật khẩu -> qua mở két sắt.",
    },
    {
        Id = "UpperSkylands",
        LocationName = nil,
        Name = "12. Upper Skylands (Đảo Trời Cao — 3 Sao)",
        Pos = Vector3.new(-7894, 5556, -380),
        Entrance = Vector3.new(-7894.618, 5547.142, -380.291),
        SubPoints = {
            Vector3.new(-7859, 5556, -381),
            Vector3.new(-7906, 5640, -1412),
            Vector3.new(-7800, 5635, -1620),
        },
        NpcNames = {"Mole", "Sky Quest Giver 2"},
        BossKeywords = {"sky warlord", "lightning god", "upper skylands", "temple", "beautiful day", "thunder", "thần sấm", "đảo trời cao", "ngôi đền"},
        Guide = "• [NHÓM 2 - LÀM NGAY] Mạch điện Kim Tự Tháp: Nói chuyện NPC trước -> vào Kim Tự Tháp TẮT HẾT VŨ KHÍ TRÊN TAY rồi ấn xoay các vòng tạo thành vòng tròn khép kín -> ra ngoài chạy né sét thần sấm!\n• [NHÓM 1 - BOSS :00 #1] Awakened Sky Warlord (cầm Bazooka): Phá hủy các đám mây đen/tím quanh khu đền.\n• [NHÓM 1 - BOSS :00 #2] Awakened Thunder God ('Beautiful day'): Lên chuông vàng tương tác đúng tổ hợp Melee, Kiếm và Súng.",
    },
    {
        Id = "FountainCity",
        LocationName = "Fountain City",
        Name = "13. Fountain City / Water 7 (3 Sao)",
        Pos = Vector3.new(5259, 42, 4050),
        SubPoints = {
            Vector3.new(5259, 42, 4050),
            Vector3.new(5551, 50, 3930),
            Vector3.new(6041, 75, 3875),
        },
        NpcNames = {"Freezeburg Quest Giver"},
        BossKeywords = {"cyborg", "fountain", "megalo", "sewer", "water 7", "đài phun nước", "thành phố đài phun"},
        Guide = "• [NHÓM 2 - LÀM NGAY 1] Sửa ống nước: Cầm Kiếm tương tác/chém vào các đường ống nước quanh quảng trường.\n• [NHÓM 2 - LÀM NGAY 2] Sửa cống ngầm: Ra góc rìa đảo mở nắp cống (thường mở ban đêm, không mở được thì hop server) -> xuống cống dọn sạch bầy quái (Megalo Brute).\n• [NHÓM 1 - NGHI THỨC BOSS :00] Awakened Cyborg: Lại gần các cọng dây điện dưới đất và dùng Melee đấm sửa điện!",
    },
}

local ISLAND_BY_NAME = {}
local ISLAND_BY_ID = {}
local ISLAND_NAMES = { CURRENT_MAP_LABEL, AUTO_PATROL_LABEL }
for _, isl in ipairs(SECRET_ISLANDS) do
    ISLAND_BY_NAME[isl.Name] = isl
    ISLAND_BY_ID[isl.Id] = isl
    table.insert(ISLAND_NAMES, isl.Name)
end

-- Thứ tự quét 13 đảo cho chế độ "Làm Ngay Không Phải Đợi" (kích hoạt đếm tàu 8h Middle Town 3 giây -> càn quét liền mạch 12 đảo Làm Ngay!)
local DO_NOW_SWEEP_IDS = {
    "MiddleTown",
    "Jungle",
    "PirateVillage",
    "Desert",
    "FrozenVillage",
    "MarineFortress",
    "Prison",
    "Colosseum",
    "MagmaVillage",
    "UnderwaterCity",
    "LowerSkylands",
    "UpperSkylands",
    "FountainCity",
}

-- Dữ liệu định vị TUYỆT ĐỐI CHÍNH XÁC từng Map Update 30.1.7:
-- DÙNG SO KHỚP TÊN CHÍNH XÁC (EXACT MATCH) để "adventurer" của Đảo Khỉ KHÔNG BAO GIỜ bắt nhầm "pirate adventurer" (Làng Hải Tặc) hay "desert adventurer" (Sa Mạc),
-- và "ability teacher" KHÔNG bắt nhầm "dark step teacher", "pirate" KHÔNG bắt nhầm "galley pirate"!
local ISLAND_LIVE_LOOKUP = {
    MiddleTown     = { Locs = {"middle town"}, Npcs = {"secrets master", "secret master", "experienced captain", "blox fruit dealer", "janus"}, Mobs = {}, FolderDeny = {"pirate", "jungle", "desert", "frozen", "marine", "prison", "colosseum", "magma", "fountain", "sky", "underwater"} },
    Jungle         = { Locs = {"jungle"}, Npcs = {"adventurer"}, Mobs = {"monkey", "gorilla", "the gorilla king"}, FolderDeny = {"pirate", "desert", "frozen", "marine", "prison", "colosseum", "magma", "fountain", "sky", "underwater", "town"} },
    PirateVillage  = { Locs = {"pirate village"}, Npcs = {"pirate adventurer", "tavern owner", "dark step teacher"}, Mobs = {"pirate", "brute", "bobby"}, FolderDeny = {"starter", "jungle", "desert", "frozen", "marine", "prison", "colosseum", "magma", "fountain", "sky", "underwater", "town"} },
    Desert         = { Locs = {"desert"}, Npcs = {"desert adventurer", "desert merchant", "hasan"}, Mobs = {"desert bandit", "desert officer"}, FolderDeny = {"pirate", "jungle", "frozen", "marine", "prison", "colosseum", "magma", "fountain", "sky", "underwater", "town"} },
    FrozenVillage  = { Locs = {"frozen village", "ice"}, Npcs = {"ability teacher", "villager"}, Mobs = {"snow bandit", "snowman", "yeti"}, FolderDeny = {"pirate", "jungle", "desert", "marine", "prison", "colosseum", "magma", "fountain", "sky", "underwater", "town"} },
    MarineFortress = { Locs = {"marine fortress", "marineford"}, Npcs = {"parlus", "advanced weapon dealer"}, Mobs = {"chief petty officer", "vice admiral"}, FolderDeny = {"starter", "pirate", "jungle", "desert", "frozen", "prison", "colosseum", "magma", "fountain", "sky", "underwater", "town"} },
    Prison         = { Locs = {"prison"}, Npcs = {"jail keeper"}, Mobs = {"prisoner", "dangerous prisoner", "warden", "chief warden", "swan"}, FolderDeny = {"pirate", "jungle", "desert", "frozen", "marine", "colosseum", "magma", "fountain", "sky", "underwater", "town"} },
    Colosseum      = { Locs = {"colosseum"}, Npcs = {"colosseum emperor", "colosseum quest giver"}, Mobs = {"toga warrior", "gladiator"}, FolderDeny = {"pirate", "jungle", "desert", "frozen", "marine", "prison", "magma", "fountain", "sky", "underwater", "town"} },
    MagmaVillage   = { Locs = {"magma village", "magma"}, Npcs = {"the mayor", "military detective"}, Mobs = {"military soldier", "military spy", "magma admiral"}, FolderDeny = {"pirate", "jungle", "desert", "frozen", "marine", "prison", "colosseum", "fountain", "sky", "underwater", "town"} },
    UnderwaterCity = { Locs = {"underwater city"}, Npcs = {"king neptune", "water kung fu teacher", "water kung-fu teacher"}, Mobs = {"fishman warrior", "fishman commando", "fishman lord"}, MinX = 15000, FolderDeny = {"pirate", "jungle", "desert", "frozen", "marine", "prison", "colosseum", "magma", "fountain", "sky", "town"} },
    LowerSkylands  = { Locs = {"skylands", "lower skylands"}, Npcs = {"mad scientist", "sky adventurer"}, Mobs = {"sky bandit", "dark master"}, MinY = 180, MaxY = 2200, FolderDeny = {"upper", "pirate", "jungle", "desert", "frozen", "marine", "prison", "colosseum", "magma", "fountain", "underwater", "town"} },
    UpperSkylands  = { Locs = {"upper skylands"}, Npcs = {"mole", "sky quest giver 2"}, Mobs = {"shanda", "royal squad", "royal soldier", "wysper", "thunder god"}, MinY = 2500, FolderDeny = {"pirate", "jungle", "desert", "frozen", "marine", "prison", "colosseum", "magma", "fountain", "underwater", "town"} },
    FountainCity   = { Locs = {"fountain city", "fountain"}, Npcs = {"freezeburg quest giver"}, Mobs = {"galley pirate", "galley captain", "cyborg"}, FolderDeny = {"piratev", "pirate_", "piratei", "pirate ", "jungle", "desert", "frozen", "marine", "prison", "colosseum", "magma", "sky", "underwater", "middle"} },
}

-- Lộ trình Nhóm 2 "Có Thể Làm Ngay" chuẩn theo video Noop BloxFruit (từ Đảo Khỉ -> Water 7 + mở màn Middle Town)
local NOOP_DO_NOW_IDS = {
    "Jungle",
    "PirateVillage",
    "Desert",
    "FrozenVillage",
    "MarineFortress",
    "Prison",
    "Colosseum",
    "MagmaVillage",
    "UnderwaterCity",
    "LowerSkylands",
    "UpperSkylands",
    "FountainCity",
}

-- Lộ trình Nhóm 3 "Chờ Thời Tiết / Dòng Chữ Đỏ Trên Đảo" (bắt buộc đứng trực trên đảo mới thấy thông báo!)
local NOOP_EVENT_IDS = {
    "LowerSkylands",
    "FrozenVillage",
    "MarineFortress",
    "Colosseum",
    "PirateVillage",
    "MiddleTown",
    "MagmaVillage",
}

-- Lộ trình tổng hợp tối ưu (Mở màn Middle Town -> Đảo Băng -> Quét hết các đảo Làm Ngay -> Trực đảo Sự Kiện)
local OPTIMAL_PATROL_IDS = {
    "MiddleTown",
    "FrozenVillage",
    "Jungle",
    "PirateVillage",
    "Desert",
    "MarineFortress",
    "Prison",
    "Colosseum",
    "MagmaVillage",
    "UnderwaterCity",
    "LowerSkylands",
    "UpperSkylands",
    "FountainCity",
}

-- Loại trừ quái & Boss thường của Biển 1 để không đánh nhầm quái thường
local STANDARD_SEA1_MOBS = {
    ["bandit"] = true, ["monkey"] = true, ["gorilla"] = true, ["the gorilla king"] = true,
    ["pirate"] = true, ["brute"] = true, ["bobby"] = true,
    ["desert bandit"] = true, ["desert officer"] = true,
    ["snow bandit"] = true, ["snowman"] = true, ["yeti"] = true,
    ["chief petty officer"] = true, ["vice admiral"] = true,
    ["sky bandit"] = true, ["dark master"] = true,
    ["prisoner"] = true, ["dangerous prisoner"] = true, ["warden"] = true, ["chief warden"] = true, ["swan"] = true,
    ["toga warrior"] = true, ["gladiator"] = true,
    ["military soldier"] = true, ["military spy"] = true, ["magma admiral"] = true,
    ["fishman warrior"] = true, ["fishman commando"] = true, ["fishman lord"] = true,
    ["god's guard"] = true, ["shanda"] = true, ["wysper"] = true,
    ["royal squad"] = true, ["royal soldier"] = true, ["thunder god"] = true,
    ["galley pirate"] = true, ["galley captain"] = true, ["cyborg"] = true,
    ["saber expert"] = true, ["greybeard"] = true, ["saw"] = true, ["the saw"] = true,
}

-- KHÔNG chặn Experienced Captain ở đây nữa (để mở bộ đếm 8 tiếng Lookout Duty ở Middle Town!),
-- còn thoại sang Sea 2 đã được chặn tuyệt đối trong DIALOGUE_AVOID_WORDS.
local IGNORED_PROMPT_KEYWORDS = {
    "boat dealer", "luxury boat", "set home", "blox fruit dealer", "fruit gacha",
    "shady zioles", "zioles", "sword dealer", "aura editor", "barista",
    "remove blox fruit", "fruit remover",
    "military detective", "dark step", "water kung", "home point",
}

local SECRET_NPC_KEYWORDS = {
    "secrets master", "secret master", "janus", "experienced captain",
    "desert merchant", "desert adventurer", "hasan",
    "pirate adventurer", "tavern owner", "tavern", "parlus", "colosseum emperor", "colosseum quest",
    "mad scientist", "villager", "ability teacher", "jail keeper", "the mayor", "king neptune",
    "adventurer", "rumor", "chef", "mole", "freezeburg",
}

local SECRET_MOB_KEYWORDS = {
    "evil slime", "slime", "lava elemental", "magma elemental", "mini lava", "elemental",
    "tavern", "brawl", "drunk", "desert skeleton", "skeleton", "ambush",
    "escaped", "inmate", "riot", "megalo guard", "course guardian", "guardian",
    "supreme gladiator", "arena champion", "challenger", "apprentice",
    "wraith", "megalo", "sewer", "thieving", "rogue", "prospector", "miner",
    "sky warlord", "warlord", "lightning god", "storm", "chef",
    "[secret]", "[event]",
}

local BREAKABLE_SECRET_KEYWORDS = {
    "windmill", "rope", "monolith", "rune", "tablet", "obelisk", "cactus",
    "cursed ice", "ice block", "icewall", "ice wall", "blue gem",
    "geyser", "magma ore", "lava rock", "lava nest", "nest", "drill", "crystal",
    "storm cloud", "dark cloud", "purple cloud", "golden cloud", "breakable",
    "statue", "bell", "banana", "footprint", "pipe", "leak", "burst", "wire", "cable", "bullseye", "target",
}

local TOUCH_SECRET_KEYWORDS = {
    "key", "petal", "cactus petal", "cactus flower", "pearl", "clam", "oyster", "shell", "brew", "cauldron", "rope", "hook", "grapple", "zipline", "snowball",
    "wire", "cable", "bubble", "secret", "map", "letter", "intel", "password", "safe", "orb", "coat", "pink", "chair",
    "footprint", "flag", "gem", "crystal", "ore", "pipe", "lever", "mirror", "circuit", "ring", "dial", "cannon",
    "token", "loot", "treasure", "gear", "bolt", "lightning", "crane", "crate", "manhole", "hatch", "sewer", "chest", "computer", "portal", "seat",
}

-- Trạng thái tuần tra 3 nhóm NoopBF + Canh Janus (:00/:30 UTC) + theo dõi tăng cấp (+2 -> +5 bug fix)
local patrolIslandIdx = 1
local patrolSubIdx = 1
local patrolIslandEnteredAt = 0
local lastTravelSea1At = 0
local lastSecretsMasterCheckAt = 0
local lastEntranceCallAt = 0
local priorityIslandId = nil
local priorityReason = nil
local priorityUntil = 0
local lastHopCycleAt = 0
local lastObservedLevel = getPlayerLevel()
local sessionLevelsGained = 0
local islandDoneUntil = {}
local lastTaskSummary = "Chưa chạy nhiệm vụ nào"
local middleCaptainOpened = false
local lastJanusWindowKey = ""
local janusSpottedUntil = 0
local serverBossAskedThisHour = ""

local function matchKeywordList(lowText, kwList)
    for _, kw in ipairs(kwList) do
        if lowText:find(kw, 1, true) then return true end
    end
    return false
end

-- Chuẩn hóa tên NPC / Location / Mob (cắt hậu tố [Lv. ...] và khoảng trắng thừa) rồi so khớp TÊN CHÍNH XÁC 100% (chống "adventurer" dính nhầm "pirate adventurer"!)
local function cleanExactEntityName(raw)
    local s = string.lower(tostring(raw or ""))
    s = s:gsub("%s*%[.-%]%s*", " ")
    s = s:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return s
end

local function matchesExactEntityList(rawName, exactList)
    if type(exactList) ~= "table" then return false end
    local cleaned = cleanExactEntityName(rawName)
    if cleaned == "" then return false end
    for _, target in ipairs(exactList) do
        local tl = cleanExactEntityName(target)
        if cleaned == tl then
            return true
        end
    end
    return false
end

local function isCtxDeniedForIsland(lowCtx, isl)
    if not isl then return false end
    local meta = ISLAND_LIVE_LOOKUP[isl.Id]
    if meta and type(meta.FolderDeny) == "table" then
        for _, bad in ipairs(meta.FolderDeny) do
            if lowCtx == bad or lowCtx:find("bloxfruits_" .. bad, 1, true) or lowCtx:find(bad .. "village", 1, true)
                or lowCtx:find(bad .. " village", 1, true) or lowCtx:find(bad .. "fortress", 1, true)
                or lowCtx:find(bad .. " fortress", 1, true) or lowCtx:find(bad .. "city", 1, true)
                or lowCtx:find(bad .. " city", 1, true) or lowCtx:find(bad .. "starter", 1, true) then
                return true
            end
        end
    end
    return false
end

local function isIgnoredPromptOwner(name)
    return matchKeywordList(string.lower(tostring(name or "")), IGNORED_PROMPT_KEYWORDS)
end

local function isSecretNpcName(name)
    return matchKeywordList(string.lower(tostring(name or "")), SECRET_NPC_KEYWORDS)
end

local function isFirstSeaAwakenedBoss(mob)
    if not mob or not mob.Parent then return false end
    local low = string.lower(tostring(mob.Name or ""))
    if low:find("awakened", 1, true) then
        if WorldSea == 2 and low:find("ice admiral", 1, true) then return false end
        return true
    end
    local okA, val = pcall(function()
        return mob:GetAttribute("Awakened") or mob:GetAttribute("IsAwakened") or mob:GetAttribute("AwakenedBoss")
    end)
    if okA and val == true then return true end
    return false
end

local function isSecretCombatMob(mob)
    if not mob or not mob.Parent then return false, false end
    local hum = mob:FindFirstChildOfClass("Humanoid")
    local root = mob:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root then return false, false end
    local okSt, st = pcall(function() return hum:GetState() end)
    if okSt and st == Enum.HumanoidStateType.Dead then return false, false end

    if isFirstSeaAwakenedBoss(mob) then
        return true, true
    end

    local okAttr, attrs = pcall(function() return mob:GetAttributes() end)
    if okAttr and type(attrs) == "table" then
        if attrs.Secret or attrs.IslandSecret or attrs.SecretQuest or attrs.EventMob then
            return true, false
        end
    end

    local rawLow = string.lower(tostring(mob.Name or ""))
    local cleanLow = string.lower(normalizeMobName(mob.Name))
    if STANDARD_SEA1_MOBS[cleanLow] and not rawLow:find("[secret]", 1, true) and not rawLow:find("[event]", 1, true) then
        return false, false
    end
    if matchKeywordList(rawLow, SECRET_MOB_KEYWORDS) or matchKeywordList(cleanLow, SECRET_MOB_KEYWORDS) then
        return true, false
    end
    return false, false
end

local function getPartForInstance(inst)
    if not inst or not inst.Parent then return nil end
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Attachment") and inst.Parent and inst.Parent:IsA("BasePart") then
        return inst.Parent
    end
    if inst:IsA("Model") then
        return inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
    end
    if inst.Parent then
        if inst.Parent:IsA("BasePart") then return inst.Parent end
        if inst.Parent:IsA("Model") then
            return inst.Parent:FindFirstChild("HumanoidRootPart") or inst.Parent.PrimaryPart or inst.Parent:FindFirstChildWhichIsA("BasePart", true)
        end
    end
    return nil
end

-- ====== SỔ LƯU VĨNH VIỄN 40 NHIỆM VỤ ĐÃ HOÀN THÀNH THEO TÀI KHOẢN (NHIỆM VỤ ĐÃ LÀM THÌ TUYỆT ĐỐI KHÔNG LÀM LẠI!) ======
local maxedSecretIslands = {}
local lastMaxedScanAt = 0
local lastAwakenedBossCtx = nil

local QuestLedger = (function()
    local uid = tostring((Player and Player.UserId) or 0)
    local ledgerFolder = "HaoToolHub"
    local ledgerFile = ledgerFolder .. "/secret3000_done_" .. uid .. ".json"

    RuntimeEnv.HAOTOOL_SECRET3000_LEDGER = RuntimeEnv.HAOTOOL_SECRET3000_LEDGER or {}
    local memStore = RuntimeEnv.HAOTOOL_SECRET3000_LEDGER[uid]
    if type(memStore) ~= "table" then
        memStore = { DoneQuests = {}, MaxedIslands = {} }
        RuntimeEnv.HAOTOOL_SECRET3000_LEDGER[uid] = memStore
    end
    memStore.DoneQuests = type(memStore.DoneQuests) == "table" and memStore.DoneQuests or {}
    memStore.MaxedIslands = type(memStore.MaxedIslands) == "table" and memStore.MaxedIslands or {}

    local sessionSkipped = {}
    local activeKey = nil

    local ISLAND_ALL_KEYS = {
        MiddleTown     = { "MT_Lookout", "MT_Janus", "MT_TreasureMap", "MT_Finale" },
        Jungle         = { "JG_Zipline", "JG_MonkeyGlasses", "JG_Boss" },
        PirateVillage  = { "PV_Windmill", "PV_Tavern", "PV_Boss" },
        Desert         = { "DS_Runes", "DS_Hasan", "DS_Cactus" },
        FrozenVillage  = { "FV_TeacherIce", "FV_Snowman", "FV_Boss" },
        MarineFortress = { "MF_Flag", "MF_Cannon", "MF_Boss" },
        Prison         = { "PR_Escaped3", "PR_WardenChair", "PR_Boss" },
        Colosseum      = { "CL_Emperor3Waves", "CL_Statues4", "CL_PillarMark" },
        MagmaVillage   = { "MG_LavaNest", "MG_NightMine", "MG_Boss" },
        UnderwaterCity = { "UW_BubbleRoom", "UW_Mirrors", "UW_Boss" },
        LowerSkylands  = { "LS_StormBolt", "LS_GoldenCloud", "LS_CastleSafe" },
        UpperSkylands  = { "US_TempleCircuit", "US_BossWarlord", "US_BossThunder" },
        FountainCity   = { "FC_WaterPipes", "FC_SewerMegalo", "FC_BossCyborg" },
    }

    local ISLAND_DONOW_KEYS = {
        MiddleTown     = {},
        Jungle         = { "JG_Zipline", "JG_MonkeyGlasses" },
        PirateVillage  = { "PV_Windmill" },
        Desert         = { "DS_Runes", "DS_Hasan", "DS_Cactus" },
        FrozenVillage  = { "FV_TeacherIce", "FV_Snowman" },
        MarineFortress = { "MF_Flag" },
        Prison         = { "PR_Escaped3", "PR_WardenChair" },
        Colosseum      = { "CL_Emperor3Waves", "CL_Statues4" },
        MagmaVillage   = { "MG_LavaNest" },
        UnderwaterCity = { "UW_BubbleRoom", "UW_Mirrors" },
        LowerSkylands  = { "LS_StormBolt" },
        UpperSkylands  = { "US_TempleCircuit" },
        FountainCity   = { "FC_WaterPipes", "FC_SewerMegalo" },
    }

    local ALREADY_DONE_DIALOGUE_PHRASES = {
        "thế là đủ rồi", "cảm ơn bạn đã giúp", "cảm ơn vì đã giúp",
        "cảm ơn bạn lần nữa", "cảm ơn lần nữa", "cảm ơn bạn một lần nữa",
        "bạn đã giúp tôi", "bạn đã sửa", "bạn đã cứu", "bạn đã hoàn thành",
        "tôi không còn việc", "không còn việc gì", "không còn gì cho bạn",
        "mọi thứ đã ổn", "cối xay gió đã quay",
        "that's enough! thank you", "thank you for your help", "thanks for your help",
        "thanks again", "thank you again", "thanks for fixing", "thank you for fixing",
        "thanks for saving", "thank you for saving", "thanks for helping",
        "you've already helped", "you already helped", "you've already completed",
        "already completed", "already fixed", "nothing else for you", "i have nothing else",
    }

    local function saveToDisk()
        if type(writefile) ~= "function" then return end
        pcall(function()
            if makefolder and (not isfolder or not isfolder(ledgerFolder)) then
                makefolder(ledgerFolder)
            end
            local payload = game:GetService("HttpService"):JSONEncode({
                DoneQuests = memStore.DoneQuests,
                MaxedIslands = memStore.MaxedIslands,
                UpdatedAt = os.time(),
            })
            writefile(ledgerFile, payload)
        end)
    end

    -- Đọc dữ liệu đã lưu từ ổ đĩa ngay khi nạp script (giữ nguyên qua mọi lần đổi server / tắt bật game!)
    pcall(function()
        if type(readfile) == "function" and (type(isfile) ~= "function" or isfile(ledgerFile)) then
            local raw = readfile(ledgerFile)
            if type(raw) == "string" and #raw > 2 then
                local decoded = game:GetService("HttpService"):JSONDecode(raw)
                if type(decoded) == "table" then
                    if type(decoded.DoneQuests) == "table" then
                        for k, v in pairs(decoded.DoneQuests) do
                            if v == true then memStore.DoneQuests[k] = true end
                        end
                    end
                    if type(decoded.MaxedIslands) == "table" then
                        for k, v in pairs(decoded.MaxedIslands) do
                            if v == true then
                                memStore.MaxedIslands[k] = true
                                maxedSecretIslands[k] = true
                            end
                        end
                    end
                end
            end
        end
    end)
    for k, v in pairs(memStore.MaxedIslands) do
        if v == true then maxedSecretIslands[k] = true end
    end

    local L = {}

    function L.SetActive(key)
        activeKey = key
    end

    function L.GetActive()
        return activeKey
    end

    function L.IsDone(key)
        return key ~= nil and memStore.DoneQuests[key] == true
    end

    function L.IsSkippedOrDone(key)
        if not key then return false end
        return memStore.DoneQuests[key] == true or sessionSkipped[key] == true
    end

    function L.MarkSessionSkip(key)
        if key then sessionSkipped[key] = true end
    end

    function L.ClearSessionSkips()
        table.clear(sessionSkipped)
    end

    function L.CheckAndPromoteMaxedIsland(islandId)
        local allKeys = islandId and ISLAND_ALL_KEYS[islandId]
        if not allKeys or #allKeys == 0 then return false end
        for _, qk in ipairs(allKeys) do
            if memStore.DoneQuests[qk] ~= true then
                return false
            end
        end
        maxedSecretIslands[islandId] = true
        if memStore.MaxedIslands[islandId] ~= true then
            memStore.MaxedIslands[islandId] = true
            saveToDisk()
        end
        return true
    end

    function L.MarkDone(key, reason)
        if not key then return end
        sessionSkipped[key] = true
        if memStore.DoneQuests[key] ~= true then
            memStore.DoneQuests[key] = true
            for islId, keys in pairs(ISLAND_ALL_KEYS) do
                if table.find(keys, key) then
                    L.CheckAndPromoteMaxedIsland(islId)
                    break
                end
            end
            saveToDisk()
        end
    end

    function L.MarkIslandMaxed(islandId)
        if not islandId then return end
        maxedSecretIslands[islandId] = true
        local changed = (memStore.MaxedIslands[islandId] ~= true)
        memStore.MaxedIslands[islandId] = true
        local allKeys = ISLAND_ALL_KEYS[islandId]
        if allKeys then
            for _, qk in ipairs(allKeys) do
                if memStore.DoneQuests[qk] ~= true then
                    memStore.DoneQuests[qk] = true
                    changed = true
                end
                sessionSkipped[qk] = true
            end
        end
        if changed then saveToDisk() end
    end

    function L.AreAllDoNowDone(islandId)
        if maxedSecretIslands[islandId] == true then return true end
        if islandId == "MiddleTown" then
            return middleCaptainOpened and L.IsDone("MT_Janus")
        end
        local dnKeys = ISLAND_DONOW_KEYS[islandId]
        if not dnKeys or #dnKeys == 0 then return false end
        for _, qk in ipairs(dnKeys) do
            if not L.IsSkippedOrDone(qk) then
                return false
            end
        end
        return true
    end

    function L.AreAllDoNowPermanentlyDone(islandId)
        if maxedSecretIslands[islandId] == true then return true end
        local dnKeys = ISLAND_DONOW_KEYS[islandId]
        if not dnKeys or #dnKeys == 0 then return false end
        for _, qk in ipairs(dnKeys) do
            if memStore.DoneQuests[qk] ~= true then
                return false
            end
        end
        return true
    end

    function L.CountDone()
        local permCount, skipCount = 0, 0
        for _, v in pairs(memStore.DoneQuests) do
            if v == true then permCount = permCount + 1 end
        end
        for k, v in pairs(sessionSkipped) do
            if v == true and memStore.DoneQuests[k] ~= true then
                skipCount = skipCount + 1
            end
        end
        return permCount, skipCount
    end

    function L.ClassifyNpcReply(replyText)
        local low = string.lower(tostring(replyText or ""))
        if low == "" then return "empty" end
        for _, phrase in ipairs(ALREADY_DONE_DIALOGUE_PHRASES) do
            if low:find(phrase, 1, true) then
                return "done"
            end
        end
        if low:find("[haotool_only_normal_quest]", 1, true) then
            return "no_secret"
        end
        return "active"
    end

    function L.ResolveBossKey(bossName, islandId)
        local bl = string.lower(tostring(bossName or ""))
        if bl:find("gorilla", 1, true) or islandId == "Jungle" then return "JG_Boss" end
        if bl:find("chef", 1, true) or islandId == "PirateVillage" then return "PV_Boss" end
        if bl:find("yeti", 1, true) or islandId == "FrozenVillage" then return "FV_Boss" end
        if bl:find("vice admiral", 1, true) or islandId == "MarineFortress" then return "MF_Boss" end
        if bl:find("warden", 1, true) or islandId == "Prison" then return "PR_Boss" end
        if bl:find("magma", 1, true) or islandId == "MagmaVillage" then return "MG_Boss" end
        if bl:find("fishman", 1, true) or islandId == "UnderwaterCity" then return "UW_Boss" end
        if bl:find("warlord", 1, true) then return "US_BossWarlord" end
        if bl:find("thunder", 1, true) or bl:find("lightning god", 1, true) then return "US_BossThunder" end
        if bl:find("cyborg", 1, true) or islandId == "FountainCity" then return "FC_BossCyborg" end
        return nil
    end

    function L.ResetAll(clearDiskToo)
        table.clear(sessionSkipped)
        if clearDiskToo then
            table.clear(memStore.DoneQuests)
            table.clear(memStore.MaxedIslands)
            table.clear(maxedSecretIslands)
            lastMaxedScanAt = 0
            saveToDisk()
        end
    end

    return L
end)()

local function refreshMaxedSecretIslands()
    local now = os.clock()
    if (now - lastMaxedScanAt) < 12 then return end
    lastMaxedScanAt = now

    local function markIfComplete(keyText, countNum, maxNum)
        local kl = string.lower(tostring(keyText or ""))
        for _, isl in ipairs(SECRET_ISLANDS) do
            local req = (isl.Id == "MiddleTown") and 4 or 3
            local matched = kl:find(string.lower(isl.Id), 1, true)
                or (isl.LocationName and kl:find(string.lower(isl.LocationName), 1, true))
            if not matched and type(isl.BossKeywords) == "table" then
                for _, kw in ipairs(isl.BossKeywords) do
                    if #kw >= 5 and kl:find(kw, 1, true) then
                        matched = true
                        break
                    end
                end
            end
            if matched then
                if (maxNum and countNum >= maxNum and maxNum >= 3) or (not maxNum and countNum >= req) then
                    QuestLedger.MarkIslandMaxed(isl.Id)
                end
            end
        end
    end

    pcall(function()
        local attrs = Player:GetAttributes()
        if type(attrs) == "table" then
            for k, v in pairs(attrs) do
                local kl = string.lower(tostring(k))
                if kl:find("secret", 1, true) or kl:find("star", 1, true) then
                    if type(v) == "number" then
                        markIfComplete(kl, v, nil)
                    elseif v == true and (kl:find("complete", 1, true) or kl:find("max", 1, true)) then
                        markIfComplete(kl, 4, 4)
                    end
                end
            end
        end
    end)

    pcall(function()
        local data = Player:FindFirstChild("Data")
        if data then
            for _, sub in ipairs(data:GetDescendants()) do
                local sl = string.lower(sub.Name)
                local pl = sub.Parent and string.lower(sub.Parent.Name) or ""
                if pl:find("secret", 1, true) or sl:find("secret", 1, true) or pl:find("star", 1, true) then
                    if sub:IsA("IntValue") or sub:IsA("NumberValue") then
                        markIfComplete(pl .. "/" .. sl, sub.Value, nil)
                    elseif sub:IsA("BoolValue") and sub.Value == true and (sl:find("complete", 1, true) or sl:find("max", 1, true)) then
                        markIfComplete(pl .. "/" .. sl, 4, 4)
                    end
                end
            end
        end
    end)

    pcall(function()
        local pg = Player:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        for _, gui in ipairs(pg:GetChildren()) do
            local gl = string.lower(gui.Name)
            if gl:find("map", 1, true) or gl:find("secret", 1, true) or gl == "main" or gl:find("compass", 1, true) then
                for _, lbl in ipairs(gui:GetDescendants()) do
                    if lbl:IsA("TextLabel") and type(lbl.Text) == "string" and #lbl.Text >= 3 and #lbl.Text <= 90 then
                        local curS, maxS = lbl.Text:match("(%d+)%s*/%s*([34])")
                        if curS and maxS then
                            local cNum, mNum = tonumber(curS), tonumber(maxS)
                            if cNum and mNum and cNum >= mNum then
                                local ctx = lbl.Text .. " " .. lbl.Name
                                local p1 = lbl.Parent
                                local p2 = p1 and p1.Parent
                                if p1 then
                                    ctx = ctx .. " " .. p1.Name
                                    for _, sib in ipairs(p1:GetChildren()) do
                                        if sib ~= lbl and sib:IsA("TextLabel") and type(sib.Text) == "string" then
                                            ctx = ctx .. " " .. sib.Text
                                        end
                                    end
                                end
                                if p2 then
                                    ctx = ctx .. " " .. p2.Name
                                    for _, sib in ipairs(p2:GetChildren()) do
                                        if sib:IsA("TextLabel") and type(sib.Text) == "string" then
                                            ctx = ctx .. " " .. sib.Text
                                        end
                                    end
                                end
                                markIfComplete(ctx, cNum, mNum)
                            end
                        end
                    end
                end
            end
        end
    end)
end

local function isIslandMaxStarred(islandId)
    refreshMaxedSecretIslands()
    return maxedSecretIslands[islandId] == true
end

local BILINGUAL_EVENT_ALERT_WORDS = {
    "awakened", "thức tỉnh", "trỗi dậy", "rung chuyển", "xuất hiện",
    "tavern", "quán rượu", "breezing", "stirs", "spawn",
    "snow", "tuyết", "invasion", "xâm lược", "tấn công",
    "beautiful day", "ngày đẹp", "golden", "mây vàng",
    "cloud", "mây", "rumble", "sấm", "lâu đài", "castle",
    "bloom", "nở hoa", "xương rồng", "ngôi đền",
}

local function pinIslandFromText(rawText, sourceTag)
    if WorldSea ~= 1 or type(rawText) ~= "string" or #rawText < 4 then return nil end
    local low = string.lower(rawText)
    if low:find("janus", 1, true) or low:find("jenus", 1, true) or low:find("tester", 1, true) or low:find("early access", 1, true) then
        janusSpottedUntil = os.clock() + 600
        priorityIslandId = "MiddleTown"
        priorityReason = "🚨 JANUS XUẤT HIỆN (:00/:30 UTC)"
        priorityUntil = os.clock() + 600
        notify("🚨 THÔNG BÁO JANUS!", "Phát hiện tín hiệu Janus tại Middle Town — đang lập tức bay về gara kiểm tra!", 9)
        return ISLAND_BY_ID["MiddleTown"]
    end
    local hasAlertWord = (sourceTag == "SecretsMaster") or matchKeywordList(low, BILINGUAL_EVENT_ALERT_WORDS)
    if not hasAlertWord then return nil end
    for _, isl in ipairs(SECRET_ISLANDS) do
        if isl.BossKeywords then
            for _, kw in ipairs(isl.BossKeywords) do
                if low:find(kw, 1, true) then
                    priorityIslandId = isl.Id
                    priorityReason = tostring(sourceTag or "Sự kiện") .. ": " .. isl.Name
                    priorityUntil = os.clock() + 360
                    return isl
                end
            end
        end
    end
    return nil
end

-- Lắng nghe thông báo sự kiện Biển 1 song ngữ Anh-Việt (CHỈ gắn ở Biển 1 để không tốn CPU Main.DescendantAdded ở Biển 2/3!)
task.spawn(function()
    if WorldSea ~= 1 then return end
    task.wait(2.0)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    pcall(function()
        local pg = Player:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        for _, guiName in ipairs({"Notifications", "Main"}) do
            local g = pg:FindFirstChild(guiName)
            if g then
                trackConnection(g.DescendantAdded:Connect(function(desc)
                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or WorldSea ~= 1 then return end
                    if not (_G.AutoSecret3000 or _G.AutoSecret3000DoNow or _G.AutoSecret3000ByMap) then return end
                    if desc:IsA("TextLabel") then
                        task.defer(function()
                            if desc and desc.Parent and type(desc.Text) == "string" and #desc.Text >= 6 and #desc.Text <= 220 then
                                pinIslandFromText(desc.Text, guiName == "Main" and "Chữ Đỏ" or "Thông báo")
                            end
                        end)
                    end
                end))
            end
        end
    end)
    pcall(function()
        local tcs = game:GetService("TextChatService")
        if tcs and tcs.MessageReceived then
            trackConnection(tcs.MessageReceived:Connect(function(msg)
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or WorldSea ~= 1 then return end
                if not (_G.AutoSecret3000 or _G.AutoSecret3000DoNow or _G.AutoSecret3000ByMap) then return end
                if msg and msg.Text then
                    pinIslandFromText(msg.Text, "Chat")
                end
            end))
        end
    end)
end)

local function findGlobalAwakenedBossSea1()
    if WorldSea ~= 1 then return nil end
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, mob in ipairs(enemies:GetChildren()) do
            local okC, isAwk = isSecretCombatMob(mob)
            if okC and isAwk then return mob end
        end
    end
    for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
        if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") and isFirstSeaAwakenedBoss(obj) then
            return obj
        end
    end
    return nil
end

local EXPLICIT_PUZZLE_PROP_WORDS = {
    "rope", "windmill", "monolith", "rune", "tablet", "obelisk", "cursed ice", "iceblock",
    "ice block", "blue gem", "statue", "bell", "magma ore", "geyser", "crystal", "drill",
    "lava rock", "lava nest", "nest", "storm cloud", "dark cloud", "purple cloud", "golden cloud",
    "cactus", "banana", "footprint", "pipe", "leak", "burst", "wire", "cable", "bullseye", "target",
}

local NON_PUZZLE_ENV_WORDS = {
    "floor", "ground", "terrain", "baseplate", "ocean", "sea", "road", "sidewalk", "mountain", "cliff", "ceiling",
    "wall", "roof", "window", "stairs", "stair", "bridge", "fence", "lamp", "lantern", "banner",
}

-- Bộ nhớ loại trừ vĩnh viễn các cây xương rồng tĩnh & các Mesh nhà cửa/trang trí cố định của map (VD: Meshes/Bloxfruits_PirateI_Cylinder.105)!
local staticCactusBlacklist = setmetatable({}, { __mode = "k" })
local staticPropBlacklist = setmetatable({}, { __mode = "k" })

-- Chỉ lấy đúng Model riêng lẻ của từng vật thể giải đố (<= 120 studs), TUYỆT ĐỐI KHÔNG leo lên tới Model gốc của cả hòn đảo (workspace.Map.Desert)!
local function getPropUnitModel(inst)
    if not inst then return nil end
    local map = workspace:FindFirstChild("Map")
    local cur = inst:IsA("Model") and inst or inst.Parent
    local bestModel = nil
    while cur and cur ~= workspace and cur ~= map do
        if map and cur.Parent == map then
            break
        end
        if cur:IsA("Model") then
            local okS, ext = pcall(function() return cur:GetExtentsSize() end)
            if okS and ext and ext.Magnitude <= 120 then
                bestModel = cur
            else
                break
            end
        end
        cur = cur.Parent
    end
    return bestModel
end

local function getObjectContextLow(obj)
    if not obj then return "" end
    local map = workspace:FindFirstChild("Map")
    local p1 = obj.Parent
    local p2 = p1 and p1.Parent
    local p3 = p2 and p2.Parent
    local s = string.lower(tostring(obj.Name))
    if p1 and p1 ~= workspace and p1 ~= map then
        s = string.lower(tostring(p1.Name)) .. "/" .. s
    end
    if p2 and p2 ~= workspace and p2 ~= map then
        s = string.lower(tostring(p2.Name)) .. "/" .. s
    end
    if p3 and p3 ~= workspace and p3 ~= map then
        s = string.lower(tostring(p3.Name)) .. "/" .. s
    end
    pcall(function()
        for _, tag in ipairs(obj:GetTags()) do
            s = s .. " " .. string.lower(tostring(tag))
        end
    end)
    return s
end

-- Nhận diện CHỈ CÂY XƯƠNG RỒNG CÓ GAI ĐEN + Ụ ĐẤT NÂU NHIỆM VỤ, loại bỏ 100% cây xương rồng nhỏ trơn có sẵn của map!
local function isRealQuestCactus(obj, ctxLow)
    if not obj or not obj.Parent then return false end
    if staticCactusBlacklist[obj] then return false end
    local part = obj:IsA("BasePart") and obj or getPartForInstance(obj)
    if not part or part.Transparency >= 0.92 or part.Size.Magnitude < 0.35 or part.Size.Magnitude > 42 then
        return false
    end
    if staticCactusBlacklist[part] then return false end

    local unitMdl = getPropUnitModel(part)
    if unitMdl then
        if staticCactusBlacklist[unitMdl] then return false end
        local okE, ext = pcall(function() return unitMdl:GetExtentsSize() end)
        -- Nếu Model gom chung nhiều cây cạnh nhau (> 8.0 studs ngang) thì KHÔNG dùng Model chung để tránh gộp nhầm cây nhỏ bên cạnh!
        if okE and ext and math.max(ext.X, ext.Z) > 8.0 then
            unitMdl = nil
        end
    end
    local target = unitMdl or part

    local map = workspace:FindFirstChild("Map")
    local anc = part.Parent
    while anc and anc ~= workspace and anc ~= map do
        if not (map and anc.Parent == map) then
            local al = string.lower(anc.Name)
            if al == "trees" or al == "foliage" or al == "vegetation" or al == "decor"
                or al == "decoration" or al == "scenery" or al == "terrain" or al == "details" or al == "background" then
                return false
            end
        end
        anc = anc.Parent
    end

    local function checkMetaState(inst)
        if not inst then return nil end
        local h = inst:FindFirstChildOfClass("Humanoid")
        if h then return h.Health > 0 end
        for _, ch in ipairs(inst:GetChildren()) do
            if ch:IsA("NumberValue") or ch:IsA("IntValue") then
                local cn = string.lower(ch.Name)
                if cn == "health" or cn == "hp" or cn == "maxhealth" or cn == "hits" or cn == "durability" then
                    return ch.Value > 0
                end
            elseif ch:IsA("BoolValue") then
                local cn = string.lower(ch.Name)
                if cn == "broken" or cn == "harvested" or cn == "cut" or cn == "completed" or cn == "dead" then
                    if ch.Value == true then return false end
                    return true
                elseif cn == "blooming" or cn == "active" or cn == "harvestable" or cn == "spiky" then
                    if ch.Value == true then return true end
                end
            end
        end
        local okA, attrs = pcall(function() return inst:GetAttributes() end)
        if okA and type(attrs) == "table" then
            if attrs.Broken == true or attrs.Harvested == true or attrs.Cut == true or attrs.Completed == true or attrs.Dead == true then
                return false
            end
            if (type(attrs.Health) == "number" and attrs.Health <= 0)
                or (type(attrs.HP) == "number" and attrs.HP <= 0)
                or (type(attrs.Hits) == "number" and attrs.Hits <= 0) then
                return false
            end
            if (type(attrs.Health) == "number" and attrs.Health > 0)
                or (type(attrs.HP) == "number" and attrs.HP > 0)
                or (type(attrs.MaxHealth) == "number" and attrs.MaxHealth > 0)
                or (type(attrs.Hits) == "number" and attrs.Hits > 0)
                or attrs.Breakable == true or attrs.Destructible == true
                or attrs.Secret == true or attrs.IslandSecret == true or attrs.Quest == true
                or attrs.Blooming == true or attrs.Harvestable == true then
                return true
            end
        end
        return nil
    end

    local stTarget = checkMetaState(target)
    if stTarget == false then return false end
    local stPart = (part ~= target) and checkMetaState(part) or nil
    if stPart == false then return false end
    if stTarget == true or stPart == true then
        return true
    end

    local low = ctxLow or getObjectContextLow(part)
    if low:find("spik", 1, true) or low:find("thorn", 1, true) or low:find("needle", 1, true)
        or low:find("prickly", 1, true) or low:find("harvest", 1, true) or low:find("mound", 1, true) then
        return true
    end

    local pr = target:FindFirstChildWhichIsA("ProximityPrompt", true)
    if pr and pr.Enabled then return true end
    if target:FindFirstChildWhichIsA("ClickDetector", true)
        or target:FindFirstChildWhichIsA("ParticleEmitter", true)
        or target:FindFirstChildWhichIsA("Highlight", true) then
        return true
    end

    -- Kiểm tra đặc trưng GAI ĐEN (RGB <= 0.26) hoặc Ụ ĐẤT NÂU DƯỚI GỐC (R > G > B) trên riêng cây xương rồng này!
    if unitMdl then
        local spikeCount = 0
        local hasDirtMound = false
        for _, desc in ipairs(unitMdl:GetDescendants()) do
            local dl = string.lower(desc.Name)
            if dl:find("spik", 1, true) or dl:find("thorn", 1, true) or dl:find("needle", 1, true)
                or dl:find("spine", 1, true) or dl:find("mound", 1, true) or dl:find("dirt", 1, true)
                or dl:find("flower", 1, true) or dl:find("petal", 1, true) then
                return true
            end
            if desc:IsA("BasePart") and desc.Transparency < 0.88 then
                local c = desc.Color
                if c.R <= 0.26 and c.G <= 0.26 and c.B <= 0.26 and desc.Size.Magnitude <= 4.5 then
                    spikeCount = spikeCount + 1
                elseif c.R >= 0.18 and c.R <= 0.68 and c.G >= 0.11 and c.G <= 0.48 and c.B <= 0.36
                    and c.R > c.G + 0.03 and c.G >= c.B - 0.02 and desc.Size.Magnitude >= 1.5 and desc.Size.Magnitude <= 15 then
                    hasDirtMound = true
                end
            end
        end
        if spikeCount >= 1 or hasDirtMound then
            return true
        end
    end

    return false
end

local STATIC_ARCHITECTURE_FOLDERS = {
    buildings = true, building = true, houses = true, house = true,
    structures = true, structure = true, architecture = true, walls = true,
    roofs = true, decor = true, decoration = true, decorations = true,
    scenery = true, furniture = true, lamps = true, lanterns = true,
    banners = true, flags = true, shops = true, stalls = true,
    docks = true, bridges = true, fences = true, foliage = true,
    vegetation = true, terrain = true, background = true, details = true,
}

local function hasLiveBreakableMarker(obj, ctxLow)
    if not obj or not obj.Parent then return false end
    if staticPropBlacklist[obj] then return false end
    local rawLow = string.lower(tostring(obj.Name))
    if matchKeywordList(rawLow, NON_PUZZLE_ENV_WORDS) then return false end

    local p = getPartForInstance(obj)
    if p and staticPropBlacklist[p] then return false end
    local unitMdl = p and getPropUnitModel(p) or nil
    if unitMdl and staticPropBlacklist[unitMdl] then return false end

    local low = ctxLow or getObjectContextLow(obj)
    if low:find("cactus", 1, true) then
        return isRealQuestCactus(obj, low)
    end

    -- Kiểm tra xem vật thể có nằm trong thư mục nhiệm vụ/giải đố thật hay nằm trong thư mục nhà cửa/trang trí tĩnh của map
    local map = workspace:FindFirstChild("Map")
    local inQuestFolder = (p ~= nil and map ~= nil and not p:IsDescendantOf(map))
    local inStaticDecorFolder = false
    local anc = (p and p.Parent) or obj.Parent
    while anc and anc ~= workspace and anc ~= map do
        if not (map and anc.Parent == map) then
            local al = string.lower(anc.Name)
            if al:find("secret", 1, true) or al:find("quest", 1, true) or al:find("event", 1, true)
                or al:find("puzzle", 1, true) or al:find("windmill", 1, true) or al:find("ropes", 1, true)
                or al:find("runes", 1, true) or al:find("monolith", 1, true) or al:find("statue", 1, true)
                or al:find("pipes", 1, true) or al:find("wires", 1, true) or al:find("cursed", 1, true)
                or al:find("storm", 1, true) or al:find("iceblock", 1, true) or al:find("nest", 1, true) then
                inQuestFolder = true
            elseif STATIC_ARCHITECTURE_FOLDERS[al] then
                inStaticDecorFolder = true
            end
        end
        anc = anc.Parent
    end

    local function checkExplicitLiveMeta(inst)
        if not inst or not inst.Parent then return nil end
        local hum = inst:FindFirstChildOfClass("Humanoid")
        if hum then return hum.Health > 0 end
        for _, child in ipairs(inst:GetChildren()) do
            if child:IsA("NumberValue") or child:IsA("IntValue") then
                local cn = string.lower(child.Name)
                if (cn == "health" or cn == "hp" or cn == "hits" or cn == "dust" or cn == "durability") then
                    return child.Value > 0
                end
            elseif child:IsA("BoolValue") then
                local cn = string.lower(child.Name)
                if (cn == "broken" or cn == "cleaned" or cn == "cut" or cn == "completed" or cn == "repaired" or cn == "fixed") then
                    return child.Value == false
                end
            end
        end
        local okAttr, attrs = pcall(function() return inst:GetAttributes() end)
        if okAttr and type(attrs) == "table" then
            if attrs.Broken == true or attrs.Cleaned == true or attrs.Cut == true
                or attrs.Completed == true or attrs.Repaired == true or attrs.Fixed == true then
                return false
            end
            if (type(attrs.Health) == "number" and attrs.Health > 0)
                or (type(attrs.HP) == "number" and attrs.HP > 0)
                or (type(attrs.Hits) == "number" and attrs.Hits > 0)
                or attrs.Breakable == true or attrs.Destructible == true
                or attrs.Secret == true or attrs.IslandSecret == true then
                return true
            end
        end
        return nil
    end

    local metaObj = checkExplicitLiveMeta(obj)
    if metaObj == false then return false end
    local metaMdl = (unitMdl and unitMdl ~= obj) and checkExplicitLiveMeta(unitMdl) or nil
    if metaMdl == false then return false end
    if metaObj == true or metaMdl == true then return true end

    if inStaticDecorFolder and not inQuestFolder then
        return false
    end

    -- CHẶN TRIỆT ĐỂ các Mesh kiến trúc/trang trí Blender tĩnh của map (VD: "Meshes/Bloxfruits_PirateI_Cylinder.105 (1)", "Cube.002", "Plane.014") khi không có Attribute/Prompt/Thư mục Quest!
    local isRawBlenderDecorMesh = rawLow:find("meshes/bloxfruits_", 1, true) ~= nil
        or rawLow:find("meshes/", 1, true) ~= nil
        or rawLow:find("cylinder.", 1, true) ~= nil
        or rawLow:find("cube.", 1, true) ~= nil
        or rawLow:find("plane.", 1, true) ~= nil
        or rawLow:find("icosphere.", 1, true) ~= nil
        or rawLow:find("bezier", 1, true) ~= nil
    if isRawBlenderDecorMesh and not inQuestFolder then
        local checkInst = unitMdl or obj
        if not (checkInst:FindFirstChildWhichIsA("ProximityPrompt", true) or checkInst:FindFirstChildWhichIsA("ClickDetector", true)) then
            return false
        end
    end

    if matchKeywordList(low, EXPLICIT_PUZZLE_PROP_WORDS) then
        if p and p.Transparency < 0.92 and p.Size.Magnitude >= 0.6 and p.Size.Magnitude <= 220 then
            return true
        end
    end
    return false
end

-- Trình giải tọa độ đảo TRỰC TIẾP bản Update 30.1.7 (lấy từ workspace.NPCs + ReplicatedStorage.NPCs + _WorldOrigin.Locations + EnemySpawns, KHÔNG giới hạn 2500m!)
local liveIslandPointsCache = {}
local liveIslandCacheAt = 0

local function posPassesIslandFilter(pos, meta)
    if not pos then return false end
    if meta then
        if meta.MaxY and pos.Y > meta.MaxY then return false end
        if meta.MinY and pos.Y < meta.MinY then return false end
        if meta.MinX and pos.X < meta.MinX then return false end
    end
    return true
end

local function resolveLiveIslandPoints(isl)
    if not isl then return {} end
    local now = os.clock()
    if (now - liveIslandCacheAt) > 20 then
        table.clear(liveIslandPointsCache)
        liveIslandCacheAt = now
    end
    local cached = liveIslandPointsCache[isl.Id]
    if cached and #cached > 0 then return cached end

    local meta = ISLAND_LIVE_LOOKUP[isl.Id]
    local pts = {}
    local locAnchor = nil

    -- 1. TÌM TÂM ĐẢO CHUẨN XÁC NHẤT TỪ workspace._WorldOrigin.Locations TRƯỚC TIÊN (So khớp TÊN CHÍNH XÁC để "Pirate" không dính "Pirate Starter", "Town" không dính "Port Town"!)
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local locations = origin and origin:FindFirstChild("Locations")
    if locations and meta and type(meta.Locs) == "table" then
        for _, loc in ipairs(locations:GetChildren()) do
            if loc:IsA("BasePart") and posPassesIslandFilter(loc.Position, meta) and matchesExactEntityList(loc.Name, meta.Locs) then
                locAnchor = Vector3.new(loc.Position.X, math.max(loc.Position.Y + 12, 24), loc.Position.Z)
                break
            end
        end
    end

    local function pushUniquePt(v)
        if not posPassesIslandFilter(v, meta) then return end
        if locAnchor and (v - locAnchor).Magnitude > 1580 then return end
        local safeV = Vector3.new(v.X, math.max(v.Y, 18), v.Z)
        for _, existing in ipairs(pts) do
            if (existing - safeV).Magnitude < 45 then return end
        end
        table.insert(pts, safeV)
    end

    -- 2. Tọa độ thật của các NPC nhiệm vụ ĐÚNG TÊN CHÍNH XÁC trên đảo đó (KHÔNG BAO GIỜ để "adventurer" bắt nhầm "pirate adventurer" / "desert adventurer"!)
    if meta and type(meta.Npcs) == "table" and #meta.Npcs > 0 then
        local repNpcs = ReplicatedStorage:FindFirstChild("NPCs")
        for _, cont in ipairs({workspace:FindFirstChild("NPCs"), repNpcs, ReplicatedStorage}) do
            if cont then
                for _, child in ipairs(cont:GetChildren()) do
                    if child:IsA("Model") and matchesExactEntityList(child.Name, meta.Npcs) then
                        local p = getPartForInstance(child)
                        if p then pushUniquePt(p.Position) end
                    end
                end
            end
        end
    end

    if locAnchor then
        pushUniquePt(locAnchor)
    end

    -- 3. Các bãi quái ĐÚNG TÊN CHÍNH XÁC của đảo từ workspace._WorldOrigin.EnemySpawns (chống "pirate" bắt nhầm "galley pirate" của Water 7!)
    local enemySpawns = origin and origin:FindFirstChild("EnemySpawns")
    local anchorCheck = locAnchor or pts[1]
    if enemySpawns and meta and type(meta.Mobs) == "table" and #meta.Mobs > 0 then
        for _, sp in ipairs(enemySpawns:GetChildren()) do
            local p = sp:IsA("BasePart") and sp or sp:FindFirstChildWhichIsA("BasePart")
            if p and posPassesIslandFilter(p.Position, meta) then
                if (not anchorCheck) or (p.Position - anchorCheck).Magnitude <= 1580 then
                    local spNorm = normalizeMobName(sp.Name)
                    if matchesExactEntityList(spNorm, meta.Mobs) then
                        pushUniquePt(Vector3.new(p.Position.X, math.max(p.Position.Y + 8, 22), p.Position.Z))
                        if #pts >= 5 then break end
                    end
                end
            end
        end
    end

    -- 4. Nếu đã có tâm thực tế của Update 30 (pts[1]), dịch chuyển tương đối các SubPoints gốc theo tâm mới; chỉ dùng tọa độ cũ khi server chưa tải _WorldOrigin
    if #pts > 0 then
        local baseLive = pts[1]
        local shift = Vector3.new(baseLive.X - isl.Pos.X, 0, baseLive.Z - isl.Pos.Z)
        if shift.Magnitude <= 600 and type(isl.SubPoints) == "table" then
            for _, sp in ipairs(isl.SubPoints) do
                pushUniquePt(Vector3.new(sp.X + shift.X, math.max(sp.Y, 18), sp.Z + shift.Z))
            end
        elseif #pts == 1 then
            pushUniquePt(baseLive + Vector3.new(110, 12, 0))
            pushUniquePt(baseLive + Vector3.new(-110, 12, 95))
        end
    else
        local rawList = (type(isl.SubPoints) == "table" and #isl.SubPoints > 0) and isl.SubPoints or { isl.Pos }
        for _, sp in ipairs(rawList) do
            pushUniquePt(sp)
        end
    end

    liveIslandPointsCache[isl.Id] = pts
    return pts
end

local function getLiveSecretPoint(isl, subIdx)
    if not isl then return nil end
    local pts = resolveLiveIslandPoints(isl)
    if #pts == 0 then return isl.Pos end
    return pts[math.clamp(subIdx or 1, 1, #pts)] or pts[1]
end

-- Quét chính xác 5 nhóm mục tiêu Bí mật quanh nhân vật (hỗ trợ cả thư mục cha Ropes/Runes/Pipes/Statues & Tags Update 30 + Khóa ranh giới Map 3D!)
local function scanNearbySecretObjects(maxRadius, filterIsl)
    local results = {}
    if WorldSea ~= 1 then return results end
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return results end
    local myPos = hrp.Position
    local rad = maxRadius or 950
    local seen = {}
    local breakablePositions = {}
    local filterMeta = filterIsl and ISLAND_LIVE_LOOKUP[filterIsl.Id] or nil
    local filterAnchor = filterIsl and (getLiveSecretPoint(filterIsl, 1) or filterIsl.Pos) or nil

    local function isPosInsideTargetMap(pos)
        if not filterIsl then return true end
        if filterMeta and not posPassesIslandFilter(pos, filterMeta) then return false end
        if filterAnchor and (pos - filterAnchor).Magnitude > 1580 then return false end
        return true
    end

    local function isMapFolderDenied(fl)
        if not filterMeta or type(filterMeta.FolderDeny) ~= "table" then return false end
        if fl:find("secret", 1, true) or fl:find("event", 1, true) or fl:find("puzzle", 1, true) or fl:find("quest", 1, true) then
            return false
        end
        for _, bad in ipairs(filterMeta.FolderDeny) do
            if fl:find(bad, 1, true) then
                return true
            end
        end
        return false
    end

    local function isDistinctBreakablePos(pos)
        for _, prev in ipairs(breakablePositions) do
            if (prev - pos).Magnitude < 3.2 then
                return false
            end
        end
        table.insert(breakablePositions, pos)
        return true
    end

    local function considerPromptOrClick(inst, kind)
        local owner = inst.Parent
        if owner and owner:IsA("Attachment") then owner = owner.Parent end
        local model = owner and getPropUnitModel(owner) or nil
        local labelObj = model or owner
        if not labelObj or seen[inst] then return end
        if isIgnoredPromptOwner(labelObj.Name) then return end
        if inst:IsA("ProximityPrompt") and not inst.Enabled then return end
        local part = getPartForInstance(owner) or getPartForInstance(labelObj)
        if not part or not isPosInsideTargetMap(part.Position) then return end
        if isCtxDeniedForIsland(getObjectContextLow(part), filterIsl) then return end
        local d = (part.Position - myPos).Magnitude
        if d <= rad then
            seen[inst] = true
            local actionTxt = inst:IsA("ProximityPrompt") and tostring(inst.ActionText or inst.ObjectText or "") or ""
            local title = labelObj.Name .. (owner and owner ~= labelObj and ("/" .. owner.Name) or "") .. (actionTxt ~= "" and (" (" .. actionTxt .. ")") or "")
            table.insert(results, {
                Obj = inst,
                Owner = owner or labelObj,
                Part = part,
                Kind = kind,
                Title = title,
                Dist = d,
            })
        end
    end

    -- 1. Quái / Boss Bí mật & Boss Thức Tỉnh trong Enemies
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, mob in ipairs(enemies:GetChildren()) do
            local isSec, isAwk = isSecretCombatMob(mob)
            if isSec and not seen[mob] then
                local part = mob:FindFirstChild("HumanoidRootPart")
                local d = part and (part.Position - myPos).Magnitude or math.huge
                if d <= rad or isAwk then
                    seen[mob] = true
                    table.insert(results, {
                        Obj = mob, Owner = mob, Part = part,
                        Kind = isAwk and "awakened" or "combat",
                        Title = mob.Name, Dist = d,
                    })
                end
            end
        end
    end

    -- 2. NPCs Bí mật
    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, npc in ipairs(npcs:GetChildren()) do
            local part = getPartForInstance(npc)
            if part then
                local d = (part.Position - myPos).Magnitude
                if d <= rad and isSecretNpcName(npc.Name) and not seen[npc] then
                    seen[npc] = true
                    table.insert(results, {
                        Obj = npc:FindFirstChildWhichIsA("ProximityPrompt", true) or npc:FindFirstChildWhichIsA("ClickDetector", true) or npc,
                        Owner = npc, Part = part, Kind = "npc",
                        Title = npc.Name, Dist = d,
                    })
                end
            end
        end
    end

    -- 3. Quét vật thể tương tác / chạm nhặt / đập phá (KHÔNG bỏ sót thư mục chung Secrets/Props hoặc các con Part trong Ropes/Runes/Pipes!)
    local function scanContainer(container)
        if not container then return end
        for _, desc in ipairs(container:GetDescendants()) do
            if desc:IsA("ProximityPrompt") then
                considerPromptOrClick(desc, "prompt")
            elseif desc:IsA("ClickDetector") then
                considerPromptOrClick(desc, "click")
            elseif desc:IsA("TouchTransmitter") then
                local part = desc.Parent
                if part and part:IsA("BasePart") and part.Transparency < 0.98 and not seen[part] and isPosInsideTargetMap(part.Position) then
                    local d = (part.Position - myPos).Magnitude
                    if d <= rad then
                        local ctxLow = getObjectContextLow(part)
                        if (not isCtxDeniedForIsland(ctxLow, filterIsl)) and (not isIgnoredPromptOwner(ctxLow)) and matchKeywordList(ctxLow, TOUCH_SECRET_KEYWORDS) then
                            seen[part] = true
                            table.insert(results, {
                                Obj = part, Owner = part, Part = part,
                                Kind = "touch", Title = ctxLow, Dist = d,
                            })
                        end
                    end
                end
            elseif desc:IsA("BasePart") then
                local d = (desc.Position - myPos).Magnitude
                if d <= rad and desc.Transparency < 0.94 and not seen[desc] and isPosInsideTargetMap(desc.Position) then
                    local ctxLow = getObjectContextLow(desc)
                    if (not isCtxDeniedForIsland(ctxLow, filterIsl)) and matchKeywordList(ctxLow, BREAKABLE_SECRET_KEYWORDS) and hasLiveBreakableMarker(desc, ctxLow) then
                        if isDistinctBreakablePos(desc.Position) then
                            seen[desc] = true
                            local pName = (desc.Parent and desc.Parent ~= workspace and desc.Parent.Name ~= "Map") and (desc.Parent.Name .. "/") or ""
                            table.insert(results, {
                                Obj = desc, Owner = getPropUnitModel(desc) or desc,
                                Part = desc, Kind = "breakable",
                                Title = pName .. desc.Name, Dist = d,
                            })
                        end
                    end
                end
            end
        end
    end

    local map = workspace:FindFirstChild("Map")
    if map then
        for _, islandFolder in ipairs(map:GetChildren()) do
            local fl = string.lower(islandFolder.Name)
            if not isMapFolderDenied(fl) then
                local isSharedSecretFolder = fl:find("secret", 1, true) or fl:find("event", 1, true)
                    or fl:find("puzzle", 1, true) or fl:find("quest", 1, true)
                local nearEnough = isSharedSecretFolder
                if not nearEnough then
                    local okPiv, piv = pcall(function()
                        if islandFolder:IsA("PVInstance") then return islandFolder:GetPivot().Position end
                        return nil
                    end)
                    if okPiv and piv then
                        nearEnough = (piv - myPos).Magnitude <= 1450
                    else
                        local refPart = islandFolder:FindFirstChildWhichIsA("BasePart", true)
                        nearEnough = (not refPart) or (refPart.Position - myPos).Magnitude <= 1450
                    end
                end
                if nearEnough then
                    scanContainer(islandFolder)
                end
            end
        end
    end

    -- Quét thêm các thư mục/vật thể sự kiện đặt trực tiếp dưới workspace (VD: Secrets, IslandSecrets, StormCloud, Snowball, DroppedKey)
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj ~= map and obj ~= enemies and obj ~= npcs and obj ~= Player.Character
            and obj ~= workspace:FindFirstChild("Effects") and obj ~= workspace:FindFirstChild("_WorldOrigin") then
            local low = string.lower(obj.Name)
            if obj:IsA("Folder") and (low:find("secret", 1, true) or low:find("event", 1, true) or low:find("puzzle", 1, true)) then
                scanContainer(obj)
            elseif (obj:IsA("Model") or obj:IsA("BasePart")) and not seen[obj] and not low:find("fruit", 1, true) then
                local part = getPartForInstance(obj)
                if part and (part.Position - myPos).Magnitude <= rad then
                    local ctxLow = getObjectContextLow(obj)
                    if matchKeywordList(ctxLow, BREAKABLE_SECRET_KEYWORDS) and hasLiveBreakableMarker(obj, ctxLow) then
                        if isDistinctBreakablePos(part.Position) then
                            seen[obj] = true
                            table.insert(results, {
                                Obj = obj, Owner = obj, Part = part, Kind = "breakable",
                                Title = obj.Name, Dist = (part.Position - myPos).Magnitude,
                            })
                        end
                    elseif matchKeywordList(ctxLow, TOUCH_SECRET_KEYWORDS) and obj:FindFirstChildWhichIsA("TouchTransmitter", true) then
                        seen[obj] = true
                        table.insert(results, {
                            Obj = part, Owner = obj, Part = part, Kind = "touch",
                            Title = obj.Name, Dist = (part.Position - myPos).Magnitude,
                        })
                    end
                end
            end
        end
    end

    table.sort(results, function(a, b) return a.Dist < b.Dist end)
    return results
end

-- Quản lý Secret Radar ESP (5 màu phân loại rõ ràng)
local secretEspFolder = nil
local secretEspEntries = {}

local function clearSecretESP()
    for part, gui in pairs(secretEspEntries) do
        if gui and gui.Parent then pcall(function() gui:Destroy() end) end
        secretEspEntries[part] = nil
    end
    if secretEspFolder and secretEspFolder.Parent then
        pcall(function() secretEspFolder:Destroy() end)
    end
    secretEspFolder = nil
end

local function ensureSecretEspFolder()
    if secretEspFolder and secretEspFolder.Parent then return secretEspFolder end
    local ok, parent = pcall(function() return game:GetService("CoreGui") end)
    if not ok or not parent then
        parent = Player:FindFirstChildOfClass("PlayerGui")
    end
    if not parent then return nil end
    local old = parent:FindFirstChild("HAOTOOL_Secret3000_ESP")
    if old then pcall(function() old:Destroy() end) end
    local f = Instance.new("Folder")
    f.Name = "HAOTOOL_Secret3000_ESP"
    f.Parent = parent
    secretEspFolder = f
    return f
end

local function updateSecretESP()
    if not _G.Secret3000ESP or WorldSea ~= 1 then
        if next(secretEspEntries) ~= nil or secretEspFolder then
            clearSecretESP()
        end
        return
    end
    local folder = ensureSecretEspFolder()
    if not folder then return end

    local items = scanNearbySecretObjects(950)
    local activeParts = {}
    local cap = math.min(#items, 26)
    for i = 1, cap do
        local item = items[i]
        local part = item.Part
        if part and part.Parent then
            activeParts[part] = true
            local prefix = item.Kind == "awakened" and "👑 "
                or (item.Kind == "combat" and "⚔️ "
                or (item.Kind == "breakable" and "💥 "
                or (item.Kind == "touch" and "✨ "
                or (item.Kind == "npc" and "⭐ " or "🔑 "))))
            local color = item.Kind == "awakened" and Color3.fromRGB(255, 70, 210)
                or (item.Kind == "combat" and Color3.fromRGB(255, 95, 95)
                or (item.Kind == "breakable" and Color3.fromRGB(255, 165, 65)
                or (item.Kind == "touch" and Color3.fromRGB(90, 235, 255)
                or (item.Kind == "npc" and Color3.fromRGB(80, 255, 160) or Color3.fromRGB(255, 225, 90)))))
            local labelText = string.format("%s%s [%dm]", prefix, item.Title, math.floor(item.Dist))

            local bb = secretEspEntries[part]
            if not bb or not bb.Parent then
                bb = Instance.new("BillboardGui")
                bb.Name = "SecretTag"
                bb.Adornee = part
                bb.Size = UDim2.fromOffset(230, 26)
                bb.StudsOffset = Vector3.new(0, 3.5, 0)
                bb.AlwaysOnTop = true
                bb.MaxDistance = 1000
                bb.Parent = folder

                local lbl = Instance.new("TextLabel")
                lbl.Name = "Txt"
                lbl.Size = UDim2.fromScale(1, 1)
                lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.Code
                lbl.TextSize = 13
                lbl.TextStrokeTransparency = 0.25
                lbl.TextColor3 = color
                lbl.Text = labelText
                lbl.Parent = bb

                secretEspEntries[part] = bb
            else
                local lbl = bb:FindFirstChild("Txt")
                if lbl and lbl:IsA("TextLabel") then
                    lbl.TextColor3 = color
                    lbl.Text = labelText
                end
            end
        end
    end

    for part, bb in pairs(secretEspEntries) do
        if not activeParts[part] or not part.Parent then
            if bb and bb.Parent then pcall(function() bb:Destroy() end) end
            secretEspEntries[part] = nil
        end
    end
end

-- Vòng Radar ESP Bí mật (0% CPU khi tắt hoặc ở Biển 2/3)
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if _G.Secret3000ESP and WorldSea == 1 then
            runFeature("Radar Bí mật Lv 3000", updateSecretESP)
            task.wait(1.6)
        else
            if next(secretEspEntries) ~= nil or secretEspFolder then
                clearSecretESP()
            end
            task.wait(2.5)
        end
    end
    clearSecretESP()
end)

local function fireGuiButton(btn)
    if not btn or not btn:IsA("GuiButton") then return false end
    local fired = false
    local gc = getconnections or (getgenv and getgenv().getconnections)
    if type(gc) == "function" then
        for _, sigName in ipairs({"Activated", "MouseButton1Click"}) do
            local sig = btn[sigName]
            if sig then
                for _, conn in ipairs(gc(sig)) do
                    if conn and type(conn.Fire) == "function" then
                        pcall(function() conn:Fire() end)
                        fired = true
                    end
                end
            end
        end
    end
    if type(firesignal) == "function" then
        pcall(function() firesignal(btn.MouseButton1Click) end)
        pcall(function() firesignal(btn.Activated) end)
        fired = true
    end
    return fired
end

local DIALOGUE_AVOID_WORDS = {
    "cancel", "nevermind", "bỏ qua", "thôi", "không", "no thanks",
    "second sea", "sea 2", "biển 2", "dressrosa", "bye",
}

local function isDialogueVisible()
    local pg = Player:FindFirstChild("PlayerGui")
    local mainGui = pg and pg:FindFirstChild("Main")
    local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
    return dlg ~= nil and dlg.Visible == true
end

local function readAndAdvanceDialogue(preferredKeywords, isCaptainNpc)
    local capturedText = ""
    local clicked = false
    pcall(function()
        local pg = Player:FindFirstChild("PlayerGui")
        local mainGui = pg and pg:FindFirstChild("Main")
        local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
        if not dlg or not dlg.Visible then return end

        for _, d in ipairs(dlg:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible and type(d.Text) == "string" and #d.Text > 3 then
                capturedText = capturedText .. " " .. d.Text
            end
        end

        local lowCaptured = string.lower(capturedText)
        local askingSea2Travel = isCaptainNpc
            or lowCaptured:find("second sea", 1, true)
            or lowCaptured:find("sea 2", 1, true)
            or lowCaptured:find("biển 2", 1, true)
            or lowCaptured:find("dressrosa", 1, true)

        local buttons = {}
        for _, optName in ipairs({"Option1", "Option2", "Option3"}) do
            local opt = dlg:FindFirstChild(optName) or dlg:FindFirstChild(optName, true)
            if opt and opt:IsA("GuiButton") and opt.Visible then
                local bt = string.lower(tostring(opt.Text or ""))
                for _, d in ipairs(opt:GetDescendants()) do
                    if d:IsA("TextLabel") and type(d.Text) == "string" then
                        bt = bt .. " " .. string.lower(d.Text)
                    end
                end
                -- Chặn tuyệt đối nút "Yes / Có" đưa sang Sea 2 khi nói chuyện với Experienced Captain!
                local isTravelYes = askingSea2Travel and optName == "Option1"
                    and (bt:find("yes", 1, true) or bt:find("có", 1, true) or bt:find("go", 1, true) or bt:find("đi", 1, true))
                    and not bt:find("lookout", 1, true) and not bt:find("canh", 1, true) and not bt:find("tàu", 1, true)
                if (not isTravelYes) and (not matchKeywordList(bt, DIALOGUE_AVOID_WORDS)) then
                    table.insert(buttons, {Btn = opt, Text = bt, Name = optName})
                end
            end
        end
        if #buttons == 0 then return end

        local chosenBtn = nil
        local function isNormalGrindQuestBtn(txt)
            local t = txt:gsub("^%s+", ""):gsub("%s+$", "")
            return t == "quest" or t == "quests" or t == "nhiệm vụ" or t == "nhận nhiệm vụ"
                or t:find("%[lv%.", 1) ~= nil or t:find("level %d", 1) ~= nil or t:find("cấp %d", 1) ~= nil
        end

        if type(preferredKeywords) == "table" and #preferredKeywords > 0 then
            for _, entry in ipairs(buttons) do
                if (not isNormalGrindQuestBtn(entry.Text)) and matchKeywordList(entry.Text, preferredKeywords) then
                    chosenBtn = entry.Btn
                    break
                end
            end
        end
        if not chosenBtn then
            if askingSea2Travel then
                for _, entry in ipairs(buttons) do
                    if entry.Name == "Option2" then
                        chosenBtn = entry.Btn
                        break
                    end
                end
                if not chosenBtn then return end
            else
                -- Trên NPC giao nhiệm vụ đảo (Pirate Adventurer, Villager, Jail Keeper, Adventurer...), TUYỆT ĐỐI KHÔNG bấm Option1 "Quest / Nhiệm vụ" cày cấp thường!
                -- Nếu NPC chỉ còn nút "Nhiệm vụ" thường mà không có nhánh "Nói chuyện / Bí mật" -> tức là NV Bí mật của NPC đó đã xong hoặc đang đóng!
                for _, entry in ipairs(buttons) do
                    if not isNormalGrindQuestBtn(entry.Text) then
                        chosenBtn = entry.Btn
                        break
                    end
                end
                if not chosenBtn then
                    capturedText = capturedText .. " [HAOTOOL_ONLY_NORMAL_QUEST]"
                    for _, cancelName in ipairs({"Cancel", "Option3", "Option2"}) do
                        local cBtn = dlg:FindFirstChild(cancelName) or dlg:FindFirstChild(cancelName, true)
                        if cBtn and cBtn:IsA("GuiButton") and cBtn.Visible and not isNormalGrindQuestBtn(string.lower(tostring(cBtn.Text or ""))) then
                            fireGuiButton(cBtn)
                            break
                        end
                    end
                    return
                end
            end
        end
        clicked = fireGuiButton(chosenBtn)
    end)
    return capturedText, clicked
end

local function tapWorldPartOnScreen(part)
    if not part or not part.Parent then return false end
    local ok, tapped = pcall(function()
        local cam = workspace.CurrentCamera
        if not cam then return false end
        local vp, onScreen = cam:WorldToViewportPoint(part.Position)
        if not onScreen then return false end
        local blockedByMenu = false
        pcall(function()
            local win = RuntimeEnv.HAOTOOL_WINDOW
            local root = win and win.Root
            if RuntimeEnv.HAOTOOL_MENU_VISIBLE == true and root and root.Visible == true then
                local p, s = root.AbsolutePosition, root.AbsoluteSize
                if vp.X >= p.X and vp.X <= (p.X + s.X) and vp.Y >= p.Y and vp.Y <= (p.Y + s.Y) then
                    blockedByMenu = true
                end
            end
        end)
        if blockedByMenu then return false end
        if os.clock() < (RuntimeEnv.HAOTOOL_STOP_BTN_PRESSED_UNTIL or 0)
            or os.clock() < (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0) then
            return false
        end
        RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = true
        VirtualInputManager:SendMouseButtonEvent(math.floor(vp.X), math.floor(vp.Y), 0, true, game, 0)
        task.wait(0.05)
        VirtualInputManager:SendMouseButtonEvent(math.floor(vp.X), math.floor(vp.Y), 0, false, game, 0)
        RuntimeEnv.HAOTOOL_SENDING_VIRTUAL_INPUT = false
        return true
    end)
    return ok and tapped == true
end

local checkSecretLevelGain

local function triggerSecretObject(item, preferredDialogueKw, skipReclaim)
    if not item or not item.Part or not item.Part.Parent then return false, "" end
    local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
        or (type(_G.fireproximityprompt) == "function" and _G.fireproximityprompt)
    local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
        or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
        or (type(_G.fireclickdetector) == "function" and _G.fireclickdetector)
    local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
        or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
        or (type(_G.firetouchinterest) == "function" and _G.firetouchinterest)

    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp and (hrp.Position - item.Part.Position).Magnitude > 7 then
        toTarget(CFrame.new(item.Part.Position + Vector3.new(0, 3, 2)))
    end
    char = Player.Character
    hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        pcall(function()
            local cam = workspace.CurrentCamera
            if cam and item.Kind == "npc" then
                cam.CFrame = CFrame.lookAt(item.Part.Position + Vector3.new(0, 6, 10), item.Part.Position)
            end
        end)
    end
    stopFarmMovement()
    task.wait(0.15)

    local lowItemTitle = string.lower(tostring(item.Title or ""))
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    -- Mẹo quan trọng từ video NoopBF (13:11): Tắt hết vũ khí trên tay trước khi xoay mạch điện Kim Tự Tháp / Gương dưới biển / Cần gạt màu!
    if hum and (
        lowItemTitle:find("circuit", 1, true) or lowItemTitle:find("ring", 1, true)
        or lowItemTitle:find("dial", 1, true) or lowItemTitle:find("mirror", 1, true)
        or lowItemTitle:find("lever", 1, true) or (Player.Character and item.Part.Position.Y > 5000 and item.Kind ~= "npc")
    ) then
        pcall(function() hum:UnequipTools() end)
        task.wait(0.08)
    elseif hum then
        -- Nếu trong Balo đang có vật phẩm nhiệm vụ (Chìa khóa, Móc cáp, Dây cờ, Kính, Bản đồ), tự cầm lên khi tương tác cửa/trụ/NPC
        local bp = Player:FindFirstChildOfClass("Backpack")
        if bp then
            local questToolWords = {"rear door key", "key", "hook", "grapple", "rope", "glasses", "map", "petal", "lightning bolt"}
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") and matchKeywordList(string.lower(t.Name), questToolWords) then
                    if (lowItemTitle:find("door", 1, true) and string.lower(t.Name):find("key", 1, true))
                        or (lowItemTitle:find("zipline", 1, true) and (string.lower(t.Name):find("hook", 1, true) or string.lower(t.Name):find("grapple", 1, true)))
                        or (lowItemTitle:find("flag", 1, true) and string.lower(t.Name):find("rope", 1, true)) then
                        pcall(function() hum:EquipTool(t) end)
                        task.wait(0.12)
                        break
                    end
                end
            end
        end
    end

    local triggered = false
    if item.Kind == "touch" then
        if hrp and item.Part and item.Part.Parent then
            if type(touchFn) == "function" then
                pcall(function()
                    touchFn(hrp, item.Part, 0)
                    task.wait(0.1)
                    touchFn(hrp, item.Part, 1)
                end)
            end
            pcall(function() hrp.CFrame = item.Part.CFrame end)
            triggered = true
        end
    elseif item.Obj and item.Obj:IsA("ProximityPrompt") then
        local pr = item.Obj
        local oldHold = pr.HoldDuration
        pcall(function() pr.HoldDuration = 0 end)
        if type(promptFn) == "function" then
            pcall(function() promptFn(pr) end)
            triggered = true
        end
        pcall(function()
            pr:InputHoldBegin()
            task.wait(0.12)
            pr:InputHoldEnd()
            triggered = true
        end)
        pcall(function() pr.HoldDuration = oldHold end)
    elseif item.Obj and item.Obj:IsA("ClickDetector") and type(clickFn) == "function" then
        pcall(function() clickFn(item.Obj) end)
        triggered = true
    elseif item.Kind == "npc" and item.Owner then
        local pr = item.Owner:FindFirstChildWhichIsA("ProximityPrompt", true)
        local cd = item.Owner:FindFirstChildWhichIsA("ClickDetector", true)
        if pr then
            local oldHold = pr.HoldDuration
            pcall(function() pr.HoldDuration = 0 end)
            if type(promptFn) == "function" then
                pcall(function() promptFn(pr) end)
            end
            pcall(function() pr.HoldDuration = oldHold end)
            triggered = true
        end
        if cd and type(clickFn) == "function" then
            pcall(function() clickFn(cd) end)
            triggered = true
        end
        task.wait(0.18)
        if not isDialogueVisible() then
            local head = item.Owner:FindFirstChild("Head") or item.Part
            if tapWorldPartOnScreen(head) then
                triggered = true
            end
        end
    end

    local isCaptain = lowItemTitle:find("experienced captain", 1, true)
    local fullReply = ""
    local kw = preferredDialogueKw or (isCaptain and {
        "lookout", "keep lookout", "canh", "tàu", "quan sát", "duty",
    } or {
        "snowman", "người tuyết", "secret", "bí mật", "rumor", "tin đồn",
        "talk", "nói chuyện", "something else", "khác", "report", "báo",
        "complete", "hoàn thành", "claim", "boss", "stirs",
        "accept", "chấp nhận", "help", "giúp", "yes", "có", "sure",
        "ok", "next", "tiếp", "ready", "start", "thanks",
    })
    for step = 1, 5 do
        task.wait(0.28)
        if not isDialogueVisible() and step > 1 then break end
        local txt = readAndAdvanceDialogue(kw, isCaptain)
        if txt ~= "" then fullReply = fullReply .. " " .. txt end
    end

    if not skipReclaim and checkSecretLevelGain then
        checkSecretLevelGain(item.Kind == "npc" and item or nil)
    end
    return triggered, fullReply
end

checkSecretLevelGain = function(npcItem)
    local curLvl = getPlayerLevel()
    if curLvl > lastObservedLevel then
        local delta = curLvl - lastObservedLevel
        lastObservedLevel = curLvl
        sessionLevelsGained = sessionLevelsGained + delta
        local doneKey = QuestLedger.GetActive()
        if doneKey then
            QuestLedger.MarkDone(doneKey, string.format("+%d Cấp -> Lv.%d", delta, curLvl))
        end
        lastTaskSummary = string.format("Vừa tăng +%d cấp -> Lv %d/3000", delta, curLvl)
        notify("🎉 HOÀN THÀNH BÍ MẬT LV 3000!", string.format("Nhận +%d cấp (Tổng phiên: +%d) -> Cấp %d / 3000!%s", delta, sessionLevelsGained, curLvl, doneKey and (" [Đã khóa " .. doneKey .. " không làm lại]") or ""), 7)
        -- Khắc phục lỗi game chỉ trả +2 thay vì +5 cấp khi trả NPC: nói chuyện lại ngay!
        if delta > 0 and delta < 5 and npcItem and npcItem.Owner and npcItem.Owner.Parent then
            for _ = 1, 2 do
                task.wait(0.35)
                triggerSecretObject(npcItem, nil, true)
                local afterReclaim = getPlayerLevel()
                if afterReclaim > lastObservedLevel then
                    local extra = afterReclaim - lastObservedLevel
                    lastObservedLevel = afterReclaim
                    sessionLevelsGained = sessionLevelsGained + extra
                    notify("🎉 Đã nhận bù đủ +5 cấp!", string.format("Nhận thêm +%d cấp -> Cấp %d / 3000!", extra, afterReclaim), 6)
                end
            end
        end
        return true
    end
    return false
end

-- Giữ vị trí ngang tầm mắt hướng thẳng mặt vào vật thể giải đố (KHÔNG gọi holdWaitHover để không bị xóa góc xoay CFrame.lookAt!)
local function holdFacingProp(standPos, lookAtPos)
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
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
    local dir = (lookAtPos - standPos)
    if dir.Magnitude < 0.05 then
        hrp.CFrame = CFrame.new(standPos)
    else
        hrp.CFrame = CFrame.lookAt(standPos, lookAtPos)
    end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
end

-- Đứng giữ bên trong bong bóng / vòng kéo cờ / ghế thuyền trong N giây liên tục để hoàn thành thanh tiến trình!
local function holdInsideZone(part, holdSec)
    if not part or not part.Parent then return false end
    local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
        or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
    local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
    local startPos = part.Position
    toTarget(CFrame.new(startPos + Vector3.new(0, 1.5, 0)))
    local tEnd = os.clock() + (holdSec or 3.8)
    while os.clock() < tEnd and isSecret3000Enabled() and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if not part or not part.Parent then break end
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            -- Nếu bong bóng đã dịch chuyển nhân vật sang phòng ẩn (> 80 studs) -> dừng giữ ngay để mở rương!
            if (hrp.Position - startPos).Magnitude > 85 then
                break
            end
            holdFacingProp(part.Position + Vector3.new(0, 1.2, 0), part.Position + Vector3.new(0, 1.2, -2))
            if type(touchFn) == "function" then
                pcall(function()
                    touchFn(hrp, part, 0)
                    task.wait(0.05)
                    touchFn(hrp, part, 1)
                end)
            end
            local pr = part:FindFirstChildWhichIsA("ProximityPrompt", true)
                or (part.Parent and part.Parent:FindFirstChildWhichIsA("ProximityPrompt", true))
            if pr then
                local oldH = pr.HoldDuration
                pcall(function() pr.HoldDuration = 0 end)
                if type(promptFn) == "function" then pcall(function() promptFn(pr) end) end
                pcall(function() pr.HoldDuration = oldH end)
            end
        end
        task.wait(0.25)
    end
    setNoclip(false)
    checkSecretLevelGain(nil)
    return true
end

local PROP_STAND_OFFSETS = {
    Vector3.new(0, 0, 1),
    Vector3.new(1, 0, 0),
    Vector3.new(0, 0, -1),
    Vector3.new(-1, 0, 0),
}

local function activatePropWithTool(part, owner, weaponMode, durationSec, useBuso, useSkillTap)
    if not part or not part.Parent then return false end
    local char = Player.Character
    if useBuso == false then
        if char and char:FindFirstChild("HasBuso") then
            safeCommF("Buso")
        end
    else
        checkHaki()
        if char and not char:FindFirstChild("HasBuso") then
            safeCommF("Buso")
        end
    end

    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local reachDist = math.clamp(math.min(part.Size.X, part.Size.Z) * 0.5 + 2.3, 2.3, 6.2)
    if (hrp.Position - part.Position).Magnitude > 14 then
        toTarget(CFrame.new(part.Position + Vector3.new(0, 0.5, reachDist)))
    end

    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    local regAtk = net and (net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack"))
    local regHit = net and (net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit"))
    local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
    local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
        or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)

    local weaponCycle
    if weaponMode == "Cycle4" then
        weaponCycle = {"Melee", "Sword", "Gun", "Blox Fruit"}
    elseif weaponMode == "Cycle3" then
        weaponCycle = {"Melee", "Sword", "Gun"}
    elseif type(weaponMode) == "string" and weaponMode ~= "" then
        weaponCycle = {weaponMode}
    else
        weaponCycle = {_G.SelectWeapon or "Melee"}
    end

    local t0 = os.clock()
    local minDur = (#weaponCycle >= 4 and 5.6) or (#weaponCycle == 3 and 4.4) or (durationSec or 3.0)
    local tEnd = t0 + math.max(durationSec or 3.0, minDur)
    local initTrans = part.Transparency
    local checkStaticGuard = (#weaponCycle == 1 and (durationSec or 3.0) <= 6.5)
    local comboIdx = 1
    local lastSkillTap = 0
    local lastEquippedCategory = ""
    while os.clock() < tEnd and isSecret3000Enabled() and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if not part or not part.Parent or part.Transparency >= 0.92 then
            setNoclip(false)
            checkSecretLevelGain(nil)
            return true
        end
        if checkStaticGuard and (os.clock() - t0) >= 2.5 and math.abs(part.Transparency - initTrans) < 0.02 then
            local checkInst = owner or part
            local hasPromptOrHum = checkInst:FindFirstChildOfClass("Humanoid") ~= nil
                or checkInst:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
                or checkInst:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
            if not hasPromptOrHum then
                staticPropBlacklist[part] = true
                if owner then staticPropBlacklist[owner] = true end
                setNoclip(false)
                return false
            end
        end
        if owner and owner.Parent then
            local okDone, isDone = pcall(function()
                local a = owner:GetAttributes()
                return type(a) == "table" and (a.Broken == true or a.Cleaned == true or a.Cut == true or a.Completed == true or a.Repaired == true or a.Posed == true or a.Active == true)
            end)
            if okDone and isDone then
                setNoclip(false)
                checkSecretLevelGain(nil)
                return true
            end
        end

        -- Giữ mỗi hệ vũ khí trong Cycle3/Cycle4 đủ 1.35 giây (~9 đòn M1 + 1 chiêu Z) để server kịp nhận diện trang bị & đòn đánh (Sửa lỗi đảo vũ khí 0.15s quá nhanh!)
        local wIdx = (math.floor((os.clock() - t0) / 1.35) % #weaponCycle) + 1
        local desiredCat = weaponCycle[wIdx]
        local curTool = Player.Character and Player.Character:FindFirstChildOfClass("Tool")
        if desiredCat ~= lastEquippedCategory or not curTool then
            equipWeapon(desiredCat)
            lastEquippedCategory = desiredCat
            lastSkillTap = 0 -- Cho phép bung chiêu Z ngay trên hệ vũ khí vừa đổi sang
            task.wait(0.08)
        end

        local sideIdx = (math.floor((os.clock() - t0) / 1.1) % 4) + 1
        local dirVec = PROP_STAND_OFFSETS[sideIdx]
        local standY = math.max(part.Position.Y, 10)
        local stand = Vector3.new(
            part.Position.X + dirVec.X * reachDist,
            standY,
            part.Position.Z + dirVec.Z * reachDist
        )
        holdFacingProp(stand, part.Position)

        -- Kích hoạt Prompt/Click nếu vật có nút tương tác
        local pr = part:FindFirstChildWhichIsA("ProximityPrompt", true)
            or (owner and owner:FindFirstChildWhichIsA("ProximityPrompt", true))
        if pr and pr.Enabled and type(promptFn) == "function" then
            local oldH = pr.HoldDuration
            pcall(function() pr.HoldDuration = 0; promptFn(pr); pr.HoldDuration = oldH end)
        end
        local cd = part:FindFirstChildWhichIsA("ClickDetector", true)
            or (owner and owner:FindFirstChildWhichIsA("ClickDetector", true))
        if cd and type(clickFn) == "function" then
            pcall(function() clickFn(cd) end)
        end

        -- ĐÒN ĐÁNH THƯỜNG M1 CHUẨN UPDATE 30 TRÊN VẬT THỂ (bắn trực tiếp LeftClickRemote + VirtualUser + Tool:Activate + RegisterHit!)
        char = Player.Character
        hrp = char and char:FindFirstChild("HumanoidRootPart")
        local tool = char and char:FindFirstChildOfClass("Tool")
        if tool then
            pcall(function() tool:Activate() end)
            local lcr = tool:FindFirstChild("LeftClickRemote")
            if lcr and lcr:IsA("RemoteEvent") and hrp then
                local aimDir = part.Position - hrp.Position
                local aimUnit = aimDir.Magnitude > 0.01 and aimDir.Unit or Vector3.new(0, 0, -1)
                pcall(function() lcr:FireServer(aimUnit, comboIdx) end)
                comboIdx = (comboIdx % 4) + 1
            end
        end
        if regAtk and regHit then
            pcall(function()
                regAtk:FireServer(0)
                regHit:FireServer(part, {{owner or part, part}})
            end)
        end
        pcall(function()
            local cam = workspace.CurrentCamera
            local camCF = cam and cam.CFrame or CFrame.new()
            VirtualUser:Button1Down(Vector2.new(0, 0), camCF)
            task.wait(0.01)
            VirtualUser:Button1Up(Vector2.new(0, 0), camCF)
        end)
        pcall(attack)
        tapWorldPartOnScreen(part)

        -- CHỈ tung chiêu Z khi nhiệm vụ bắt buộc dùng chiêu (VD: mây tích điện / tượng); phá băng sư phụ dùng 100% ĐÁNH THƯỜNG M1!
        if useSkillTap == true and (os.clock() - lastSkillTap) >= 1.2 then
            lastSkillTap = os.clock()
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Z, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Z, false, game)
            end)
        end
        if checkSecretLevelGain(nil) then
            setNoclip(false)
            return true
        end
        task.wait(0.15)
    end
    setNoclip(false)
    checkSecretLevelGain(nil)
    return true
end

local function strikeBreakableObject(item)
    if not item or not item.Part or not item.Part.Parent then return false end
    local lowTitle = string.lower(tostring(item.Title or ""))
    local wMode = nil
    local useBuso = true
    local useSkill = false
    if lowTitle:find("bell", 1, true) then
        -- Chuông vàng Upper Skylands (05:14): tương tác xoay vòng đúng 3 hệ Melee -> Sword -> Gun
        wMode = "Cycle3"
    elseif lowTitle:find("statue", 1, true) then
        -- 4 Tượng Đấu Trường (10:25): cầm đúng thể loại với bức tượng (xoay đủ 4 hệ + chiêu Z)
        wMode = "Cycle4"
        useSkill = true
    elseif lowTitle:find("mark", 1, true) or lowTitle:find("target", 1, true) then
        -- Điểm đánh dấu dưới cột Đấu Trường (15:52): dùng Súng bắn vào
        wMode = "Gun"
    elseif lowTitle:find("rope", 1, true) or lowTitle:find("windmill", 1, true) or lowTitle:find("sail", 1, true) or lowTitle:find("pipe", 1, true) then
        -- Dây cối xay gió (07:15) & Ống nước Water 7 (13:59): dùng Kiếm
        wMode = "Sword"
    elseif lowTitle:find("cloud", 1, true) then
        -- Mây tích điện Đảo Trời Thấp (12:49) & Mây đen Upper Sky: dùng chiêu Kiếm
        wMode = "Sword"
        useSkill = true
    elseif lowTitle:find("cactus", 1, true) then
        wMode = "Sword"
        useBuso = true
        useSkill = false
    elseif lowTitle:find("monolith", 1, true) or lowTitle:find("pillar", 1, true) or lowTitle:find("rune", 1, true)
        or lowTitle:find("tablet", 1, true) or lowTitle:find("wire", 1, true) or lowTitle:find("cable", 1, true)
        or lowTitle:find("banana", 1, true) or lowTitle:find("lava", 1, true) then
        -- 8 Bia đá (07:23), Dây điện Water 7 (05:35), Cây chuối/khỉ (03:05/06:41), Cục núi lửa (11:11): dùng Võ M1
        wMode = "Melee"
    elseif lowTitle:find("ice", 1, true) or lowTitle:find("gem", 1, true) or lowTitle:find("frozen", 1, true) then
        -- Phá băng sư phụ / Băng xanh Đảo Băng: CHỈ ĐÁNH THƯỜNG M1 liên tục cho tới khi băng vỡ (KHÔNG dùng chiêu Z tránh lao lệch khỏi băng!)
        wMode = "Melee"
        useSkill = false
        return activatePropWithTool(item.Part, item.Owner, wMode, 18.0, true, false)
    end
    local dur = (wMode == "Cycle4" or wMode == "Cycle3") and 4.0 or 3.2
    return activatePropWithTool(item.Part, item.Owner, wMode, dur, useBuso, useSkill)
end

-- Xoay vật thể giải đố nhiều nấc (Vòng mạch điện Kim Tự Tháp Upper Sky / Gương chiếu sáng Dưới Biển):
-- Tắt vũ khí trên tay rồi ấn xoay 1..maxClicks nấc cho tới khi khớp góc (Aligned / Active / Completed / bật Beam hoặc Neon)!
local function rotateMultiStepPuzzleItem(item, maxClicks)
    if not item or not item.Part or not item.Part.Parent then return false end
    local char = Player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then pcall(function() hum:UnequipTools() end) end

    local target = getPropUnitModel(item.Part) or item.Owner or item.Part
    local function isPuzzleNodeSolved()
        for _, inst in ipairs({target, item.Owner, item.Part}) do
            if inst and inst.Parent then
                local okA, a = pcall(function() return inst:GetAttributes() end)
                if okA and type(a) == "table" then
                    if a.Aligned == true or a.Completed == true or a.Solved == true or a.Connected == true or a.Lit == true or a.Correct == true then
                        return true
                    end
                end
                for _, ch in ipairs(inst:GetChildren()) do
                    if ch:IsA("BoolValue") then
                        local cn = string.lower(ch.Name)
                        if (cn == "aligned" or cn == "completed" or cn == "solved" or cn == "connected" or cn == "correct" or cn == "lit") and ch.Value == true then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end

    if isPuzzleNodeSolved() then return true end
    local clicks = math.clamp(maxClicks or 4, 1, 6)
    for step = 1, clicks do
        if not isSecret3000Enabled() or RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
        if hum then pcall(function() hum:UnequipTools() end) end
        triggerSecretObject(item, nil, true)
        if checkSecretLevelGain(nil) or isPuzzleNodeSolved() then
            return true
        end
        if step < clicks then
            task.wait(0.32)
        end
    end
    return true
end

local function secretHasSolidGround(pos)
    if not pos then return false, nil end
    local ok, hit = pcall(function()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = Player.Character and { Player.Character } or {}
        return workspace:Raycast(pos + Vector3.new(0, 12, 0), Vector3.new(0, -85, 0), params)
    end)
    if ok and hit and hit.Instance and hit.Material ~= Enum.Material.Water and hit.Position.Y >= -65 then
        return true, hit.Position
    end
    return false, nil
end

local function rescueSecretFromWater()
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return false end
    -- TUYỆT ĐỐI KHÔNG kéo nhân vật khi đang ở Thành Phố Dưới Biển (X > 15000) hoặc trong hầm Hasan / cống ngầm Water 7 (có nền gạch bên dưới)!
    if hrp.Position.X > 15000 then return false end
    local okSt, st = pcall(function() return hum:GetState() end)
    local isSwimming = (okSt and st == Enum.HumanoidStateType.Swimming)
    local fellIntoOceanVoid = (hrp.Position.Y < -4.5 and not secretHasSolidGround(hrp.Position))
    if isSwimming or fellIntoOceanVoid then
        local safePos = Vector3.new(hrp.Position.X, 55, hrp.Position.Z)
        pcall(function()
            hrp.CFrame = CFrame.new(safePos)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        holdWaitHover(safePos)
        return true
    end
    return false
end

local function moveToSecretIsland(isl, subIdx)
    if not isl then return false end
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local targetVec = getLiveSecretPoint(isl, subIdx) or isl.Pos

    if isl.Entrance and (hrp.Position - targetVec).Magnitude > 2500 and (os.clock() - lastEntranceCallAt) >= 4 then
        lastEntranceCallAt = os.clock()
        safeCommF("requestEntrance", isl.Entrance)
        task.wait(0.7)
    end

    char = Player.Character
    hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    if (hrp.Position - targetVec).Magnitude > 35 then
        toTarget(CFrame.new(targetVec + Vector3.new(0, 4, 0)))
        local c2 = Player.Character
        local r2 = c2 and c2:FindFirstChild("HumanoidRootPart")
        if r2 and not secretHasSolidGround(r2.Position) then
            holdWaitHover(Vector3.new(r2.Position.X, math.max(r2.Position.Y, 85), r2.Position.Z))
        end
    end
    char = Player.Character
    hrp = char and char:FindFirstChild("HumanoidRootPart")
    return hrp ~= nil and (hrp.Position - targetVec).Magnitude <= 55
end

local lastWaveCombatAt = 0

-- Trạng thái hiển thị rõ ràng: ĐANG LÀM NV GÌ + BƯỚC HIỆN TẠI + CÁCH LÀM CHI TIẾT
local activeIslandLabel = "Chờ chọn đảo Biển 1"
local activeQuestName = "Chưa kích hoạt nhiệm vụ"
local activeStepDetail = "Bật Auto NV Level 3000 để bắt đầu"
local activeHowToGuide = "Hệ thống sẽ tự động về Biển 1 và giải theo thứ tự nhiệm vụ tối ưu nhất (+5 cấp / bí mật)."

-- Đồng hồ lịch Janus (:00 / :30 UTC) + Secrets Master (:30) + Giờ Ngày/Đêm trong game
local function getScheduleClockSummary()
    local ok, utc = pcall(function() return os.date("!*t") end)
    local gameHour = 12
    pcall(function() gameHour = Lighting.ClockTime end)
    local dayTag = (gameHour >= 18 or gameHour < 6) and "🌙 Đêm" or "☀️ Ngày"
    if not ok or type(utc) ~= "table" then
        return dayTag
    end
    local m = utc.min or 0
    if m <= 4 or (m >= 30 and m <= 34) then
        return string.format("🚨 CỬA SỔ JANUS (:00/:30 UTC • %02d:%02d) • %s", utc.hour or 0, m, dayTag)
    elseif m > 34 then
        return string.format("⏱ %02d:%02d UTC (Hỏi Master :30 • Còn %dp tới Boss/Janus :00) • %s", utc.hour or 0, m, 60 - m, dayTag)
    else
        return string.format("⏱ %02d:%02d UTC (Còn %dp tới mốc :30 Janus/Master) • %s", utc.hour or 0, m, 30 - m, dayTag)
    end
end

-- Bảng tóm tắt nhiệm vụ chính & cách làm của từng đảo theo chuẩn lộ trình 3 nhóm Noop BloxFruit
local ISLAND_DEFAULT_QUEST_INFO = {
    MiddleTown = {
        Quest = "[Nhóm 1 • Mở Màn] Đếm Tàu 8h • Trực Janus (:00/:30) • Bản Đồ 5 Điểm",
        HowTo = "1) Gặp Experienced Captain chọn mục 2 mở đếm giờ 8 tiếng trước tiên. 2) Phút :00/:30 UTC kiểm tra gara Janus -> lấy chìa nhà Robotmega mở cửa sau. 3) Phút :30 hỏi Secrets Master. 4) Võ đánh cây lấy Bản Đồ 5 điểm & cổng The Finale.",
    },
    Jungle = {
        Quest = "[Nhóm 2 • Làm Ngay] Móc Cáp Zipline • Khỉ Trộm Kính • Cây Chuối Boss",
        HowTo = "1) Lấy móc bên dưới -> lên bệ gỗ trên cây ném móc về đảo chính. 2) Dùng Võ M1 đấm gốc cây có dấu chân khỉ (gần Saber) đòi kính trả ông già. 3) Phút :00 rung cây chuối gọi Awakened Gorilla King.",
    },
    PirateVillage = {
        Quest = "[Nhóm 2 • Làm Ngay] Chém 5 Dây Cối Xay Gió • Vạc Nấu & Nhà Đầu Bếp",
        HowTo = "1) Cầm Kiếm chém đứt 5 sợi dây buộc quanh cối xay gió (+5 cấp). 2) Chờ nhà dưới Đầu bếp/Quán rượu mở cửa vào dọn quái. 3) Phút :00 bỏ lông Yeti vào vạc nấu trên ban công gọi Awakened Chef.",
    },
    Desert = {
        Quest = "[Sa Mạc] Phủi Sạch Bụi 8 Đá (Đánh Thường) • Cứu Hasan • 10 Xương Rồng NV",
        HowTo = "1) Đánh thường M1 phủi sạch hết bụi từng cục đá 1 (xong cục này mới qua cục kế), phủi hết 8 đá là xong (+5 cấp). 2) Xuống hầm diệt 4 Skeletons cứu Hasan -> báo Merchant (+5 cấp). 3) Chỉ đánh 10 cây xương rồng nhiệm vụ đơm hoa (bỏ qua cây của map) -> nộp Merchant (+5 cấp).",
    },
    FrozenVillage = {
        Quest = "[Đảo Băng] Phá Băng Sư Phụ (Đánh Thường) & Lăn 3 Tuyết Báo Villager",
        HowTo = "1) Vào hang Sư phụ (Ability Teacher): chỉ ĐÁNH THƯỜNG M1 liên tục cho băng vỡ là xong (+5 cấp). 2) Có tuyết rơi/ban đêm: lên bãi tuyết lăn gộp 3 cục tuyết thành Người Tuyết rồi về báo Villager hoàn thành (+5 cấp).",
    },
    MarineFortress = {
        Quest = "[Nhóm 2 • Làm Ngay] Kéo Cờ Parlus • Pháo Bảo Vệ & Bắn Pháo Đài Boss",
        HowTo = "1) Từ chỗ boss đi ra nhìn trái gặp Parlus -> qua bãi quái trái nhặt dây -> kéo cờ (lách bom). 2) Trực chữ đỏ dùng 2 pháo bắn tàu địch. 3) Phút :00 lên pháo bắn vỡ nóc pháo đài gọi Awakened Vice Admiral.",
    },
    Prison = {
        Quest = "[Nhóm 2 • Làm Ngay] 3 Tù Nhân Vượt Ngục • Ghế Điện Warden • Cần Gạt 4 Màu",
        HowTo = "1) Bắt 3 tù nhân (đóng bè bờ biển, phá tường trong, đào hầm bãi cỏ) -> báo Jail Keeper. 2) Phòng chích điện lấy Chìa Khóa -> lên mở tương tác Cái Ghế gọi Giám Ngục. 3) Cần gạt Boss: Đỏ -> Xanh dương -> Xanh lá -> Xanh dương.",
    },
    Colosseum = {
        Quest = "[Nhóm 2 • Làm Ngay] Emperor 3 Bãi Quái • Tượng Cùng Hệ Vũ Khí • Súng Bắn Cột",
        HowTo = "1) Lên cao gặp Colosseum Emperor -> xuống dọn 3 bãi/đợt quái -> trả NV. 2) Tượng cầm hệ nào dùng đúng thể loại đó (Kiếm/Súng/Võ/Trái) đánh vô dáng. 3) Chữ đỏ: xuống chân đảo dùng Súng bắn dấu trên cột.",
    },
    MagmaVillage = {
        Quest = "[Nhóm 2 • Làm Ngay] Cục Lava Bến Tàu • Hầm Mỏ Đêm • Tinh Thể Dung Nham",
        HowTo = "1) Lại hồ lava đấm cục núi lửa nhú lên rồi dọn sạch quái (+5 cấp). 2) Trời tối vào hầm mỏ phía sau dọn sự kiện. 3) Phút :00 kích hoạt đủ tinh thể dung nham phát sáng quanh miệng núi lửa gọi Boss.",
    },
    UnderwaterCity = {
        Quest = "[Nhóm 2 • Làm Ngay] Bong Bóng Phòng Ẩn • Xoay Gương • Mở Sò Ngọc Trai",
        HowTo = "1) Đứng trong bong bóng vài giây bay vào phòng bí mật -> mở rương -> dọn quái -> trả NV. 2) Góc phải chỗ Karate Người Cá: tắt vũ khí xoay gương chiếu sáng tới tường. 3) Phút :00 mở nắp sò ngọc trai gọi Boss.",
    },
    LowerSkylands = {
        Quest = "[Nhóm 2 & 3] Chiêu Kiếm Phá Mây Điện • Đám Mây Vàng • Két Lâu Đài",
        HowTo = "1) Dùng chiêu Kiếm chém mây xám tích điện lấy Lightning Bolt nộp Mad Scientist. 2) Trực chữ đỏ trên đảo: bay dí theo Đám Mây Vàng dọn quái mở rương. 3) Đột nhập lâu đài dọn quái -> lấy mật khẩu -> mở két.",
    },
    UpperSkylands = {
        Quest = "[Nhóm 2 & Boss :00] Tắt Vũ Khí Xoay Mạch Đền • Mây Đen • Chuông Vàng 3 Hệ",
        HowTo = "1) Gặp NPC trước -> vào Kim Tự Tháp TẮT HẾT VŨ KHÍ xoay thành vòng tròn -> ra ngoài chạy né sét thần sấm. 2) Boss Bazooka: phá mây đen quanh đền. 3) Boss 'Beautiful day': rung chuông vàng bằng Melee, Kiếm, Súng.",
    },
    FountainCity = {
        Quest = "[Nhóm 2 & Boss :00] Kiếm Sửa Ống Nước • Nắp Cống Đêm • Melee Đấm Dây Điện",
        HowTo = "1) Cầm Kiếm tương tác các ống nước quanh đảo. 2) Ban đêm xuống góc đảo mở nắp cống (không mở được thì hop) dọn sạch quái cống. 3) Phút :00 dùng Melee đấm các cọng dây điện dưới đất gọi Awakened Cyborg.",
    },
}

local function resolveSpecificQuestAndHowTo(isl, actionKind, targetTitle)
    local low = string.lower(tostring(targetTitle or ""))
    local def = (isl and ISLAND_DEFAULT_QUEST_INFO[isl.Id]) or {
        Quest = isl and isl.Name or "Nhiệm vụ Bí mật Biển 1",
        HowTo = "Quét & hoàn thành mục tiêu bí mật trên đảo hiện tại (+5 cấp / bí mật).",
    }

    if low:find("janus", 1, true) or low:find("rear door", 1, true) or low:find("computer", 1, true) then
        return "[Nhóm 1 • KHẨN CẤP] Thông báo Janus (:00/:30 UTC • +5 Cấp)",
            "Gặp Janus trong gara cạnh Captain -> qua nhà Robotmega bên cạnh lấy Rear Door Key -> vòng ra cửa sau mở khóa xem máy tính -> về trả Janus!"
    end
    if low:find("experienced captain", 1, true) then
        return "[Nhóm 1 • Mở Màn] Đếm Tàu / Lookout Duty (+5 Cấp)",
            "Nói chuyện Experienced Captain chọn mục 2 ('Keep lookout') để kích hoạt đếm giờ 8 tiếng ngay từ đầu (hoặc quay lại chọn đáp án màu cờ tàu sau 8h)."
    end
    if actionKind == "awakened" or low:find("awakened", 1, true) then
        return "[Nhóm 1 • Boss Giờ] Hạ Boss Thức Tỉnh: " .. tostring(targetTitle),
            "Đánh bại Boss Thức Tỉnh vừa xuất hiện, sau đó hệ thống game sẽ chỉ thẳng NPC trên đảo để nhận +5 cấp (tổng 10 Boss = +50 cấp)!"
    end
    if low:find("ability teacher", 1, true) or (isl and isl.Id == "FrozenVillage" and (low:find("ice", 1, true) or low:find("frozen", 1, true))) then
        return "[Nhóm 2 • Làm Ngay] Đảo Tuyết: Phá Băng Thầy Haki (+5 Cấp)",
            "Vào hang dưới chân Đảo Tuyết -> dùng đánh thường M1 phá tảng băng nhốt Ability Teacher -> nói chuyện nhận +5 cấp."
    end
    if low:find("snowball", 1, true) or low:find("snowman", 1, true) then
        return "[Nhóm 3 • Tuyết Rơi] Đảo Tuyết: Lăn 3 Nhúm Tuyết (+5 Cấp)",
            "Đứng trên Đảo Tuyết đợi hiệu ứng tuyết rơi -> tìm 3 nhúm tuyết nhô lên dưới đất, lăn ghép thành người tuyết rồi báo Villager."
    end
    if low:find("rope", 1, true) or low:find("windmill", 1, true) or low:find("sail", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Đảo Hải Tặc: Chặt Dây Cối Xay Gió (+5 Cấp)",
            "Cầm Kiếm (Sword) chặt đứt hết 5 sợi dây buộc quanh cối xay gió để cánh quạt hoạt động trở lại."
    end
    if low:find("tavern", 1, true) or low:find("brawl", 1, true) or low:find("drunk", 1, true) or low:find("cauldron", 1, true) then
        return "[Nhóm 1/3] Đảo Hải Tặc: Nhà Đầu Bếp & Vạc Nấu (+5 Cấp)",
            "Chờ cửa nhà dưới Đầu bếp mở thì vào dọn sạch bầy quái; phút :00 bỏ nguyên liệu lông Yeti vào vạc nấu trên ban công gọi Awakened Chef."
    end
    if low:find("hasan", 1, true) or low:find("skeleton", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Sa Mạc: Giải Cứu Rãnh Kim Tự Tháp (+5 Cấp)",
            "Xuống rãnh hầm cát cạnh Kim Tự Tháp -> dọn sạch 4 Desert Skeletons -> nói chuyện cứu Hasan -> về báo Desert Merchant."
    end
    if low:find("monolith", 1, true) or low:find("pillar", 1, true) or low:find("rune", 1, true) or low:find("tablet", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Sa Mạc: Phủi Sạch Bụi 8 Cục Đá (+5 Cấp)",
            "Chỉ dùng ĐÁNH THƯỜNG M1 đánh sạch hết bụi bám trên từng cục đá 1 gần Kim Tự Tháp, phủi sạch hết 8 cục đá là hoàn thành!"
    end
    if low:find("cactus", 1, true) or low:find("petal", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Sa Mạc: Đánh 10 Xương Rồng Nhiệm Vụ (+5 Cấp)",
            "Chỉ đánh các cây xương rồng nhiệm vụ đơm hoa trên đảo (bỏ qua 100% cây xương rồng có sẵn của map) -> nhặt cánh hoa trả Desert Merchant."
    end
    if low:find("emperor", 1, true) or low:find("gladiator", 1, true) or low:find("champion", 1, true) or low:find("apprentice", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Đấu Trường: Dọn 3 Bãi Quái Emperor (+5 Cấp)",
            "Nói chuyện Colosseum Emperor trên cao -> xuống dọn sạch 3 đợt/bãi quái liên tiếp -> quay lại trả nhiệm vụ."
    end
    if low:find("statue", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Đấu Trường: Bức Tượng Vũ Khí (+5 Cấp)",
            "Ra ngoài chỗ các bức tượng: tượng cầm hệ nào thì cầm đúng thể loại đó (Kiếm/Súng/Võ/Trái) chém thường & xài chiêu cho tượng vô dáng."
    end
    if low:find("mark", 1, true) or low:find("target", 1, true) then
        return "[Nhóm 3 • Chữ Đỏ] Đấu Trường: Súng Bắn Cột Chân Đảo (+5 Cấp)",
            "Khi có thông báo sự kiện trên Đấu Trường, đi vòng dưới chân đảo tìm điểm đánh dấu giữa cây cột -> cầm Súng bắn vào làm mini-game."
    end
    if low:find("escaped", 1, true) or low:find("jail keeper", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Nhà Tù: Bắt 3 Tù Nhân Vượt Ngục (+5 Cấp)",
            "Dọn đủ 3 nhóm vượt ngục: (1) Đóng bè bờ biển, (2) Phá tường bên trong, (3) Đào hầm bãi cỏ kế bên -> báo Jail Keeper."
    end
    if low:find("lever", 1, true) or low:find("chair", 1, true) or low:find("coat", 1, true) or (isl and isl.Id == "Prison" and low:find("key", 1, true)) then
        return "[Nhóm 1 & 2] Nhà Tù: Ghế Điện Giám Ngục & Cần Gạt 4 Màu (+5/+10 Cấp)",
            "Lấy chìa khóa phòng chích điện đem lên mở chuỗi tương tác vào Cái Ghế gọi Giám Ngục; cần gạt Boss gạt theo màu: Đỏ -> Xanh dương -> Xanh lá -> Xanh dương."
    end
    if low:find("slime", 1, true) or low:find("elemental", 1, true) or low:find("lava rock", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Núi Lửa: Đấm Cục Lava & Dọn Quái (+5 Cấp)",
            "Lại hồ lava gần bến tàu, đấm vào cục núi lửa nhú lên rồi dọn sạch bầy quái là hoàn thành 1 sao."
    end
    if low:find("ore", 1, true) or low:find("geyser", 1, true) or low:find("crystal", 1, true) or low:find("miner", 1, true) then
        return "[Nhóm 1 & 2] Núi Lửa: Hầm Mỏ Trời Tối & Tinh Thể Lava (+5/+10 Cấp)",
            "Trời tối vào hầm mỏ phía sau dọn sự kiện; phút :00 tương tác đủ tinh thể dung nham phát sáng quanh miệng núi lửa gọi Boss."
    end
    if low:find("crane", 1, true) or low:find("sewer", 1, true) or low:find("hatch", 1, true) or low:find("megalo", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Water 7: Mở Nắp Cống Ngầm (+5 Cấp)",
            "Xuống góc đảo mở nắp cống (thường mở ban đêm, không mở được thì hop server) -> vào cống dọn hết bầy quái Megalo Brute."
    end
    if low:find("pipe", 1, true) or low:find("wire", 1, true) or low:find("cable", 1, true) then
        return "[Nhóm 1 & 2] Water 7: Kiếm Sửa Ống Nước & Melee Đấm Dây Điện (+5/+10 Cấp)",
            "Dùng Kiếm tương tác vào các ống nước quanh đảo; phút :00 lại gần dây điện dưới đất dùng Melee đấm sửa điện gọi Awakened Cyborg."
    end
    if low:find("bubble", 1, true) or low:find("wraith", 1, true) or low:find("mirror", 1, true) or low:find("clam", 1, true) or low:find("pearl", 1, true) then
        return "[Nhóm 1 & 2] Dưới Biển: Bong Bóng • Xoay Gương • Sò Ngọc Trai (+5 Cấp)",
            "Đứng trong bong bóng vào phòng ẩn mở rương dọn quái; tắt vũ khí xoay gương góc phải chiếu sáng tới tường; phút :00 mở nắp sò ngọc trai."
    end
    if low:find("circuit", 1, true) or low:find("ring", 1, true) or low:find("dial", 1, true) or low:find("bell", 1, true) then
        return "[Nhóm 1 & 2] Upper Sky: Tắt Vũ Khí Xoay Mạch & Chuông Vàng (+5 Cấp)",
            "Gặp NPC trước -> vào Kim Tự Tháp TẮT HẾT VŨ KHÍ xoay vòng tròn rồi ra ngoài né sét; Boss 'Beautiful day' rung chuông vàng bằng Melee, Kiếm, Súng."
    end
    if low:find("golden cloud", 1, true) or low:find("safe", 1, true) or low:find("password", 1, true) then
        return "[Nhóm 3 • Chữ Đỏ] Đảo Trời Thấp: Đám Mây Vàng & Mở Két Lâu Đài (+5 Cấp)",
            "Trực trên đảo chờ chữ đỏ: bay dí theo đám mây vàng dọn quái mở rương; vào lâu đài dọn quái lấy mật khẩu mở két."
    end
    if low:find("mad scientist", 1, true) or low:find("bolt", 1, true) or low:find("storm", 1, true) then
        return "[Nhóm 2 • Làm Ngay] Đảo Trời Thấp: Chiêu Kiếm Phá Mây Điện (+5 Cấp)",
            "Tìm đám mây tích điện giữa các đám mây, dùng chiêu Kiếm chém vỡ lấy Lightning Bolt nộp Mad Scientist."
    end
    if low:find("zipline", 1, true) or low:find("hook", 1, true) or low:find("grapple", 1, true) or low:find("footprint", 1, true) or low:find("banana", 1, true) then
        return "[Nhóm 1 & 2] Đảo Khỉ: Móc Cáp • Khỉ Trộm Kính • Cây Chuối Boss (+5 Cấp)",
            "Lấy móc dưới đất leo lên bệ gỗ trên cây ném về đảo chính; dùng Võ M1 đấm gốc cây có dấu chân khỉ đòi kính; phút :00 rung cây chuối gọi Boss."
    end
    if low:find("parlus", 1, true) or low:find("flag", 1, true) or low:find("cannon", 1, true) then
        return "[Nhóm 1/2/3] Tổng Bộ: Kéo Cờ • Pháo Bảo Vệ • Bắn Pháo Đài Boss (+5 Cấp)",
            "Gặp Parlus -> ra bãi quái trái nhặt dây kéo cờ; chữ đỏ dùng 2 pháo bắn tàu; phút :00 lên pháo bắn vỡ pháo đài gọi Awakened Vice Admiral."
    end
    return def.Quest, def.HowTo
end

-- ====== BẢNG HUD NỔI TRÊN MÀN HÌNH: HIỂN THỊ RÕ ĐANG LÀM NV GÌ & CÁCH LÀM ======
local secretHudGui = nil
local secretHudCard = nil
local secretHudHeaderLbl = nil
local secretHudQuestLbl = nil
local secretHudHowToLbl = nil
local secretHudCollapsed = false

local function destroyLiveQuestHud()
    if secretHudGui and secretHudGui.Parent then
        pcall(function() secretHudGui:Destroy() end)
    end
    secretHudGui = nil
    secretHudCard = nil
    secretHudHeaderLbl = nil
    secretHudQuestLbl = nil
    secretHudHowToLbl = nil
end

local function updateLiveQuestHud()
    if not isSecret3000Enabled() then
        if secretHudGui then destroyLiveQuestHud() end
        return
    end

    if not secretHudGui or not secretHudGui.Parent then
        pcall(function()
            local parent = getSafeGuiContainer()
            if not parent then return end
            local old = parent:FindFirstChild("HAOTOOL_Secret3000_HUD")
            if old then pcall(function() old:Destroy() end) end

            local sg = Instance.new("ScreenGui")
            sg.Name = "HAOTOOL_Secret3000_HUD"
            sg.ResetOnSpawn = false
            sg.DisplayOrder = 999500
            sg.Parent = parent

            local card = Instance.new("Frame")
            card.Name = "Card"
            card.AnchorPoint = Vector2.new(0.5, 0)
            card.Position = UDim2.new(0.5, 0, 0, 8)
            card.Size = UDim2.fromOffset(440, secretHudCollapsed and 30 or 94)
            card.BackgroundColor3 = Color3.fromRGB(17, 20, 28)
            card.BackgroundTransparency = 0.06
            card.BorderSizePixel = 0
            card.Active = true
            card.Draggable = true
            card.Parent = sg

            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 8)
            corner.Parent = card

            local stroke = Instance.new("UIStroke")
            stroke.Color = Color3.fromRGB(46, 54, 70)
            stroke.Thickness = 1
            stroke.Transparency = 0.1
            stroke.Parent = card

            local hdr = Instance.new("TextLabel")
            hdr.Size = UDim2.new(1, -108, 0, 22)
            hdr.Position = UDim2.fromOffset(10, 4)
            hdr.BackgroundTransparency = 1
            hdr.TextXAlignment = Enum.TextXAlignment.Left
            hdr.Font = Enum.Font.GothamBold
            hdr.TextSize = 12
            hdr.TextColor3 = Color3.fromRGB(238, 242, 248)
            hdr.TextTruncate = Enum.TextTruncate.AtEnd
            hdr.Parent = card

            local skipBtn = Instance.new("TextButton")
            skipBtn.Size = UDim2.fromOffset(64, 20)
            skipBtn.Position = UDim2.new(1, -96, 0, 5)
            skipBtn.BackgroundColor3 = Color3.fromRGB(30, 36, 48)
            skipBtn.BorderSizePixel = 0
            skipBtn.Text = "Đảo kế"
            skipBtn.Font = Enum.Font.GothamMedium
            skipBtn.TextSize = 11
            skipBtn.TextColor3 = Color3.fromRGB(203, 213, 225)
            skipBtn.Parent = card
            local sc = Instance.new("UICorner")
            sc.CornerRadius = UDim.new(0, 5)
            sc.Parent = skipBtn

            local foldBtn = Instance.new("TextButton")
            foldBtn.Size = UDim2.fromOffset(24, 20)
            foldBtn.Position = UDim2.new(1, -28, 0, 5)
            foldBtn.BackgroundColor3 = Color3.fromRGB(30, 36, 48)
            foldBtn.BorderSizePixel = 0
            foldBtn.Text = secretHudCollapsed and "+" or "–"
            foldBtn.Font = Enum.Font.GothamBold
            foldBtn.TextSize = 13
            foldBtn.TextColor3 = Color3.fromRGB(203, 213, 225)
            foldBtn.Parent = card
            local fc = Instance.new("UICorner")
            fc.CornerRadius = UDim.new(0, 5)
            fc.Parent = foldBtn

            local qLbl = Instance.new("TextLabel")
            qLbl.Size = UDim2.new(1, -20, 0, 26)
            qLbl.Position = UDim2.fromOffset(10, 28)
            qLbl.BackgroundTransparency = 1
            qLbl.TextXAlignment = Enum.TextXAlignment.Left
            qLbl.TextYAlignment = Enum.TextYAlignment.Top
            qLbl.Font = Enum.Font.GothamMedium
            qLbl.TextSize = 12
            qLbl.TextColor3 = Color3.fromRGB(96, 165, 250)
            qLbl.TextWrapped = true
            qLbl.Visible = not secretHudCollapsed
            qLbl.Parent = card

            local hLbl = Instance.new("TextLabel")
            hLbl.Size = UDim2.new(1, -20, 0, 36)
            hLbl.Position = UDim2.fromOffset(10, 55)
            hLbl.BackgroundTransparency = 1
            hLbl.TextXAlignment = Enum.TextXAlignment.Left
            hLbl.TextYAlignment = Enum.TextYAlignment.Top
            hLbl.Font = Enum.Font.Gotham
            hLbl.TextSize = 11
            hLbl.TextColor3 = Color3.fromRGB(160, 174, 196)
            hLbl.TextWrapped = true
            hLbl.Visible = not secretHudCollapsed
            hLbl.Parent = card

            trackConnection(skipBtn.Activated:Connect(function()
                if Secret3000.SkipCurrentIsland then
                    Secret3000.SkipCurrentIsland()
                end
            end))

            trackConnection(foldBtn.Activated:Connect(function()
                secretHudCollapsed = not secretHudCollapsed
                foldBtn.Text = secretHudCollapsed and "+" or "–"
                qLbl.Visible = not secretHudCollapsed
                hLbl.Visible = not secretHudCollapsed
                card.Size = UDim2.fromOffset(440, secretHudCollapsed and 30 or 94)
            end))

            secretHudGui = sg
            secretHudCard = card
            secretHudHeaderLbl = hdr
            secretHudQuestLbl = qLbl
            secretHudHowToLbl = hLbl
        end)
    end

    if secretHudHeaderLbl and secretHudHeaderLbl.Parent then
        local lvl = getPlayerLevel()
        local stars = lvl >= 2800 and math.clamp(math.floor((lvl - 2800) / 5), 0, 40) or 0
        secretHudHeaderLbl.Text = string.format("%s [%d/40★ • Lv.%d • +%d] • %s • %s", getSecretModeBadge(), stars, lvl, sessionLevelsGained, activeIslandLabel, getScheduleClockSummary())
    end
    if secretHudQuestLbl and secretHudQuestLbl.Parent then
        secretHudQuestLbl.Text = "Đang làm: " .. activeQuestName .. " — " .. activeStepDetail
    end
    if secretHudHowToLbl and secretHudHowToLbl.Parent then
        secretHudHowToLbl.Text = "Hướng dẫn: " .. activeHowToGuide
    end
end

local function setQuestState(isl, questTitle, stepText, howToText)
    activeIslandLabel = isl and isl.Name or ("Biển " .. tostring(WorldSea))
    activeQuestName = tostring(questTitle or "Đang quét nhiệm vụ")
    activeStepDetail = tostring(stepText or "")
    activeHowToGuide = tostring(howToText or "")
    local lvl = getPlayerLevel()
    local stars = lvl >= 2800 and math.clamp(math.floor((lvl - 2800) / 5), 0, 40) or 0
    lastSecretStatus = string.format("[%d/40★] %s — %s", stars, activeQuestName, activeStepDetail)
    updateLiveQuestHud()
end

-- Tìm NPC ở CẢ workspace.NPCs, ReplicatedStorage.NPCs và Map với SO KHỚP TÊN TUYỆT ĐỐI + KHÓA RANH GIỚI ĐẢO (chống 100% bay nhầm đảo!)
local function findNpcAnywhereSea1(kwList, maxDist, targetIsl)
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local myPos = hrp and hrp.Position or nil
    local lim = maxDist or math.huge
    local islMeta = targetIsl and ISLAND_LIVE_LOOKUP[targetIsl.Id] or nil
    local islAnchor = targetIsl and (getLiveSecretPoint(targetIsl, 1) or targetIsl.Pos) or nil

    local function npcMatchesAndInsideIsland(npcName, npcPos)
        if not matchesExactEntityList(npcName, kwList) then
            return false
        end
        if islMeta and not posPassesIslandFilter(npcPos, islMeta) then
            return false
        end
        if islAnchor and (npcPos - islAnchor).Magnitude > 1580 then
            return false
        end
        return true
    end

    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        local bestNpc, bestPart, bestD = nil, nil, lim
        for _, npc in ipairs(npcs:GetChildren()) do
            local p = getPartForInstance(npc)
            if p and npcMatchesAndInsideIsland(npc.Name, p.Position) then
                local d = myPos and (p.Position - myPos).Magnitude or 0
                if d <= bestD then
                    bestD = d
                    bestNpc = npc
                    bestPart = p
                end
            end
        end
        if bestNpc and bestPart then
            return bestNpc, bestPart, bestPart.Position, true
        end
    end

    local repNpcs = ReplicatedStorage:FindFirstChild("NPCs")
    for _, cont in ipairs({repNpcs, ReplicatedStorage}) do
        if cont then
            local bestPart, bestD = nil, math.huge
            for _, child in ipairs(cont:GetChildren()) do
                if child:IsA("Model") then
                    local p = getPartForInstance(child)
                    if p and npcMatchesAndInsideIsland(child.Name, p.Position) then
                        local d = myPos and (p.Position - myPos).Magnitude or 0
                        if (not maxDist or d <= maxDist * 6) and d < bestD then
                            bestD = d
                            bestPart = p
                        end
                    end
                end
            end
            if bestPart then
                return nil, bestPart, bestPart.Position, false
            end
        end
    end

    local map = workspace:FindFirstChild("Map")
    if map then
        for _, folder in ipairs(map:GetChildren()) do
            local fl = string.lower(folder.Name)
            if not isCtxDeniedForIsland(fl, targetIsl) then
                local okP, piv = pcall(function() return folder:IsA("PVInstance") and folder:GetPivot().Position or nil end)
                if (not myPos) or (not okP) or (not piv) or (piv - myPos).Magnitude <= 1800 then
                    for _, desc in ipairs(folder:GetDescendants()) do
                        if desc:IsA("Model") then
                            local p = getPartForInstance(desc)
                            if p and npcMatchesAndInsideIsland(desc.Name, p.Position) and (not myPos or (p.Position - myPos).Magnitude <= lim) then
                                return desc, p, p.Position, true
                            end
                        end
                    end
                end
            end
        end
    end

    return nil, nil, nil, false
end

-- Bay thẳng tới tọa độ thực Update 30 của NPC TRÊN ĐÚNG ĐẢO MỤC TIÊU, chờ NPC stream ra, và mở thoại nhận/trả nhiệm vụ
local function flyAndTalkNpc(isl, kwList, questTitle, stepLabel, howTo, preferredDialogueKw, allowManual)
    if (not allowManual and not isSecret3000Enabled()) or RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return false, "" end
    local npc, part, pos, streamed = findNpcAnywhereSea1(kwList, nil, isl)
    if not pos then return false, "" end

    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        if pos.Y > 4500 and hrp.Position.Y < 3500 and (os.clock() - lastEntranceCallAt) >= 4 then
            lastEntranceCallAt = os.clock()
            safeCommF("requestEntrance", Vector3.new(-7894.618, 5547.142, -380.291))
            task.wait(0.7)
        elseif pos.X > 15000 and hrp.Position.X < 15000 and (os.clock() - lastEntranceCallAt) >= 4 then
            lastEntranceCallAt = os.clock()
            safeCommF("requestEntrance", Vector3.new(61163.852, 11.680, 1819.785))
            task.wait(0.7)
        end
    end

    setQuestState(isl, questTitle, stepLabel, howTo)
    toTarget(CFrame.new(pos + Vector3.new(0, 2.5, 3)))
    stopFarmMovement()

    if not streamed or not npc then
        local tWait = os.clock() + 1.8
        while os.clock() < tWait and (allowManual or isSecret3000Enabled()) and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(0.25)
            npc, part, pos, streamed = findNpcAnywhereSea1(kwList, 300, isl)
            if streamed and npc and part then break end
        end
    end

    if streamed and npc and part then
        local ok, reply = triggerSecretObject({
            Obj = npc:FindFirstChildWhichIsA("ProximityPrompt", true) or npc:FindFirstChildWhichIsA("ClickDetector", true) or npc,
            Owner = npc,
            Part = part,
            Kind = "npc",
            Title = npc.Name,
            Dist = 0,
        }, preferredDialogueKw)
        return ok, reply
    end
    return false, ""
end

Secret3000.AskSecretsMaster = function(silent)
    if WorldSea ~= 1 then
        if not silent then
            notify("⭐ Secrets Master", "Secrets Master ở Middle Town (Biển 1) — hãy về Biển 1 trước!", 5)
        end
        return nil
    end
    lastSecretsMasterCheckAt = os.clock()
    local mtIsl = ISLAND_BY_ID["MiddleTown"]
    local _, reply = flyAndTalkNpc(
        mtIsl,
        {"secrets master", "secret master"},
        "[Nhóm 1 • Secrets Master] Kiểm Tra Boss Thức Tỉnh & Tiến Độ",
        "Đang gặp Secrets Master tại tòa nhà trung tâm Middle Town...",
        "Từ phút :30 mỗi giờ Secrets Master tiết lộ đảo mở Boss Thức Tỉnh (+5 cấp); đủ 39/40 Bí mật sẽ mở The Finale!",
        {"boss", "stirs", "which", "next", "trùm", "thức tỉnh", "secret", "bí mật", "finale", "talk", "nói chuyện"},
        true
    )
    reply = tostring(reply or "")

    local pinned = pinIslandFromText(reply, "SecretsMaster")
    if not silent then
        if pinned then
            notify("⭐ Secrets Master", "Phát hiện Boss/Sự kiện giờ này tại: " .. pinned.Name .. "\nĐã tự khóa làm ưu tiên #1!", 7)
        else
            notify("⭐ Secrets Master", "Đã tới Middle Town & hỏi Secrets Master. Hãy xem khung thoại trên màn hình hoặc bật Auto NV Lv 3000 để tự tuần tra 13 đảo!", 6)
        end
    end
    return pinned, reply
end

-- Quét toàn bộ các bộ phận vật thể giải đố riêng lẻ trên đảo (phân tách từng sợi dây / từng bia đá / từng bức tượng / từng ống nước + Khóa ranh giới Map 3D!)
local function collectIslandPartsByFilter(centerPos, radius, filterFn, filterIsl)
    local found = {}
    local usedPositions = {}
    if not centerPos then return found end
    local filterMeta = filterIsl and ISLAND_LIVE_LOOKUP[filterIsl.Id] or nil
    local filterAnchor = filterIsl and (getLiveSecretPoint(filterIsl, 1) or filterIsl.Pos) or nil

    local function isFolderDenied(fl)
        if not filterMeta or type(filterMeta.FolderDeny) ~= "table" then return false end
        if fl:find("secret", 1, true) or fl:find("event", 1, true) or fl:find("puzzle", 1, true) or fl:find("quest", 1, true) then
            return false
        end
        for _, bad in ipairs(filterMeta.FolderDeny) do
            if fl:find(bad, 1, true) then return true end
        end
        return false
    end

    local function tryAddPart(part, owner)
        if not part or not part:IsA("BasePart") or part.Transparency >= 0.94 then return end
        if staticPropBlacklist[part] or (owner and staticPropBlacklist[owner]) then return end
        if filterMeta and not posPassesIslandFilter(part.Position, filterMeta) then return end
        if filterAnchor and (part.Position - filterAnchor).Magnitude > 1580 then return end
        local d = (part.Position - centerPos).Magnitude
        if d > radius then return end
        if part.Size.Magnitude < 0.5 or part.Size.Magnitude > 220 then return end
        local ctxLow = getObjectContextLow(part)
        if isCtxDeniedForIsland(ctxLow, filterIsl) then return end
        if matchKeywordList(string.lower(part.Name), NON_PUZZLE_ENV_WORDS) then return end
        if not filterFn(part, ctxLow, owner or part) then return end
        for _, prev in ipairs(usedPositions) do
            if (prev - part.Position).Magnitude < 3.4 then return end
        end
        table.insert(usedPositions, part.Position)
        table.insert(found, { Part = part, Owner = owner or part, Ctx = ctxLow, Dist = d })
    end

    local map = workspace:FindFirstChild("Map")
    if map then
        for _, folder in ipairs(map:GetChildren()) do
            local fl = string.lower(folder.Name)
            if not isFolderDenied(fl) then
                local isShared = fl:find("secret", 1, true) or fl:find("event", 1, true) or fl:find("puzzle", 1, true) or fl:find("quest", 1, true)
                local okP, piv = pcall(function() return folder:IsA("PVInstance") and folder:GetPivot().Position or nil end)
                if isShared or (not okP) or (not piv) or (piv - centerPos).Magnitude <= (radius + 650) then
                    for _, desc in ipairs(folder:GetDescendants()) do
                        if desc:IsA("BasePart") then
                            tryAddPart(desc, getPropUnitModel(desc) or desc)
                        end
                    end
                end
            end
        end
    end

    for _, obj in ipairs(workspace:GetChildren()) do
        if obj ~= map and obj ~= workspace:FindFirstChild("Enemies") and obj ~= workspace:FindFirstChild("NPCs")
            and obj ~= Player.Character and obj ~= workspace:FindFirstChild("Effects") and obj ~= workspace:FindFirstChild("_WorldOrigin") then
            if obj:IsA("BasePart") then
                tryAddPart(obj, obj)
            elseif obj:IsA("Model") or obj:IsA("Folder") then
                for _, desc in ipairs(obj:GetDescendants()) do
                    if desc:IsA("BasePart") then
                        tryAddPart(desc, getPropUnitModel(desc) or (obj:IsA("Model") and obj or desc))
                    end
                end
            end
        end
    end

    table.sort(found, function(a, b) return a.Dist < b.Dist end)
    return found
end

-- Dọn sạch quái nhiệm vụ bí mật & ĐỨNG TRỤ ĐỦ GIÂY chờ các đợt kế tiếp (3 đợt Đấu Trường / Slime phân tách / 4 Skeleton Hasan / Phục kích Rương Bong Bóng!)
local function clearSecretMobsWithWaveWait(isl, questTitle, howTo, waitWindowSec, maxTotalSec, anchorPos, scanRad, acceptAnyNonStandardNearAnchor)
    local tStart = os.clock()
    local lastSeenMobAt = tStart
    local killedAny = false
    local rad = scanRad or 700

    if anchorPos then
        toTarget(CFrame.new(anchorPos + Vector3.new(0, 5, 0)))
    end

    while isSecret3000Enabled() and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local now = os.clock()
        if (now - tStart) > (maxTotalSec or 55) then break end

        local targetMob = nil
        local bestD = math.huge
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local ref = anchorPos or (hrp and hrp.Position)
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies and ref then
            for _, mob in ipairs(enemies:GetChildren()) do
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local root = mob:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and root then
                    local d = (root.Position - ref).Magnitude
                    if d <= rad then
                        local isSec = isSecretCombatMob(mob)
                        if not isSec and acceptAnyNonStandardNearAnchor and d <= 180 then
                            local cleanLow = string.lower(normalizeMobName(mob.Name))
                            if not STANDARD_SEA1_MOBS[cleanLow] then
                                isSec = true
                            end
                        end
                        if isSec and d < bestD then
                            bestD = d
                            targetMob = mob
                        end
                    end
                end
            end
        end

        if targetMob then
            lastSeenMobAt = os.clock()
            lastWaveCombatAt = lastSeenMobAt
            killedAny = true
            setQuestState(isl, questTitle, string.format("Đang tiêu diệt: %s [%dm]...", targetMob.Name, math.floor(bestD)), howTo)
            engageTarget(targetMob, targetMob.Name, _G.SelectWeapon, false)
            checkSecretLevelGain(nil)
            task.wait(0.15)
        else
            clearFarmTarget()
            local remain = (waitWindowSec or 6.0) - (now - lastSeenMobAt)
            if remain <= 0 then break end
            if anchorPos and hrp and (hrp.Position - anchorPos).Magnitude > 35 then
                toTarget(CFrame.new(anchorPos + Vector3.new(0, 5, 0)))
            end
            setQuestState(isl, questTitle, string.format("Đang chờ đợt quái xuất hiện (%.1fs)...", math.max(0, remain)), howTo)
            task.wait(0.35)
        end
    end
    clearFarmTarget()
    checkSecretLevelGain(nil)
    return killedAny
end

local function getMyPosOr(fallbackPos)
    local c = Player.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    return (r and r.Position) or fallbackPos
end

-- Lăn thực tế từng nhúm/cục tuyết trên mặt đất gộp chồng đủ 3 cục tại cùng 1 điểm tạo thành Người Tuyết!
local function rollSnowballsIntoSnowman(isl, snowfieldPos)
    local snowCandidates = collectIslandPartsByFilter(snowfieldPos, 950, function(part, ctxLow)
        if part.Size.Magnitude < 1.0 or part.Size.Magnitude > 28 then return false end
        local explicitSnow = ctxLow:find("snowball", 1, true) or ctxLow:find("snow ball", 1, true)
            or ctxLow:find("snowpile", 1, true) or ctxLow:find("snow pile", 1, true)
            or ctxLow:find("snowmound", 1, true) or ctxLow:find("snow mound", 1, true)
            or ctxLow:find("loose snow", 1, true) or ctxLow:find("snowman", 1, true)
        if explicitSnow then return true end
        local isWhiteBall = part:IsA("Part") and part.Shape == Enum.PartType.Ball
            and part.Color.R > 0.82 and part.Color.G > 0.82 and part.Color.B > 0.82
            and (not part.Anchored or part:FindFirstChildOfClass("TouchTransmitter") ~= nil or part:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil)
        return isWhiteBall
    end, isl)

    if #snowCandidates == 0 then
        return false
    end

    local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
        or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
    local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
        or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)

    -- Chọn điểm tập kết dựng Người Tuyết (ưu tiên chân đế Snowman đang ghép dở, hoặc cách nhúm tuyết đầu 12 studs trên mặt đất)
    local stackSpot = nil
    for _, entry in ipairs(snowCandidates) do
        if entry.Ctx:find("snowman", 1, true) then
            stackSpot = entry.Part.Position
            break
        end
    end
    if not stackSpot then
        local firstPos = snowCandidates[1].Part.Position
        local candidateSpot = firstPos + Vector3.new(12, 0, 0)
        local okG, hitG = secretHasSolidGround(candidateSpot)
        stackSpot = (okG and hitG) and Vector3.new(hitG.X, hitG.Y + 1.5, hitG.Z) or firstPos
    end

    local rolledCount = 0
    for _, entry in ipairs(snowCandidates) do
        if rolledCount >= 4 or not isSecret3000Enabled() or RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
        local ballPart = entry.Part
        if ballPart and ballPart.Parent and (not entry.Ctx:find("snowman", 1, true) or #snowCandidates == 1) then
            rolledCount = rolledCount + 1
            setQuestState(
                isl,
                "[Đảo Băng] Lăn Tuyết Ghép Người Tuyết (+5 Cấp)",
                string.format("Đang lăn & đẩy cục tuyết %d/3 về điểm ghép Người Tuyết (%s)...", math.min(rolledCount, 3), ballPart.Name),
                "Đi chạm vào nhúm tuyết để lăn thành cầu tuyết rồi đẩy gộp đủ 3 cục chồng lên nhau tạo thành Người Tuyết -> về báo Villager hoàn thành!"
            )

            local initPos = ballPart.Position
            local initFlat = Vector3.new(stackSpot.X - initPos.X, 0, stackSpot.Z - initPos.Z)
            local initDir = initFlat.Magnitude > 0.5 and initFlat.Unit or Vector3.new(1, 0, 0)
            toTarget(CFrame.new(initPos - initDir * 2.8 + Vector3.new(0, 2.5, 0)))
            -- Tắt bay & tắt Noclip để thân nhân vật đứng hẳn xuống nền tuyết đẩy quả cầu tuyết lăn đi!
            stopFarmMovement()
            setNoclip(false)
            task.wait(0.15)

            local tPushEnd = os.clock() + 6.8
            while os.clock() < tPushEnd and isSecret3000Enabled() and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                if not ballPart or not ballPart.Parent or ballPart.Transparency >= 0.95 then
                    break
                end
                local curBall = ballPart.Position
                local flatVec = Vector3.new(stackSpot.X - curBall.X, 0, stackSpot.Z - curBall.Z)
                local flatDist = flatVec.Magnitude
                if flatDist <= 2.6 and (os.clock() > (tPushEnd - 5.2)) then
                    break
                end

                local pushDir = flatDist > 0.2 and flatVec.Unit or initDir
                local ballRad = math.clamp(math.max(ballPart.Size.X, ballPart.Size.Z) * 0.45, 0.8, 4.5)
                local behindXZ = curBall - pushDir * (ballRad + 1.1)
                local okGround, groundHit = secretHasSolidGround(Vector3.new(behindXZ.X, curBall.Y + 4, behindXZ.Z))
                local standY = (okGround and groundHit) and (groundHit.Y + 3.0) or math.max(curBall.Y + 1.2, 18)
                local standPos = Vector3.new(behindXZ.X, standY, behindXZ.Z)

                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hrp and hum then
                    setNoclip(false)
                    if (hrp.Position - standPos).Magnitude > 6 then
                        hrp.CFrame = CFrame.lookAt(standPos, Vector3.new(stackSpot.X, standY, stackSpot.Z))
                    else
                        local stepForward = hrp.Position + pushDir * 1.35
                        hrp.CFrame = CFrame.lookAt(
                            Vector3.new(stepForward.X, standY, stepForward.Z),
                            Vector3.new(stackSpot.X, standY, stackSpot.Z)
                        )
                    end
                    pcall(function()
                        hum:MoveTo(stackSpot)
                        hum:Move(pushDir, false)
                    end)
                    if type(touchFn) == "function" then
                        pcall(function()
                            touchFn(hrp, ballPart, 0)
                            task.wait(0.04)
                            touchFn(hrp, ballPart, 1)
                        end)
                    end
                    local pr = ballPart:FindFirstChildWhichIsA("ProximityPrompt", true)
                        or (ballPart.Parent and ballPart.Parent:FindFirstChildWhichIsA("ProximityPrompt", true))
                    if pr and pr.Enabled and type(promptFn) == "function" then
                        local oldH = pr.HoldDuration
                        pcall(function() pr.HoldDuration = 0; promptFn(pr); pr.HoldDuration = oldH end)
                    end
                end
                task.wait(0.08)
            end
        end
    end

    local nearAfter = scanNearbySecretObjects(180, isl)
    for _, it in ipairs(nearAfter) do
        if string.lower(it.Title):find("snow", 1, true) and (it.Kind == "prompt" or it.Kind == "click" or it.Kind == "touch") then
            triggerSecretObject(it, nil, true)
        end
    end
    checkSecretLevelGain(nil)
    return rolledCount > 0
end

-- Tự nhận diện chính xác đảo Bí mật Biển 1 mà nhân vật đang đứng dựa theo tọa độ thực Update 30.1.7
local function detectNearestSecretIsland()
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then
        return ISLAND_BY_ID[lockedCurrentMapId or "MiddleTown"] or SECRET_ISLANDS[1]
    end
    local myPos = hrp.Position
    if myPos.X > 15000 then
        return ISLAND_BY_ID["UnderwaterCity"]
    end
    if myPos.Y > 2500 then
        return ISLAND_BY_ID["UpperSkylands"]
    end
    local bestIsl = SECRET_ISLANDS[1]
    local bestDist = math.huge
    for _, isl in ipairs(SECRET_ISLANDS) do
        if isl.Id ~= "UnderwaterCity" and isl.Id ~= "UpperSkylands" then
            local refPos = getLiveSecretPoint(isl, 1) or isl.Pos
            local d = (myPos - refPos).Magnitude
            if isl.Id == "LowerSkylands" and myPos.Y < 260 then
                d = d + 1200
            end
            if d < bestDist then
                bestDist = d
                bestIsl = isl
            end
        end
    end
    return bestIsl
end

-- Quy trình GIẢI TRỌN GÓI TỪ ĐẦU ĐẾN CUỐI cho từng đảo (hỗ trợ doNowOnly = Không Phải Đợi & isMapLocked = Làm Theo Map!)
local islandRoutineCooldownUntil = {}

local function runDedicatedIslandSolver(isl, doNowOnly, isMapLocked)
    if not isl then return false end
    local now = os.clock()
    local routineExp = islandRoutineCooldownUntil[isl.Id]
    if routineExp and now < routineExp then
        return false
    end

    local lvlBefore = getPlayerLevel()
    local centerPos = getLiveSecretPoint(isl, 1) or isl.Pos
    local idleCd = isMapLocked and 22 or 160

    -- 0. MIDDLE TOWN: (A) Mở/Kiểm tra Experienced Captain (8h) + (B) Janus (:00/:30) + (C) Đấm Cây Lấy Bản Đồ 5 Điểm + (D) Cổng THE FINALE (Lv 2995 -> 3000)
    if isl.Id == "MiddleTown" then
        if not QuestLedger.IsDone("MT_Lookout") and (not middleCaptainOpened or (not doNowOnly and (now - (Secret3000._lastCapCheckAt or 0)) >= 900)) then
            QuestLedger.SetActive("MT_Lookout")
            middleCaptainOpened = true
            Secret3000._lastCapCheckAt = now
            local _, capReply = flyAndTalkNpc(
                isl,
                {"experienced captain"},
                "[Nhóm 1 • Mở Màn] Đếm Tàu 8 Tiếng (Experienced Captain)",
                "Đang gặp Experienced Captain chọn mục 2 ('Keep lookout') mở/kiểm tra bộ đếm 8 tiếng...",
                "Nói chuyện Experienced Captain chọn mục Canh Tàu (đã khóa nút Yes đi Sea 2) để bộ đếm 8h chạy ngầm!",
                {"lookout", "keep lookout", "canh", "tàu", "quan sát", "duty", "report", "báo"}
            )
            if QuestLedger.ClassifyNpcReply(capReply) == "done" then
                QuestLedger.MarkDone("MT_Lookout", "Experienced Captain xác nhận đã xong")
            end
        end

        if not QuestLedger.IsDone("MT_Janus") then
            local _, _, janusPos = findNpcAnywhereSea1({"janus"}, nil, isl)
            if janusPos then
                QuestLedger.SetActive("MT_Janus")
                local _, jReply = flyAndTalkNpc(
                    isl, {"janus"},
                    "🚨 [Nhóm 1 • KHẨN CẤP] JANUS ĐANG XUẤT HIỆN!",
                    "Bước 1/3: Đang nói chuyện với Janus trong gara...",
                    "Nói chuyện Janus -> lấy Rear Door Key nhà Robotmega cạnh Aura Editor -> mở cửa sau xem máy tính -> trả Janus!"
                )
                if QuestLedger.ClassifyNpcReply(jReply) == "done" then
                    QuestLedger.MarkDone("MT_Janus", "Janus xác nhận đã xong")
                else
                    for _ = 1, 2 do
                        local nearObjs = scanNearbySecretObjects(550, isl)
                        for _, it in ipairs(nearObjs) do
                            local lt = string.lower(it.Title)
                            if lt:find("key", 1, true) or lt:find("rear", 1, true) or lt:find("door", 1, true) or lt:find("computer", 1, true) or lt:find("pc", 1, true) then
                                setQuestState(isl, "🚨 [Nhóm 1 • JANUS]", "Bước 2/3: Tương tác " .. it.Title, "Lấy chìa khóa & mở cửa sau nhà Robotmega.")
                                triggerSecretObject(it)
                            end
                        end
                    end
                    flyAndTalkNpc(isl, {"janus"}, "🚨 [Nhóm 1 • JANUS]", "Bước 3/3: Quay lại trả nhiệm vụ Janus!", "Trả nhiệm vụ cho Janus nhận +5 cấp!")
                end
            end
        end

        -- (C) Đấm cây rung lấy Bản Đồ Kho Báu & đi nhặt chuỗi 5 điểm kho báu trên Middle Town (16:15 - 17:10)
        if not doNowOnly and not QuestLedger.IsSkippedOrDone("MT_TreasureMap") then
            QuestLedger.SetActive("MT_TreasureMap")
            local mtCenter = getMyPosOr(centerPos)
            local mtTrees = collectIslandPartsByFilter(mtCenter, 850, function(part, ctxLow)
                return (ctxLow:find("tree", 1, true) or ctxLow:find("trunk", 1, true))
                    and (hasLiveBreakableMarker(part, ctxLow) or ctxLow:find("secret", 1, true) or ctxLow:find("map", 1, true) or ctxLow:find("shake", 1, true))
            end, isl)
            for idx, tr in ipairs(mtTrees) do
                if idx > 4 or not isSecret3000Enabled() or QuestLedger.IsDone("MT_TreasureMap") then break end
                setQuestState(isl, "[Middle Town] Võ M1 Đấm Cây Tìm Bản Đồ Kho Báu", string.format("Đang dùng Võ M1 đấm gốc cây %d/%d...", idx, math.min(#mtTrees, 4)), "Đấm gốc cây rung trên đảo trung tâm để rớt Bản Đồ 5 điểm.")
                activatePropWithTool(tr.Part, tr.Owner, "Melee", 2.4, true, false)
            end
            for _ = 1, 6 do
                if not isSecret3000Enabled() or QuestLedger.IsDone("MT_TreasureMap") then break end
                local clueItems = scanNearbySecretObjects(900, isl)
                local triggeredClue = false
                for _, it in ipairs(clueItems) do
                    local lt = string.lower(it.Title)
                    if (it.Kind == "touch" or it.Kind == "prompt" or it.Kind == "click")
                        and (lt:find("map", 1, true) or lt:find("treasure", 1, true) or lt:find("clue", 1, true)
                        or lt:find("spot", 1, true) or lt:find("cart", 1, true) or lt:find("wagon", 1, true)
                        or lt:find("fountain", 1, true) or lt:find("dig", 1, true)) then
                        setQuestState(isl, "[Middle Town] Đi Theo 5 Điểm Bản Đồ Kho Báu (+5 Cấp)", "Đang nhặt điểm bản đồ: " .. it.Title, "Lần lượt đi đủ 5 điểm kho báu trên Middle Town tới đối diện Captain.")
                        triggerSecretObject(it)
                        triggeredClue = true
                        break
                    end
                end
                if not triggeredClue then break end
                task.wait(0.25)
            end
        end

        -- (D) BÍ MẬT THỨ 40 — THE FINALE (Khi đã đạt Cấp >= 2995 / 39 Sao): Gặp Secrets Master & Kích hoạt Cổng Dịch Chuyển 13 Đảo lên MAX 3000!
        if getPlayerLevel() >= 2995 and not QuestLedger.IsDone("MT_Finale") then
            QuestLedger.SetActive("MT_Finale")
            flyAndTalkNpc(
                isl, {"secrets master", "secret master"},
                "🏆 [BÍ MẬT 40 • THE FINALE] Mở Khóa Cấp 3000 Tối Đa!",
                "Bước 1/2: Đang gặp Secrets Master kích hoạt chặng cuối The Finale...",
                "Đạt đủ 39/40 Bí mật (Lv.2995) -> gặp Secrets Master & kích hoạt Cổng Dịch Chuyển 13 Đảo trung tâm nhận +5 cấp cuối lên 3000!",
                {"finale", "secret", "bí mật", "complete", "hoàn thành", "portal", "teleporter", "yes", "có", "talk", "nói chuyện"}
            )
            local portalItems = scanNearbySecretObjects(700, isl)
            local portalNodes = {}
            for _, it in ipairs(portalItems) do
                local lt = string.lower(it.Title)
                if (it.Kind == "click" or it.Kind == "prompt")
                    and (lt:find("portal", 1, true) or lt:find("teleport", 1, true) or lt:find("finale", 1, true)
                    or lt:find("pedestal", 1, true) or lt:find("symbol", 1, true) or lt:find("island", 1, true)) then
                    table.insert(portalNodes, it)
                end
            end
            for idx, pNode in ipairs(portalNodes) do
                if not isSecret3000Enabled() or getPlayerLevel() >= 3000 then break end
                setQuestState(isl, "🏆 [BÍ MẬT 40 • THE FINALE] Ấn Thứ Tự Cổng Dịch Chuyển 13 Đảo", string.format("Bước 2/2: Đang kích hoạt nút cổng %d/%d (%s)...", idx, #portalNodes, pNode.Title), "Click đúng thứ tự các đảo trên Cổng Dịch Chuyển trung tâm để đạt Cấp 3000!")
                rotateMultiStepPuzzleItem(pNode, 1)
                task.wait(0.25)
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + (isMapLocked and 22 or 90)
        return doNowOnly or (getPlayerLevel() > lvlBefore)
    end

    -- 1. FROZEN VILLAGE (ĐẢO BĂNG):
    --    (A) Phá băng cho Sư phụ (Ability Teacher): Đã vỡ băng rồi -> khóa vĩnh viễn KHÔNG vào phá lại!
    --    (B) Lăn tuyết làm thành Người Tuyết rồi về báo Villager hoàn thành: Đã xong -> KHÔNG lăn lại!
    if isl.Id == "FrozenVillage" then
        if not QuestLedger.IsSkippedOrDone("FV_TeacherIce") then
            QuestLedger.SetActive("FV_TeacherIce")
            local _, _, tPos = findNpcAnywhereSea1({"ability teacher"}, nil, isl)
            local cavePos = tPos or centerPos
            setQuestState(
                isl,
                "[Đảo Băng • NV 1] Phá Băng Cho Sư Phụ (Đánh Thường M1 • +5 Cấp)",
                "Bước 1/2: Đang bay vào hang Sư phụ (Ability Teacher) kiểm tra tảng băng...",
                "Vào hang dưới chân Đảo Băng -> chỉ dùng ĐÁNH THƯỜNG M1 liên tục cho tới khi tảng băng vỡ tan là xong!"
            )
            toTarget(CFrame.new(cavePos + Vector3.new(0, 2, 3.2)))
            task.wait(0.85)

            local iceScanCenter = tPos or getMyPosOr(centerPos)
            local iceScanRadius = tPos and 85 or 550
            local iceParts = collectIslandPartsByFilter(iceScanCenter, iceScanRadius, function(part, ctxLow)
                if ctxLow:find("villager", 1, true) or ctxLow:find("snowman", 1, true) or ctxLow:find("snowpile", 1, true) or ctxLow:find("snowball", 1, true) then
                    return false
                end
                if ctxLow:find("cursed", 1, true) or ctxLow:find("gem", 1, true) then
                    return false
                end
                local isIceMat = (part.Material == Enum.Material.Ice or part.Material == Enum.Material.Glass or part.Material == Enum.Material.Foil)
                    and part.Transparency > 0.01 and part.Transparency < 0.90
                local isIceWord = ctxLow:find("ice", 1, true) or ctxLow:find("frozen", 1, true)
                    or ctxLow:find("block", 1, true) or ctxLow:find("prison", 1, true) or ctxLow:find("breakable", 1, true)
                local nearCave = tPos and ((part.Position - tPos).Magnitude <= 36) or (part.Position.Y <= (centerPos.Y + 15))
                return nearCave and (isIceWord or (isIceMat and tPos ~= nil)) and part.Size.Magnitude >= 2.8 and part.Size.Magnitude <= 175
            end, isl)

            local streamedTeacher = select(4, findNpcAnywhereSea1({"ability teacher"}, 120, isl))
            if #iceParts == 0 and streamedTeacher then
                -- Đứng ngay sát Ability Teacher mà không còn khối băng nào -> nhiệm vụ này đã hoàn thành từ trước!
                QuestLedger.MarkDone("FV_TeacherIce", "Tảng băng Sư phụ đã được phá từ trước")
            else
                for idx, entry in ipairs(iceParts) do
                    if idx > 3 or not isSecret3000Enabled() or QuestLedger.IsDone("FV_TeacherIce") then break end
                    setQuestState(
                        isl,
                        "[Đảo Băng • NV 1] Phá Băng Cho Sư Phụ (Đánh Thường M1 • +5 Cấp)",
                        string.format("Bước 2/2: Đang ĐÁNH THƯỜNG M1 liên tục cho băng vỡ (%s)...", entry.Part.Name),
                        "Chỉ dùng đòn đánh thường M1 (không dùng kỹ năng tránh văng lệch) đánh liên tục đến khi băng vỡ tan là hoàn thành!"
                    )
                    activatePropWithTool(entry.Part, entry.Owner, "Melee", 24.0, true, false)
                end
                streamedTeacher = select(4, findNpcAnywhereSea1({"ability teacher"}, 120, isl))
                if streamedTeacher and not QuestLedger.IsDone("FV_TeacherIce") then
                    local _, tReply = flyAndTalkNpc(
                        isl, {"ability teacher"},
                        "[Đảo Băng • NV 1] Kiểm Tra Hoàn Thành Tại Sư Phụ",
                        "Đang kiểm tra nhận đủ +5 cấp tại Sư phụ (Ability Teacher)...",
                        "Phá băng cho Sư phụ đánh thường vỡ băng là hoàn thành."
                    )
                    if QuestLedger.ClassifyNpcReply(tReply) == "done" then
                        QuestLedger.MarkDone("FV_TeacherIce", "Ability Teacher xác nhận đã xong")
                    end
                end
            end
        end

        -- (B) LĂN TUYẾT LÀM THÀNH NGƯỜI TUYẾT RỒI BÁO VILLAGER HOÀN THÀNH!
        local liveFrozenPts = resolveLiveIslandPoints(isl)
        local upperSnowfieldPos = liveFrozenPts[#liveFrozenPts] or liveFrozenPts[2] or centerPos
        if not QuestLedger.IsSkippedOrDone("FV_Snowman") then
            local shouldRunSnowman = not doNowOnly
            if doNowOnly then
                local quickSnow = collectIslandPartsByFilter(getMyPosOr(centerPos), 1150, function(part, ctxLow)
                    return ctxLow:find("snowball", 1, true) or ctxLow:find("snow ball", 1, true)
                        or ctxLow:find("snowpile", 1, true) or ctxLow:find("snow pile", 1, true)
                        or ctxLow:find("snowmound", 1, true) or ctxLow:find("loose snow", 1, true)
                end, isl)
                shouldRunSnowman = (#quickSnow > 0)
                if not shouldRunSnowman then
                    QuestLedger.MarkSessionSkip("FV_Snowman")
                end
            end

            if shouldRunSnowman then
                QuestLedger.SetActive("FV_Snowman")
                local _, vReply = flyAndTalkNpc(
                    isl, {"villager"},
                    "[Đảo Băng • NV 2] Kiểm Tra Nhiệm Vụ Người Tuyết Tại Villager",
                    "Bước 1/3: Đang gặp NPC Villager mở/kiểm tra thoại Bí mật...",
                    "Lên bãi tuyết trên cao tìm các nhúm tuyết -> lăn gộp 3 cục thành Người Tuyết -> về báo Villager hoàn thành!",
                    {"snowman", "người tuyết", "secret", "bí mật", "rumor", "tin đồn", "talk", "nói chuyện", "help", "giúp"}
                )
                local vStatus = QuestLedger.ClassifyNpcReply(vReply)
                if vStatus == "done" or (vStatus == "no_secret" and getPlayerLevel() >= 2800) then
                    QuestLedger.MarkDone("FV_Snowman", "Villager xác nhận đã hoàn thành Người Tuyết")
                elseif not QuestLedger.IsDone("FV_Snowman") then
                    setQuestState(
                        isl,
                        "[Đảo Băng • NV 2] Lăn 3 Cục Tuyết Thành Người Tuyết (+5 Cấp)",
                        "Bước 2/3: Đang lên bãi tuyết trên cao quét tìm các nhúm tuyết để lăn...",
                        "Lăn 3 cục tuyết chồng vào nhau thành Người Tuyết rồi báo Villager!"
                    )
                    toTarget(CFrame.new(upperSnowfieldPos + Vector3.new(0, 4, 0)))
                    task.wait(0.8)

                    local rolledAny = rollSnowballsIntoSnowman(isl, getMyPosOr(upperSnowfieldPos))
                    if rolledAny and not QuestLedger.IsDone("FV_Snowman") then
                        local _, vDoneReply = flyAndTalkNpc(
                            isl, {"villager"},
                            "[Đảo Băng • NV 2] Báo Hoàn Thành Người Tuyết Cho Villager (+5 Cấp)",
                            "Bước 3/3: Đã lăn ghép xong Người Tuyết -> đang về báo Villager hoàn thành!",
                            "Sau khi lăn đủ 3 cục tuyết thành Người Tuyết, nói chuyện với NPC Villager để báo hoàn thành và nhận +5 cấp!",
                            {"snowman", "người tuyết", "complete", "hoàn thành", "report", "báo", "claim", "talk", "nói chuyện", "rumor", "tin đồn", "yes", "có"}
                        )
                        if QuestLedger.ClassifyNpcReply(vDoneReply) == "done" then
                            QuestLedger.MarkDone("FV_Snowman", "Đã trả NV Người Tuyết cho Villager")
                        end
                    end
                end
            end
        end

        -- (C) Nghi thức Boss Yeti phút :00 (bỏ qua nếu đã hạ Awakened Yeti nhận +5 cấp rồi!)
        if not doNowOnly and not QuestLedger.IsDone("FV_Boss") then
            QuestLedger.SetActive("FV_Boss")
            local cursedBlocks = collectIslandPartsByFilter(getMyPosOr(upperSnowfieldPos), 950, function(part, ctxLow)
                return (ctxLow:find("cursed", 1, true) or ctxLow:find("gem", 1, true) or ctxLow:find("green ice", 1, true))
                    and hasLiveBreakableMarker(part, ctxLow)
            end, isl)
            for idx, entry in ipairs(cursedBlocks) do
                if idx > 4 or not isSecret3000Enabled() or QuestLedger.IsDone("FV_Boss") then break end
                setQuestState(isl, "[Đảo Băng • Boss Yeti] Đánh Vỡ Khối Băng Xanh", string.format("Đang đánh thường phá băng xanh %d/%d...", idx, math.min(#cursedBlocks, 4)), "Đánh vỡ 3 khối băng xanh triệu hồi Awakened Yeti.")
                activatePropWithTool(entry.Part, entry.Owner, "Melee", 14.0, true, false)
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 2. PIRATE VILLAGE: Đã chặt dây cối xay gió rồi thì TUYỆT ĐỐI KHÔNG chém lại & KHÔNG chém dây trang trí bến tàu (Ropes/Part)!
    if isl.Id == "PirateVillage" then
        local pCenter = getMyPosOr(centerPos)
        if not QuestLedger.IsSkippedOrDone("PV_Windmill") then
            QuestLedger.SetActive("PV_Windmill")
            local _, pvReply = flyAndTalkNpc(
                isl, {"pirate adventurer"},
                "[Nhóm 2 • Làm Ngay] Đảo Hải Tặc: Sửa Cối Xay Gió (+5 Cấp)",
                "Bước 1/3: Đang gặp Pirate Adventurer kiểm tra nhiệm vụ Cối Xay Gió...",
                "Cầm Kiếm chặt đứt đủ 5 sợi dây buộc quanh cánh quạt cối xay gió giữa làng (nếu đã làm rồi sẽ tự bỏ qua ngay!)."
            )
            local pvStatus = QuestLedger.ClassifyNpcReply(pvReply)
            if pvStatus == "done" or (pvStatus == "no_secret" and getPlayerLevel() >= 2800) then
                QuestLedger.MarkDone("PV_Windmill", "Pirate Adventurer xác nhận đã sửa xong Cối Xay Gió")
            elseif not QuestLedger.IsDone("PV_Windmill") then
                pCenter = getMyPosOr(centerPos)
                -- CHỈ lấy đúng 5 sợi dây buộc TRÊN CÁNH QUẠT CỐI XAY GIÓ (cao hơn mặt đất >= 14 studs hoặc nằm trong thư mục Windmill), LOẠI BỎ 100% dây bến tàu/cầu treo!
                local ropes = collectIslandPartsByFilter(pCenter, 850, function(part, ctxLow)
                    if ctxLow:find("dock", 1, true) or ctxLow:find("bridge", 1, true) or ctxLow:find("boat", 1, true) or ctxLow:find("ship", 1, true) then
                        return false
                    end
                    local inWindmill = ctxLow:find("windmill", 1, true) ~= nil
                    if inWindmill then
                        return ctxLow:find("rope", 1, true) ~= nil or ctxLow:find("tie", 1, true) ~= nil
                            or ctxLow:find("cable", 1, true) ~= nil or ctxLow:find("string", 1, true) ~= nil
                            or hasLiveBreakableMarker(part, ctxLow)
                    end
                    return ctxLow:find("rope", 1, true) ~= nil
                        and part.Position.Y >= (centerPos.Y + 12)
                        and hasLiveBreakableMarker(part, ctxLow)
                end, isl)

                if #ropes == 0 then
                    QuestLedger.MarkSessionSkip("PV_Windmill")
                else
                    local staticRopeFails = 0
                    for idx, entry in ipairs(ropes) do
                        if idx > 6 or staticRopeFails >= 2 or not isSecret3000Enabled() or QuestLedger.IsDone("PV_Windmill") then
                            break
                        end
                        setQuestState(
                            isl,
                            "[Nhóm 2 • Làm Ngay] Đảo Hải Tặc: Chặt 5 Dây Cối Xay Gió (+5 Cấp)",
                            string.format("Bước 2/3: Đang cầm Kiếm chém dây cối xay gió %d/%d (%s)...", idx, math.min(#ropes, 5), entry.Part.Name),
                            "Bay tới từng sợi dây trên cánh quạt cối xay gió và dùng Kiếm chém đứt toàn bộ 5 sợi dây."
                        )
                        local cutOk = activatePropWithTool(entry.Part, entry.Owner, "Sword", 3.0, true, false)
                        if not cutOk then
                            staticRopeFails = staticRopeFails + 1
                        end
                    end
                    if staticRopeFails >= 2 and not QuestLedger.IsDone("PV_Windmill") then
                        QuestLedger.MarkSessionSkip("PV_Windmill")
                    elseif not QuestLedger.IsDone("PV_Windmill") then
                        local _, pvAfter = flyAndTalkNpc(
                            isl, {"pirate adventurer"},
                            "[Nhóm 2 • Làm Ngay] Đảo Hải Tặc: Trả Nhiệm Vụ (+5 Cấp)",
                            "Bước 3/3: Đang báo lại Pirate Adventurer...",
                            "Kiểm tra nhận đủ +5 cấp tại Pirate Adventurer."
                        )
                        if QuestLedger.ClassifyNpcReply(pvAfter) == "done" then
                            QuestLedger.MarkDone("PV_Windmill", "Đã trả NV Cối Xay Gió cho Pirate Adventurer")
                        end
                    end
                end
            end
        end

        if not QuestLedger.IsSkippedOrDone("PV_Tavern") then
            QuestLedger.SetActive("PV_Tavern")
            local killedTavern = clearSecretMobsWithWaveWait(isl, "[Đảo Hải Tặc] Dọn Quái Nhà Đầu Bếp / Quán Rượu", "Dọn sạch Tavern Pirates nếu cửa đang mở sẵn.", doNowOnly and 0.6 or 2.2, doNowOnly and 10 or 25, pCenter, 700, false)
            if killedTavern and not QuestLedger.IsDone("PV_Tavern") then
                flyAndTalkNpc(isl, {"tavern owner", "pirate adventurer"}, "[Đảo Hải Tặc] Trả NV Quán Rượu (+5 Cấp)", "Đang báo lại NPC sau khi dọn sạch Quán Rượu...", "Nhận +5 cấp Quán Rượu.")
            elseif doNowOnly then
                QuestLedger.MarkSessionSkip("PV_Tavern")
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 3. DESERT (SA MẠC):
    --    (A) Phủi sạch bụi đen 8 cục đá: ĐÁNH THƯỜNG M1 xoay đủ mọi mặt & đỉnh vào từng mảng bụi đen trên từng cục đá 1 cho tới khi sạch 100%!
    --    (B) Xuống hầm Kim Tự Tháp cứu Hasan & hạ 4 Skeletons -> Trả Desert Merchant
    --    (C) Đánh 10 cây xương rồng CÓ GAI ĐEN + Ụ ĐẤT NÂU nhiệm vụ (TUYỆT ĐỐI bỏ qua cây xương rồng nhỏ trơn có sẵn đứng sát bên cạnh!)
    if isl.Id == "Desert" then
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        local regAtk = net and (net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack"))
        local regHit = net and (net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit"))
        local touchFn = (type(firetouchinterest) == "function" and firetouchinterest)
            or (getgenv and type(getgenv().firetouchinterest) == "function" and getgenv().firetouchinterest)
        local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
            or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
        local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
            or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)

        local liveDesertPts = resolveLiveIslandPoints(isl)
        local dBase = liveDesertPts[1] or getMyPosOr(centerPos)
        local desertMeta = ISLAND_LIVE_LOOKUP["Desert"]

        -- Bắn đòn ĐÁNH THƯỜNG M1 thuần túy (100% KHÔNG dùng chiêu Z/X/C/V) kết hợp đồng thời LeftClickRemote + Tool:Activate + RegisterHit + Touch Handle/Limb!
        local m1Combo = 1
        local function firePureNormalM1OnUnit(preferredWeapon, aimPart, ownerInst, extraParts)
            if not aimPart or not aimPart.Parent then return end
            equipWeapon(preferredWeapon)
            local ch = Player.Character
            if ch and not (ch:FindFirstChildOfClass("Tool")) then
                equipWeapon(preferredWeapon == "Melee" and "Sword" or "Melee")
                ch = Player.Character
            end
            checkHaki()
            if ch and not ch:FindFirstChild("HasBuso") then
                safeCommF("Buso")
            end

            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            local tool = ch and ch:FindFirstChildOfClass("Tool")
            if tool then
                pcall(function() tool:Activate() end)
                local lcr = tool:FindFirstChild("LeftClickRemote")
                if lcr and lcr:IsA("RemoteEvent") and root then
                    local dVec = aimPart.Position - root.Position
                    local aimUnit = dVec.Magnitude > 0.01 and dVec.Unit or Vector3.new(0, 0, -1)
                    pcall(function() lcr:FireServer(aimUnit, m1Combo) end)
                    m1Combo = (m1Combo % 4) + 1
                end
            end

            if regAtk and regHit then
                local hitList = { { ownerInst or aimPart, aimPart } }
                if type(extraParts) == "table" then
                    for i = 1, math.min(#extraParts, 12) do
                        local ep = extraParts[i]
                        if ep and ep ~= aimPart and ep.Parent then
                            table.insert(hitList, { ownerInst or ep, ep })
                        end
                    end
                end
                pcall(function()
                    regAtk:FireServer(0)
                    regHit:FireServer(aimPart, hitList)
                end)
            end

            if type(touchFn) == "function" and ch and root then
                local hitLimb = (tool and tool:FindFirstChild("Handle"))
                    or ch:FindFirstChild("RightHand")
                    or ch:FindFirstChild("Right Arm")
                    or root
                pcall(function()
                    touchFn(hitLimb, aimPart, 0)
                    if hitLimb ~= root then touchFn(root, aimPart, 0) end
                    touchFn(hitLimb, aimPart, 1)
                    if hitLimb ~= root then touchFn(root, aimPart, 1) end
                end)
            end

            local pr = aimPart:FindFirstChildWhichIsA("ProximityPrompt", true)
                or (ownerInst and ownerInst:FindFirstChildWhichIsA("ProximityPrompt", true))
            if pr and pr.Enabled and type(promptFn) == "function" then
                local oldH = pr.HoldDuration
                pcall(function() pr.HoldDuration = 0; promptFn(pr); pr.HoldDuration = oldH end)
            end
            local cd = aimPart:FindFirstChildWhichIsA("ClickDetector", true)
                or (ownerInst and ownerInst:FindFirstChildWhichIsA("ClickDetector", true))
            if cd and type(clickFn) == "function" then
                pcall(function() clickFn(cd) end)
            end

            pcall(function()
                local cam = workspace.CurrentCamera
                local camCF = cam and cam.CFrame or CFrame.new()
                VirtualUser:Button1Down(Vector2.new(0, 0), camCF)
                task.wait(0.01)
                VirtualUser:Button1Up(Vector2.new(0, 0), camCF)
            end)
            pcall(attack)
            tapWorldPartOnScreen(aimPart)
        end

        -- Bộ quét danh sách toàn bộ BasePart hợp lệ trên đúng đảo Sa Mạc (dùng chung cho cả 8 Cục Đá Bụi Đen & 10 Xương Rồng Có Gai!)
        local function collectAllLiveDesertParts()
            local list = {}
            local map = workspace:FindFirstChild("Map")
            local enemies = workspace:FindFirstChild("Enemies")
            local npcs = workspace:FindFirstChild("NPCs")
            local effects = workspace:FindFirstChild("Effects")
            local origin = workspace:FindFirstChild("_WorldOrigin")

            local function pushIfDesertPart(bp)
                if not bp or not bp:IsA("BasePart") or bp.Transparency >= 0.92 then return end
                local sz = bp.Size.Magnitude
                if sz < 0.18 or sz > 48 then return end
                local pos = bp.Position
                if desertMeta and not posPassesIslandFilter(pos, desertMeta) then return end
                if (pos - dBase).Magnitude > 1580 then return end
                local rl = string.lower(bp.Name)
                if rl == "water" or rl == "ocean" or rl == "sea" or rl == "baseplate" or rl == "terrain" then return end
                table.insert(list, bp)
            end

            if map then
                for _, folder in ipairs(map:GetChildren()) do
                    local fl = string.lower(folder.Name)
                    local denied = false
                    if desertMeta and type(desertMeta.FolderDeny) == "table"
                        and not (fl:find("secret", 1, true) or fl:find("event", 1, true) or fl:find("puzzle", 1, true) or fl:find("quest", 1, true)) then
                        for _, bad in ipairs(desertMeta.FolderDeny) do
                            if fl:find(bad, 1, true) then denied = true; break end
                        end
                    end
                    if not denied then
                        local okP, piv = pcall(function() return folder:IsA("PVInstance") and folder:GetPivot().Position or nil end)
                        if fl:find("desert", 1, true) or fl:find("secret", 1, true) or fl:find("quest", 1, true)
                            or fl:find("event", 1, true) or (not okP) or (not piv) or (piv - dBase).Magnitude <= 1650 then
                            for _, desc in ipairs(folder:GetDescendants()) do
                                if desc:IsA("BasePart") then pushIfDesertPart(desc) end
                            end
                        end
                    end
                end
            end

            for _, obj in ipairs(workspace:GetChildren()) do
                if obj ~= map and obj ~= enemies and obj ~= npcs and obj ~= Player.Character and obj ~= effects and obj ~= origin then
                    if obj:IsA("BasePart") then
                        pushIfDesertPart(obj)
                    elseif obj:IsA("Model") or obj:IsA("Folder") then
                        for _, desc in ipairs(obj:GetDescendants()) do
                            if desc:IsA("BasePart") then pushIfDesertPart(desc) end
                        end
                    end
                end
            end
            return list
        end

        -- =========================================================================
        -- 3A. PHỦI SẠCH HẾT BỤI ĐEN TRÊN 8 CỤC ĐÁ (CLEAN THE RUNES):
        --     Nhận diện chính xác các mảng bụi màu ĐEN (RGB <= 0.26) + tên bụi bám quanh các cục đá nâu trên cát,
        --     xoay 8 góc + quét cả mặt bên lẫn chóp đỉnh đá cho tới khi 0 còn bất kỳ vệt bụi đen nào!
        -- =========================================================================
        local lvlBeforeRunes = getPlayerLevel()
        local cleanedStoneCenters = {}

        local function isDustOverlayName(s)
            return s:find("dust", 1, true) ~= nil or s:find("dirt", 1, true) ~= nil
                or s:find("grime", 1, true) ~= nil or s:find("soot", 1, true) ~= nil
                or s:find("mud", 1, true) ~= nil or s:find("ash", 1, true) ~= nil
                or s:find("stain", 1, true) ~= nil or s:find("filth", 1, true) ~= nil
                or s:find("sandlayer", 1, true) ~= nil or s:find("sandcover", 1, true) ~= nil
                or s:find("cover", 1, true) ~= nil or s:find("layer", 1, true) ~= nil
                or s:find("crust", 1, true) ~= nil or s:find("debris", 1, true) ~= nil
                or s:find("overlay", 1, true) ~= nil or s:find("coat", 1, true) ~= nil
                or s:find("sludge", 1, true) ~= nil or s:find("tar", 1, true) ~= nil
        end

        local function isGreenCactusColor(c)
            return c.G >= 0.16 and c.G > (c.R + 0.04) and c.G > (c.B + 0.02)
        end

        local function isDarkBlackDustColor(c)
            return c.R <= 0.28 and c.G <= 0.28 and c.B <= 0.28
        end

        local function isArchBuildingCtx(ctxLow)
            return ctxLow:find("house", 1, true) ~= nil or ctxLow:find("building", 1, true) ~= nil
                or ctxLow:find("window", 1, true) ~= nil or ctxLow:find("door", 1, true) ~= nil
                or ctxLow:find("roof", 1, true) ~= nil or ctxLow:find("stair", 1, true) ~= nil
                or ctxLow:find("lamp", 1, true) ~= nil or ctxLow:find("lantern", 1, true) ~= nil
                or ctxLow:find("torch", 1, true) ~= nil or ctxLow:find("boat", 1, true) ~= nil
                or ctxLow:find("dock", 1, true) ~= nil or ctxLow:find("skeleton", 1, true) ~= nil
                or ctxLow:find("hasan", 1, true) ~= nil or ctxLow:find("merchant", 1, true) ~= nil
                or ctxLow:find("adventurer", 1, true) ~= nil
        end

        local function collectDirtyDesertStoneUnits()
            local allParts = collectAllLiveDesertParts()
            local greenParts = {}
            local rockCandidates = {}
            local dustCandidates = {}

            for _, bp in ipairs(allParts) do
                local pos = bp.Position
                -- Cả 8 cục đá đều nằm trên mặt cát nổi (Y từ 1.0 tới 75), loại trừ hoàn toàn hầm ngầm Hasan bên dưới (Y < 0)!
                if pos.Y >= 1.0 and pos.Y <= 75 then
                    local c = bp.Color
                    local ctxLow = getObjectContextLow(bp)
                    if isGreenCactusColor(c) or ctxLow:find("cactus", 1, true) or ctxLow:find("prickly", 1, true) then
                        table.insert(greenParts, bp)
                    elseif not isArchBuildingCtx(ctxLow) then
                        local sz = bp.Size.Magnitude
                        local bn = string.lower(bp.Name)
                        local byDustName = isDustOverlayName(bn) or isDustOverlayName(ctxLow)
                        local byBlackColor = isDarkBlackDustColor(c) and sz >= 0.35 and sz <= 22
                        local byExplicitRune = ctxLow:find("monolith", 1, true) ~= nil or ctxLow:find("rune", 1, true) ~= nil
                            or ctxLow:find("obelisk", 1, true) ~= nil or ctxLow:find("tablet", 1, true) ~= nil
                            or ctxLow:find("stele", 1, true) ~= nil or ctxLow:find("hieroglyph", 1, true) ~= nil

                        if byDustName or byBlackColor then
                            table.insert(dustCandidates, { Part = bp, Ctx = ctxLow, ByName = byDustName, ByBlack = byBlackColor })
                        end
                        if not isDarkBlackDustColor(c) and sz >= 3.8 and sz <= 32
                            and math.max(bp.Size.X, bp.Size.Z) <= 18 and bp.Size.Y >= 2.2 and bp.Size.Y <= 18 then
                            table.insert(rockCandidates, { Part = bp, Ctx = ctxLow, Explicit = byExplicitRune })
                        end
                    end
                end
            end

            -- Loại bỏ gai đen của cây xương rồng khỏi danh sách mảng bụi đá (gai xương rồng nằm sát <= 3.6 studs quanh thân xanh xương rồng!)
            local validDustParts = {}
            for _, dc in ipairs(dustCandidates) do
                local dp = dc.Part
                local nearGreenCactus = false
                for _, gp in ipairs(greenParts) do
                    if dp.Size.Magnitude <= 2.4 and (dp.Position - gp.Position).Magnitude <= 3.6 then
                        nearGreenCactus = true
                        break
                    end
                end
                if not nearGreenCactus then
                    if dc.ByName then
                        table.insert(validDustParts, dp)
                    elseif dc.ByBlack then
                        -- Mảng bụi đen hợp lệ phải bám sát (<= 7.2 studs) vào một thân đá nâu/xám trên mặt cát!
                        for _, rc in ipairs(rockCandidates) do
                            local rp = rc.Part
                            local dxz = Vector3.new(dp.Position.X - rp.Position.X, 0, dp.Position.Z - rp.Position.Z).Magnitude
                            if dxz <= 6.8 and math.abs(dp.Position.Y - rp.Position.Y) <= 8.5 then
                                table.insert(validDustParts, dp)
                                break
                            end
                        end
                    end
                end
            end

            -- Xây dựng từng Cục Đá Bẩn (Stone Unit) xoay quanh từng cụm mảng bụi đen còn sót lại!
            local units = {}
            local function findOrCreateUnitForPos(pos)
                for _, u in ipairs(units) do
                    if Vector3.new(pos.X - u.Center.X, 0, pos.Z - u.Center.Z).Magnitude <= 6.8 then
                        return u
                    end
                end
                local u = {
                    Center = pos,
                    CorePart = nil,
                    Model = nil,
                    AllParts = {},
                    DustParts = {},
                }
                table.insert(units, u)
                return u
            end

            for _, dp in ipairs(validDustParts) do
                local u = findOrCreateUnitForPos(dp.Position)
                local seenD = false
                for _, ex in ipairs(u.DustParts) do
                    if ex == dp then seenD = true; break end
                end
                if not seenD then
                    table.insert(u.DustParts, dp)
                    table.insert(u.AllParts, dp)
                end
            end

            -- Gắn thân đá nâu gốc (CorePart) cho từng cụm bụi + thêm các bia cổ ngữ có thuộc tính chưa sạch
            for _, rc in ipairs(rockCandidates) do
                local rp = rc.Part
                local matchedU = nil
                local bestD = 7.0
                for _, u in ipairs(units) do
                    local dxz = Vector3.new(rp.Position.X - u.Center.X, 0, rp.Position.Z - u.Center.Z).Magnitude
                    if dxz <= bestD and math.abs(rp.Position.Y - u.Center.Y) <= 9.0 then
                        bestD = dxz
                        matchedU = u
                    end
                end
                if not matchedU and rc.Explicit then
                    local alreadyDone = false
                    for _, doneP in ipairs(cleanedStoneCenters) do
                        if Vector3.new(rp.Position.X - doneP.X, 0, rp.Position.Z - doneP.Z).Magnitude <= 5.5 then
                            alreadyDone = true
                            break
                        end
                    end
                    if not alreadyDone and hasLiveBreakableMarker(rp, rc.Ctx) then
                        matchedU = findOrCreateUnitForPos(rp.Position)
                    end
                end
                if matchedU then
                    table.insert(matchedU.AllParts, rp)
                    local vol = rp.Size.X * rp.Size.Y * rp.Size.Z
                    local curVol = matchedU.CorePart and (matchedU.CorePart.Size.X * matchedU.CorePart.Size.Y * matchedU.CorePart.Size.Z) or -1
                    if vol > curVol then
                        matchedU.CorePart = rp
                        matchedU.Center = rp.Position
                        local mdl = getPropUnitModel(rp)
                        if mdl then
                            local okE, ext = pcall(function() return mdl:GetExtentsSize() end)
                            if okE and ext and math.max(ext.X, ext.Z) <= 18 then
                                matchedU.Model = mdl
                            end
                        end
                    end
                end
            end

            -- Quét gom bổ sung mọi mảng đen nhỏ còn sót trong bán kính 6.8 studs quanh từng CorePart
            for _, u in ipairs(units) do
                if not u.CorePart then
                    u.CorePart = u.DustParts[1]
                end
                for _, dp in ipairs(validDustParts) do
                    local dxz = Vector3.new(dp.Position.X - u.Center.X, 0, dp.Position.Z - u.Center.Z).Magnitude
                    if dxz <= 6.8 and math.abs(dp.Position.Y - u.Center.Y) <= 8.5 then
                        local seenD = false
                        for _, ex in ipairs(u.DustParts) do
                            if ex == dp then seenD = true; break end
                        end
                        if not seenD then
                            table.insert(u.DustParts, dp)
                            table.insert(u.AllParts, dp)
                        end
                    end
                end
            end

            local myNow = getMyPosOr(dBase)
            table.sort(units, function(a, b)
                return (a.Center - myNow).Magnitude < (b.Center - myNow).Magnitude
            end)
            return units, #rockCandidates
        end

        local function getLiveRemainingDustOnStone(u)
            local rem = {}
            for _, dp in ipairs(u.DustParts) do
                if dp and dp.Parent and dp.Transparency < 0.85 and dp.Size.Magnitude >= 0.22 then
                    local c = dp.Color
                    local byName = isDustOverlayName(string.lower(dp.Name)) or isDustOverlayName(getObjectContextLow(dp))
                    if byName or isDarkBlackDustColor(c) then
                        table.insert(rem, dp)
                    end
                end
            end
            local myP = getMyPosOr(u.Center)
            table.sort(rem, function(a, b)
                return (a.Position - myP).Magnitude < (b.Position - myP).Magnitude
            end)
            return rem
        end

        local totalStonesDusted = 0
        local function dustSingleStoneWithPureM1(u, displayIdx, displayTotal)
            local initRem = getLiveRemainingDustOnStone(u)
            if #u.DustParts > 0 and #initRem == 0 then
                table.insert(cleanedStoneCenters, u.Center)
                return false
            end

            local firstTarget = initRem[1] or u.CorePart
            if not firstTarget or not firstTarget.Parent then return false end

            if (getMyPosOr(firstTarget.Position) - firstTarget.Position).Magnitude > 14 then
                toTarget(CFrame.new(firstTarget.Position + Vector3.new(0, 1.5, 3.0)))
            end

            local core = u.CorePart or firstTarget
            local stoneRad = math.clamp(math.max(core.Size.X, core.Size.Z) * 0.5, 1.8, 4.8)
            local stoneHalfH = math.clamp(core.Size.Y * 0.5, 1.5, 5.5)

            local tStart = os.clock()
            local lastProgressAt = tStart
            local bestDustCount = #initRem
            local orbitStep = 0

            while (os.clock() - tStart) < 38.0 and isSecret3000Enabled() and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                local remDust = getLiveRemainingDustOnStone(u)
                if #u.DustParts > 0 then
                    if #remDust == 0 then
                        -- ĐÃ SẠCH 100% MỌI MẢNG BỤI ĐEN TRÊN CỤC ĐÁ NÀY!
                        setNoclip(false)
                        table.insert(cleanedStoneCenters, u.Center)
                        totalStonesDusted = totalStonesDusted + 1
                        checkSecretLevelGain(nil)
                        return getPlayerLevel() > lvlBeforeRunes
                    end
                    if #remDust < bestDustCount then
                        bestDustCount = #remDust
                        lastProgressAt = os.clock()
                    elseif (os.clock() - lastProgressAt) >= 10.5 then
                        -- Cầu dao an toàn nếu gặp vật thể tĩnh không thể phá
                        break
                    end
                else
                    if (os.clock() - tStart) >= 6.8 then
                        table.insert(cleanedStoneCenters, u.Center)
                        totalStonesDusted = totalStonesDusted + 1
                        break
                    end
                end

                local aimPart = remDust[1] or core
                if not aimPart or not aimPart.Parent then break end

                local stallElapsed = os.clock() - lastProgressAt
                local dustNote = (#remDust > 0) and string.format("còn %d mảng bụi đen", #remDust) or "đang quét sạch bề mặt đá"
                setQuestState(
                    isl,
                    "[Sa Mạc • NV 1] Phủi Sạch Hết Bụi Đen 8 Cục Đá (+5 Cấp)",
                    string.format("Đang đánh thường M1 cục đá %d/%d (%s)...", displayIdx, displayTotal, dustNote),
                    "Đánh thường M1 xoay sát quanh toàn bộ các mặt & đỉnh cục đá cho tới khi 0 còn vệt bụi đen nào mới chuyển sang cục đá kế tiếp!"
                )

                -- Kết hợp 2 chế độ đứng đánh:
                --   1) 1.2s đầu bám trực diện đúng mặt ngoài mảng bụi đen đang nhắm (ở đúng tầm cao thực tế của mảng bụi, KHÔNG ép Y=8!).
                --   2) Nếu mảng bụi là Mesh cong ôm nhiều cạnh/đỉnh đá (như 3 vệt đen trên mặt đá), tự động lượn đủ 8 góc 45° + quét cả thân lẫn đỉnh chóp đá!
                local standPos, lookPos
                local outXZ = Vector3.new(aimPart.Position.X - u.Center.X, 0, aimPart.Position.Z - u.Center.Z)
                if stallElapsed < 1.2 and outXZ.Magnitude > 0.45 then
                    local outDir = outXZ.Unit
                    local pushOut = math.clamp(outXZ.Magnitude + 1.85, stoneRad + 1.0, stoneRad + 2.3)
                    local aimY = math.max(aimPart.Position.Y, 2.5)
                    standPos = Vector3.new(u.Center.X + outDir.X * pushOut, aimY, u.Center.Z + outDir.Z * pushOut)
                    lookPos = Vector3.new(aimPart.Position.X, aimY, aimPart.Position.Z)
                else
                    orbitStep = orbitStep + 1
                    local angIdx = math.floor(orbitStep / 3)
                    local ang = (angIdx % 8) * (math.pi / 4)
                    local tier = (math.floor(angIdx / 8) % 3)
                    -- tier 0: ngang mảng bụi; tier 1: đỉnh chóp cục đá (quét sạch nắp bụi đen trên đỉnh); tier 2: nửa dưới thân đá
                    local targetY = (tier == 1 and (u.Center.Y + stoneHalfH * 0.65))
                        or (tier == 2 and (u.Center.Y - stoneHalfH * 0.25))
                        or aimPart.Position.Y
                    local safeY = math.max(targetY, 2.5)
                    local ringDist = (tier == 1) and (stoneRad * 0.75 + 1.25) or (stoneRad + 1.45)
                    standPos = Vector3.new(
                        u.Center.X + math.cos(ang) * ringDist,
                        safeY,
                        u.Center.Z + math.sin(ang) * ringDist
                    )
                    lookPos = (tier == 1) and Vector3.new(u.Center.X, safeY - 0.35, u.Center.Z) or aimPart.Position
                end

                holdFacingProp(standPos, lookPos)
                local useWep = (stallElapsed >= 5.2 and stallElapsed < 7.8) and "Sword" or "Melee"
                local hitExtras = {}
                for i = 1, math.min(#remDust, 10) do table.insert(hitExtras, remDust[i]) end
                if core then table.insert(hitExtras, core) end
                firePureNormalM1OnUnit(useWep, aimPart, u.Model or core or aimPart, hitExtras)

                if checkSecretLevelGain(nil) then
                    setNoclip(false)
                    table.insert(cleanedStoneCenters, u.Center)
                    totalStonesDusted = totalStonesDusted + 1
                    return true
                end
                task.wait(0.13)
            end

            setNoclip(false)
            checkSecretLevelGain(nil)
            return getPlayerLevel() > lvlBeforeRunes
        end

        -- Quét tối đa 3 vòng quanh Sa Mạc cho tới khi TOÀN BỘ 8 cục đá đều sạch bóng 0 còn mảng bụi đen nào!
        if not QuestLedger.IsSkippedOrDone("DS_Runes") then
            QuestLedger.SetActive("DS_Runes")
            local desertPatrolAnchors = {
                getMyPosOr(dBase),
                liveDesertPts[2] or (dBase + Vector3.new(170, 14, 0)),
                liveDesertPts[3] or (dBase + Vector3.new(-160, 14, 130)),
                dBase + Vector3.new(0, 14, -180),
            }
            local sawStreamedStones = 0
            for pass = 1, 3 do
                if not isSecret3000Enabled() or RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or QuestLedger.IsDone("DS_Runes") then break end
                if getPlayerLevel() > lvlBeforeRunes then break end
                local stoneUnits, rockSeen = collectDirtyDesertStoneUnits()
                sawStreamedStones = math.max(sawStreamedStones, rockSeen or 0)
                if #stoneUnits == 0 and pass <= 2 and sawStreamedStones < 6 then
                    local nextAnchor = desertPatrolAnchors[pass + 1]
                    if nextAnchor then
                        toTarget(CFrame.new(nextAnchor))
                        task.wait(0.45)
                        stoneUnits, rockSeen = collectDirtyDesertStoneUnits()
                        sawStreamedStones = math.max(sawStreamedStones, rockSeen or 0)
                    end
                end
                if #stoneUnits == 0 then
                    -- Đã tải đầy đủ bãi đá trên Sa Mạc mà 0 còn bất kỳ vệt bụi đen nào -> nhiệm vụ 8 cục đá ĐÃ HOÀN THÀNH!
                    if sawStreamedStones >= 6 then
                        QuestLedger.MarkDone("DS_Runes", "Toàn bộ 8 cục đá Sa Mạc đã sạch 100% bụi đen")
                    else
                        QuestLedger.MarkSessionSkip("DS_Runes")
                    end
                    break
                end
                local estTotal = math.max(#cleanedStoneCenters + #stoneUnits, #stoneUnits)
                for _, stoneUnit in ipairs(stoneUnits) do
                    if not isSecret3000Enabled() or RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken or QuestLedger.IsDone("DS_Runes") then break end
                    local idxNow = math.min(#cleanedStoneCenters + 1, math.max(estTotal, 8))
                    local leveledUp = dustSingleStoneWithPureM1(stoneUnit, idxNow, math.max(estTotal, 8))
                    if leveledUp or getPlayerLevel() > lvlBeforeRunes then
                        break
                    end
                end
            end

            if totalStonesDusted > 0 and not QuestLedger.IsDone("DS_Runes") then
                task.wait(0.8)
                if not checkSecretLevelGain(nil) then
                    local _, mReply = flyAndTalkNpc(
                        isl, {"desert merchant", "desert adventurer"},
                        "[Sa Mạc] Kiểm Tra Hoàn Tất Phủi Bụi 8 Cục Đá (+5 Cấp)",
                        "Đã phủi sạch hết bụi đen trên các cục đá, đang kiểm tra nhận thưởng...",
                        "Phủi sạch hết bụi cả 8 cục đá là hoàn thành (+5 cấp)."
                    )
                    if QuestLedger.ClassifyNpcReply(mReply) == "done" then
                        QuestLedger.MarkDone("DS_Runes", "Desert Merchant xác nhận hoàn tất")
                    end
                end
            end
        end

        -- =========================================================================
        -- 3B. GIẢI CỨU HASAN DƯỚI HẦM KIM TỰ THÁP & HẠ 4 SKELETONS (Đã cứu rồi -> KHÔNG xuống hầm lại!)
        -- =========================================================================
        if not QuestLedger.IsSkippedOrDone("DS_Hasan") then
            local _, _, hPos = findNpcAnywhereSea1({"hasan"}, nil, isl)
            if hPos and isSecret3000Enabled() and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken then
                QuestLedger.SetActive("DS_Hasan")
                setQuestState(
                    isl,
                    "[Nhóm 2 • Làm Ngay 2] Sa Mạc: Giải Cứu Hầm Hasan (+5 Cấp)",
                    "Đang xuống hầm Kim Tự Tháp chỗ Hasan kiểm tra 4 Skeletons...",
                    "Xuống hầm ngầm dưới Kim Tự Tháp -> diệt hết 4 Skeletons -> nói chuyện Hasan -> lên báo Desert Merchant."
                )
                toTarget(CFrame.new(hPos + Vector3.new(0, 2.5, 2.5)))
                task.wait(0.8)
                local killedSkel = clearSecretMobsWithWaveWait(
                    isl,
                    "[Nhóm 2 • Làm Ngay 2] Sa Mạc: Hạ 4 Skeletons Cứu Hasan",
                    "Tiêu diệt toàn bộ 4 Skeletons vây quanh Hasan dưới hầm ngầm.",
                    doNowOnly and 2.5 or 3.8, 35, hPos, 220, true
                )
                local _, hReply = flyAndTalkNpc(isl, {"hasan"}, "[Sa Mạc] Nói Chuyện Giải Cứu Hasan", "Đang nói chuyện kiểm tra với Hasan...", "Nói chuyện Hasan rồi quay lên báo Desert Merchant.")
                if killedSkel then
                    local _, mReply = flyAndTalkNpc(isl, {"desert merchant", "desert adventurer"}, "[Sa Mạc] Trả NV Giải Cứu Hasan (+5 Cấp)", "Đang báo lại Desert Merchant nhận +5 cấp...", "Hoàn tất nhiệm vụ Save Hasan.")
                    if QuestLedger.ClassifyNpcReply(mReply) == "done" or QuestLedger.ClassifyNpcReply(hReply) == "done" then
                        QuestLedger.MarkDone("DS_Hasan", "Đã giải cứu Hasan & trả Desert Merchant")
                    end
                elseif QuestLedger.ClassifyNpcReply(hReply) == "done" then
                    QuestLedger.MarkDone("DS_Hasan", "Hasan xác nhận đã được giải cứu từ trước")
                else
                    QuestLedger.MarkSessionSkip("DS_Hasan")
                end
            end
        end

        -- =========================================================================
        -- 3C. ĐÁNH 10 CÂY XƯƠNG RỒNG CÓ GAI ĐEN + Ụ ĐẤT NÂU NHIỆM VỤ (Đã làm xong -> KHÔNG đánh lại!)
        -- =========================================================================
        if not QuestLedger.IsSkippedOrDone("DS_Cactus") and isSecret3000Enabled() and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken then
            QuestLedger.SetActive("DS_Cactus")
            local brokenCactusCenters = {}
            local brokenQuestCactiCount = 0
            local staticStreak = 0

            -- Quét không gian tách riêng từng cây xương rồng (<= 2.9 studs XZ) & chấm điểm GAI ĐEN + Ụ ĐẤT NÂU DƯỚI GỐC!
            local function collectSpikyQuestCactusUnits()
                local allParts = collectAllLiveDesertParts()
                local greenBodies = {}
                local blackSpikes = {}
                local brownMounds = {}

                for _, bp in ipairs(allParts) do
                    if not staticCactusBlacklist[bp] and bp.Position.Y >= 0.5 and bp.Position.Y <= 95 then
                        local c = bp.Color
                        local sz = bp.Size.Magnitude
                        local ctxLow = getObjectContextLow(bp)
                        local isPalmOrTree = ctxLow:find("palm", 1, true) ~= nil or ctxLow:find("leaf", 1, true) ~= nil
                            or ctxLow:find("leaves", 1, true) ~= nil or ctxLow:find("coconut", 1, true) ~= nil
                        local namedCactus = ctxLow:find("cactus", 1, true) ~= nil or ctxLow:find("cacti", 1, true) ~= nil
                            or ctxLow:find("prickly", 1, true) ~= nil

                        if not isPalmOrTree then
                            if isDarkBlackDustColor(c) and sz <= 4.5 then
                                table.insert(blackSpikes, bp)
                            elseif c.R >= 0.18 and c.R <= 0.68 and c.G >= 0.11 and c.G <= 0.48 and c.B <= 0.36
                                and c.R > (c.G + 0.03) and c.G >= (c.B - 0.02)
                                and sz >= 1.5 and sz <= 15 and math.max(bp.Size.X, bp.Size.Z) >= 1.5 then
                                table.insert(brownMounds, bp)
                            end

                            if (isGreenCactusColor(c) or namedCactus) and not isDarkBlackDustColor(c)
                                and sz >= 0.9 and sz <= 26 and bp.Size.Y <= 16 then
                                table.insert(greenBodies, { Part = bp, Ctx = ctxLow, Named = namedCactus })
                            end
                        end
                    end
                end

                -- Tách từng cây xương rồng riêng biệt với bán kính ngang CHẶT <= 2.9 studs (cây nhỏ bên cạnh cách ~4.5 studs sẽ bị tách hẳn ra và loại bỏ!)
                local rawClusters = {}
                for _, gb in ipairs(greenBodies) do
                    local p = gb.Part
                    local pos = p.Position
                    local alreadyDone = false
                    for _, bPos in ipairs(brokenCactusCenters) do
                        if Vector3.new(pos.X - bPos.X, 0, pos.Z - bPos.Z).Magnitude <= 2.6 then
                            alreadyDone = true
                            break
                        end
                    end
                    if not alreadyDone then
                        local uMdl = getPropUnitModel(p)
                        if uMdl then
                            if staticCactusBlacklist[uMdl] then uMdl = nil end
                            if uMdl then
                                local okE, ext = pcall(function() return uMdl:GetExtentsSize() end)
                                if okE and ext and math.max(ext.X, ext.Z) > 7.6 then
                                    uMdl = nil
                                end
                            end
                        end

                        local matched = nil
                        for _, cl in ipairs(rawClusters) do
                            if (uMdl and cl.Model == uMdl)
                                or (Vector3.new(pos.X - cl.Center.X, 0, pos.Z - cl.Center.Z).Magnitude <= 2.9
                                    and math.abs(pos.Y - cl.Center.Y) <= 9.5) then
                                matched = cl
                                break
                            end
                        end
                        if not matched then
                            matched = {
                                Center = pos,
                                Model = uMdl,
                                MainPart = p,
                                MaxVol = p.Size.X * p.Size.Y * p.Size.Z,
                                MinY = pos.Y - p.Size.Y * 0.5,
                                MaxY = pos.Y + p.Size.Y * 0.5,
                                Named = gb.Named,
                                HasSpikyMeta = false,
                                SpikeCount = 0,
                                HasDirtMound = false,
                                Parts = {},
                            }
                            table.insert(rawClusters, matched)
                        end

                        table.insert(matched.Parts, p)
                        if gb.Named then matched.Named = true end
                        local vol = p.Size.X * p.Size.Y * p.Size.Z
                        if isGreenCactusColor(p.Color) and vol > matched.MaxVol then
                            matched.MaxVol = vol
                            matched.MainPart = p
                            matched.Center = Vector3.new(pos.X, matched.Center.Y, pos.Z)
                        end
                        matched.MinY = math.min(matched.MinY, pos.Y - p.Size.Y * 0.5)
                        matched.MaxY = math.max(matched.MaxY, pos.Y + p.Size.Y * 0.5)

                        if gb.Ctx:find("spik", 1, true) or gb.Ctx:find("thorn", 1, true) or gb.Ctx:find("needle", 1, true)
                            or gb.Ctx:find("prickly", 1, true) or gb.Ctx:find("harvest", 1, true) then
                            matched.HasSpikyMeta = true
                        end
                    end
                end

                -- Kiểm định từng cây: CHỈ NHẬN CÂY XƯƠNG RỒNG CÓ GAI ĐEN (SpikeCount >= 1) HOẶC CÓ Ụ ĐẤT NÂU DƯỚI GỐC (HasDirtMound)!
                -- Cây xương rồng nhỏ trơn đứng cạnh bên (0 gai đen, 0 ụ đất nâu, 0 thuộc tính máu) bị LOẠI BỎ 100%!
                local spikyUnits = {}
                for _, cl in ipairs(rawClusters) do
                    for _, sp in ipairs(blackSpikes) do
                        local dxz = Vector3.new(sp.Position.X - cl.Center.X, 0, sp.Position.Z - cl.Center.Z).Magnitude
                        if dxz <= 3.1 and sp.Position.Y >= (cl.MinY - 0.8) and sp.Position.Y <= (cl.MaxY + 1.6) then
                            cl.SpikeCount = cl.SpikeCount + 1
                            table.insert(cl.Parts, sp)
                        end
                    end
                    for _, md in ipairs(brownMounds) do
                        local dxz = Vector3.new(md.Position.X - cl.Center.X, 0, md.Position.Z - cl.Center.Z).Magnitude
                        if dxz <= 2.9 and md.Position.Y >= (cl.MinY - 2.6) and md.Position.Y <= (cl.MinY + 2.5) then
                            cl.HasDirtMound = true
                            table.insert(cl.Parts, md)
                        end
                    end
                    if cl.Model then
                        for _, sub in ipairs(cl.Model:GetDescendants()) do
                            if sub:IsA("BasePart") and sub.Transparency < 0.90 then
                                local seenP = false
                                for _, ep in ipairs(cl.Parts) do
                                    if ep == sub then seenP = true; break end
                                end
                                if not seenP then table.insert(cl.Parts, sub) end
                            end
                            local sl = string.lower(sub.Name)
                            if sl:find("spik", 1, true) or sl:find("thorn", 1, true) or sl:find("needle", 1, true) or sl:find("mound", 1, true) then
                                cl.HasSpikyMeta = true
                            end
                        end
                    end

                    local checkTarget = cl.Model or cl.MainPart
                    local liveMeta = false
                    if checkTarget and checkTarget.Parent then
                        if checkTarget:FindFirstChildOfClass("Humanoid")
                            or checkTarget:FindFirstChildWhichIsA("ProximityPrompt", true)
                            or checkTarget:FindFirstChildWhichIsA("ClickDetector", true) then
                            liveMeta = true
                        end
                        local okA, attrs = pcall(function() return checkTarget:GetAttributes() end)
                        if okA and type(attrs) == "table" then
                            if attrs.Broken == true or attrs.Harvested == true or attrs.Cut == true or attrs.Completed == true then
                                liveMeta = false
                                cl.SpikeCount = 0
                                cl.HasDirtMound = false
                                cl.HasSpikyMeta = false
                            elseif (type(attrs.Health) == "number" and attrs.Health > 0)
                                or (type(attrs.HP) == "number" and attrs.HP > 0)
                                or (type(attrs.Hits) == "number" and attrs.Hits > 0)
                                or attrs.Breakable == true or attrs.Destructible == true then
                                liveMeta = true
                            end
                        end
                    end

                    local isTrueSpikyQuestCactus = (cl.SpikeCount >= 2)
                        or (cl.SpikeCount >= 1 and (cl.HasDirtMound or cl.Named))
                        or (cl.HasDirtMound and (cl.Named or cl.MaxVol >= 10))
                        or (cl.Named and (cl.HasSpikyMeta or liveMeta))

                    if isTrueSpikyQuestCactus and cl.MainPart and not staticCactusBlacklist[cl.Model or cl.MainPart] then
                        table.insert(spikyUnits, cl)
                    end
                end

                local curP = getMyPosOr(dBase)
                table.sort(spikyUnits, function(a, b)
                    return (a.MainPart.Position - curP).Magnitude < (b.MainPart.Position - curP).Magnitude
                end)
                return spikyUnits
            end

            -- Gặp Desert Merchant mở/kích hoạt nhiệm vụ trước khi quét & thu hoạch 10 cây xương rồng có gai
            local initialSpiky = collectSpikyQuestCactusUnits()
            local shouldTalkMerchant = (not doNowOnly) or (#initialSpiky > 0)
            if shouldTalkMerchant then
                local _, cReply = flyAndTalkNpc(
                    isl, {"desert merchant", "desert adventurer"},
                    "[Sa Mạc • NV 3] Nhận NV 10 Xương Rồng Có Gai (Desert Merchant)",
                    "Đang gặp Desert Merchant mở/kiểm tra nhiệm vụ thu hoạch 10 Xương Rồng Có Gai...",
                    "Chỉ đánh cây xương rồng CÓ GAI ĐEN + Ụ ĐẤT NÂU dưới gốc (tuyệt đối bỏ qua cây xương rồng nhỏ trơn đứng cạnh bên)!",
                    {"prickly", "harvest", "cactus", "xương rồng", "petal", "hoa", "secret", "rumor", "help", "giúp", "yes", "có", "talk", "nói chuyện"}
                )
                if QuestLedger.ClassifyNpcReply(cReply) == "done" and QuestLedger.IsDone("DS_Hasan") then
                    QuestLedger.MarkDone("DS_Cactus", "Desert Merchant xác nhận đã xong NV Xương Rồng")
                end
            elseif doNowOnly and #initialSpiky == 0 then
                QuestLedger.MarkSessionSkip("DS_Cactus")
            end

            local function snapshotCactusHealthState(cu)
                local visCount = 0
                local numSum = 0
                for _, bp in ipairs(cu.Parts) do
                    if bp and bp.Parent and bp.Transparency < 0.88 then
                        visCount = visCount + 1
                    end
                end
                local target = cu.Model or cu.MainPart
                if target and target.Parent then
                    local h = target:FindFirstChildOfClass("Humanoid")
                    if h then numSum = numSum + h.Health end
                    for _, ch in ipairs(target:GetChildren()) do
                        if ch:IsA("NumberValue") or ch:IsA("IntValue") then
                            numSum = numSum + ch.Value
                        end
                    end
                    local okA, attrs = pcall(function() return target:GetAttributes() end)
                    if okA and type(attrs) == "table" then
                        if attrs.Broken == true or attrs.Harvested == true or attrs.Cut == true or attrs.Completed == true then
                            return 0, -1, true
                        end
                        for _, v in pairs(attrs) do
                            if type(v) == "number" then numSum = numSum + v end
                        end
                    end
                end
                return visCount, numSum, (visCount == 0)
            end

            local function sweepNearbyCactusPetals(originPos)
                local petals = collectIslandPartsByFilter(originPos, 42, function(part, ctxLow)
                    return ctxLow:find("petal", 1, true) or ctxLow:find("flower", 1, true) or ctxLow:find("loot", 1, true) or ctxLow:find("cactus", 1, true)
                end, isl)
                for _, pe in ipairs(petals) do
                    if pe.Part and pe.Part.Parent and pe.Part.Size.Magnitude <= 6.5 then
                        local ch = Player.Character
                        local root = ch and ch:FindFirstChild("HumanoidRootPart")
                        if root then
                            root.CFrame = CFrame.new(pe.Part.Position + Vector3.new(0, 1.5, 0))
                            if type(touchFn) == "function" then
                                pcall(function()
                                    touchFn(root, pe.Part, 0)
                                    task.wait(0.04)
                                    touchFn(root, pe.Part, 1)
                                end)
                            end
                            local pr = pe.Part:FindFirstChildWhichIsA("ProximityPrompt", true)
                                or (pe.Owner and pe.Owner:FindFirstChildWhichIsA("ProximityPrompt", true))
                            if pr and type(promptFn) == "function" then
                                local oldH = pr.HoldDuration
                                pcall(function() pr.HoldDuration = 0; promptFn(pr); pr.HoldDuration = oldH end)
                            end
                        end
                    end
                end
            end

            local cactusSweepPoints = {
                getMyPosOr(dBase),
                dBase + Vector3.new(210, 16, 170),
                dBase + Vector3.new(-210, 16, 170),
                dBase + Vector3.new(0, 16, -220),
            }
            local maxPasses = (doNowOnly and #initialSpiky == 0) and 1 or 3
            for cPass = 1, (QuestLedger.IsDone("DS_Cactus") and 0 or maxPasses) do
                if staticStreak >= 4 or brokenQuestCactiCount >= 12 or not isSecret3000Enabled() or RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then
                    break
                end
                if cPass > 1 and cactusSweepPoints[cPass] and brokenQuestCactiCount < 10 then
                    toTarget(CFrame.new(cactusSweepPoints[cPass]))
                    task.wait(0.45)
                end
                local cactusUnits = collectSpikyQuestCactusUnits()
                if #cactusUnits == 0 and doNowOnly then
                    break
                end
                for _, cu in ipairs(cactusUnits) do
                    if staticStreak >= 4 or brokenQuestCactiCount >= 12 or not isSecret3000Enabled() or RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then
                        break
                    end
                    local mainP = cu.MainPart
                    if mainP and mainP.Parent and not staticCactusBlacklist[cu.Model or mainP] then
                        local initVis, initNum, alreadyBroken = snapshotCactusHealthState(cu)
                        local initTrans = mainP.Transparency
                        if not alreadyBroken then
                            if (getMyPosOr(mainP.Position) - mainP.Position).Magnitude > 14 then
                                toTarget(CFrame.new(mainP.Position + Vector3.new(0, 1.2, 2.8)))
                            end
                            local tStart = os.clock()
                            local tLimit = tStart + 8.5
                            local confirmedStatic = false
                            local brokeIt = false

                            while os.clock() < tLimit and isSecret3000Enabled() and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                                local curVis, curNum, isBrokenNow = snapshotCactusHealthState(cu)
                                if isBrokenNow or not mainP.Parent or mainP.Transparency >= 0.88 then
                                    brokeIt = true
                                    break
                                end

                                local el = os.clock() - tStart
                                -- Cầu dao 3.2s (sau khi đã thử cả Võ M1 lẫn Kiếm M1): nếu 0 đổi máu/số bộ phận -> khóa riêng cây đó (bán kính hẹp 2.6m không khóa lây cây có gai kế bên!)
                                if el >= 3.2 and curVis >= initVis and math.abs(mainP.Transparency - initTrans) < 0.02 and curNum >= initNum then
                                    confirmedStatic = true
                                    staticCactusBlacklist[mainP] = true
                                    if cu.Model then staticCactusBlacklist[cu.Model] = true end
                                    break
                                end

                                setQuestState(
                                    isl,
                                    "[Sa Mạc • NV 3] Đánh 10 Xương Rồng Có Gai Nhiệm Vụ (+5 Cấp)",
                                    string.format("Đang đánh thường cây xương rồng có gai %d/10 (%d gai đen%s)...", math.min(brokenQuestCactiCount + 1, 10), cu.SpikeCount, cu.HasDirtMound and " + ụ đất nâu" or ""),
                                    "Chỉ nhắm đúng thân chính cây xương rồng CÓ GAI ĐEN + Ụ ĐẤT NÂU (bỏ qua 100% cây nhỏ trơn đứng cạnh bên)!"
                                )

                                local reach = math.clamp(math.min(mainP.Size.X, mainP.Size.Z) * 0.5 + 1.9, 2.0, 4.4)
                                local side = PROP_STAND_OFFSETS[(math.floor(el / 0.75) % 4) + 1]
                                local aimY = math.max(mainP.Position.Y, 2.5)
                                local stand = Vector3.new(
                                    mainP.Position.X + side.X * reach,
                                    aimY,
                                    mainP.Position.Z + side.Z * reach
                                )
                                holdFacingProp(stand, Vector3.new(mainP.Position.X, aimY, mainP.Position.Z))
                                local wepNow = (el < 1.8) and "Melee" or "Sword"
                                firePureNormalM1OnUnit(wepNow, mainP, cu.Model or mainP, cu.Parts)
                                checkSecretLevelGain(nil)
                                task.wait(0.13)
                            end

                            setNoclip(false)
                            if confirmedStatic then
                                staticStreak = staticStreak + 1
                            elseif brokeIt then
                                staticStreak = 0
                                brokenQuestCactiCount = brokenQuestCactiCount + 1
                                table.insert(brokenCactusCenters, cu.Center)
                                sweepNearbyCactusPetals(cu.Center)
                                checkSecretLevelGain(nil)
                            end
                        end
                    end
                end
            end

            if brokenQuestCactiCount > 0 then
                local _, cDoneReply = flyAndTalkNpc(
                    isl, {"desert merchant", "desert adventurer"},
                    "[Sa Mạc] Trả NV 10 Xương Rồng Có Gai (+5 Cấp)",
                    string.format("Đã đánh xong %d cây xương rồng có gai nhiệm vụ, đang báo Desert Merchant...", brokenQuestCactiCount),
                    "Trả nhiệm vụ thu hoạch 10 xương rồng có gai tại Desert Merchant nhận +5 cấp.",
                    {"prickly", "harvest", "cactus", "xương rồng", "petal", "hoa", "complete", "hoàn thành", "yes", "có", "talk", "nói chuyện"}
                )
                if QuestLedger.ClassifyNpcReply(cDoneReply) == "done" then
                    QuestLedger.MarkDone("DS_Cactus", "Đã trả NV 10 Xương Rồng Có Gai")
                end
            elseif doNowOnly and not QuestLedger.IsDone("DS_Cactus") then
                QuestLedger.MarkSessionSkip("DS_Cactus")
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 4. JUNGLE: Tách khóa riêng NV 1 (Zipline) & NV 2 (Khỉ Trộm Kính) — nhiệm vụ nào đã làm xong thì KHÔNG làm lại!
    if isl.Id == "Jungle" then
        local needZip = not QuestLedger.IsSkippedOrDone("JG_Zipline")
        local needMonkey = not QuestLedger.IsSkippedOrDone("JG_MonkeyGlasses")
        local needBoss = (not doNowOnly) and (not QuestLedger.IsDone("JG_Boss"))
        if needZip or needMonkey then
            QuestLedger.SetActive(needZip and "JG_Zipline" or "JG_MonkeyGlasses")
            local _, jgReply = flyAndTalkNpc(isl, {"adventurer"}, "[Nhóm 2 • Làm Ngay] Đảo Khỉ: Nhận NV tại Adventurer", "Bước 1/4: Đang gặp Adventurer...", "1) Nhặt móc dưới đất rồi lên bệ gỗ trên cây nối Zipline. 2) Đấm gốc cây dấu chân khỉ đòi kính.")
            local jgStatus = QuestLedger.ClassifyNpcReply(jgReply)
            if jgStatus == "done" and (not needZip or not needMonkey) then
                if needZip then QuestLedger.MarkDone("JG_Zipline", "Adventurer xác nhận đã xong") end
                if needMonkey then QuestLedger.MarkDone("JG_MonkeyGlasses", "Adventurer xác nhận đã xong") end
                needZip, needMonkey = false, false
            elseif jgStatus == "no_secret" and getPlayerLevel() >= 2800 then
                QuestLedger.MarkDone("JG_Zipline", "Adventurer đã đóng nhánh Bí mật")
                QuestLedger.MarkDone("JG_MonkeyGlasses", "Adventurer đã đóng nhánh Bí mật")
                needZip, needMonkey = false, false
            end
        end

        if needZip or needMonkey or needBoss then
            local touchedZipAny = false
            local touchedMonkeyAny = false
            for zStage = 1, 2 do
                local jItems = scanNearbySecretObjects(950, isl)
                local actedHook = false
                for _, it in ipairs(jItems) do
                    local lt = string.lower(it.Title)
                    if not isCtxDeniedForIsland(lt, isl) then
                        local isZipItem = (it.Kind == "prompt" or it.Kind == "click" or it.Kind == "touch")
                            and (lt:find("hook", 1, true) or lt:find("grapple", 1, true) or lt:find("zipline", 1, true) or lt:find("platform", 1, true))
                        local isGlassLoot = (it.Kind == "prompt" or it.Kind == "click" or it.Kind == "touch")
                            and (lt:find("glass", 1, true) or lt:find("hat", 1, true))
                        if needZip and not QuestLedger.IsDone("JG_Zipline") and isZipItem then
                            QuestLedger.SetActive("JG_Zipline")
                            setQuestState(isl, "[Nhóm 2 • Làm Ngay] Đảo Khỉ: Nối Móc Cáp Zipline", string.format("Chặng %d/2: Đang tương tác %s...", zStage, it.Title), "Lấy móc bên dưới -> leo lên bệ gỗ trên cây ném móc nối cáp về đảo chính.")
                            triggerSecretObject(it)
                            actedHook = true
                            touchedZipAny = true
                        elseif needMonkey and not QuestLedger.IsDone("JG_MonkeyGlasses") and isGlassLoot then
                            QuestLedger.SetActive("JG_MonkeyGlasses")
                            triggerSecretObject(it)
                            touchedMonkeyAny = true
                        elseif zStage == 2 and needMonkey and not QuestLedger.IsDone("JG_MonkeyGlasses")
                            and (lt:find("footprint", 1, true) or lt:find("monkey", 1, true) or lt:find("stolen", 1, true)) then
                            QuestLedger.SetActive("JG_MonkeyGlasses")
                            setQuestState(isl, "[Đảo Khỉ] Đấm Gốc Cây Tìm Khỉ Trộm Kính", "Đang dùng Võ M1 đấm cây nhiệm vụ: " .. it.Title, "Dùng Võ M1 đấm đúng gốc cây có dấu chân khỉ cho khỉ rớt xuống đòi kính.")
                            activatePropWithTool(it.Part, it.Owner, "Melee", 3.2, true, false)
                            touchedMonkeyAny = true
                        elseif zStage == 2 and needBoss and not QuestLedger.IsDone("JG_Boss") and lt:find("banana", 1, true) then
                            QuestLedger.SetActive("JG_Boss")
                            setQuestState(isl, "[Đảo Khỉ • Boss :00] Rung Cây Chuối Gọi Gorilla King", "Đang đấm cây chuối: " .. it.Title, "Rung cây chuối triệu hồi Awakened Gorilla King.")
                            activatePropWithTool(it.Part, it.Owner, "Melee", 3.2, true, false)
                        end
                    end
                end
                if zStage == 1 and actedHook then task.wait(0.35) end
            end

            if needMonkey and not QuestLedger.IsDone("JG_MonkeyGlasses") then
                QuestLedger.SetActive("JG_MonkeyGlasses")
                clearSecretMobsWithWaveWait(isl, "[Đảo Khỉ] Bắt Khỉ Trộm Kính", "Đánh khỉ trộm lấy lại kính/mũ trả ông già.", doNowOnly and 1.6 or 3.0, 20, centerPos, 850, false)
            end
            if (touchedZipAny or touchedMonkeyAny) and (not QuestLedger.IsDone("JG_Zipline") or not QuestLedger.IsDone("JG_MonkeyGlasses")) then
                QuestLedger.SetActive((touchedZipAny and not QuestLedger.IsDone("JG_Zipline")) and "JG_Zipline" or "JG_MonkeyGlasses")
                flyAndTalkNpc(isl, {"adventurer"}, "[Đảo Khỉ] Trả Nhiệm Vụ Adventurer", "Đang trả nhiệm vụ tại Adventurer...", "Nhận thưởng cấp độ bí mật Đảo Khỉ.")
            end
            if needZip and not touchedZipAny then QuestLedger.MarkSessionSkip("JG_Zipline") end
            if needMonkey and not touchedMonkeyAny then QuestLedger.MarkSessionSkip("JG_MonkeyGlasses") end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 5. MARINE FORTRESS: Đã kéo cờ Parlus xong -> KHÔNG làm lại!
    if isl.Id == "MarineFortress" then
        if not QuestLedger.IsSkippedOrDone("MF_Flag") then
            QuestLedger.SetActive("MF_Flag")
            local _, mfReply = flyAndTalkNpc(isl, {"parlus"}, "[Nhóm 2 • Làm Ngay] Tổng Bộ: Gặp Parlus Nhận NV Kéo Cờ", "Bước 1/3: Đang nói chuyện với Parlus...", "Từ chỗ boss đi ra nhìn trái gặp Parlus nhận NV -> nhặt dây -> đứng giữ vòng kéo cờ.")
            local mfStatus = QuestLedger.ClassifyNpcReply(mfReply)
            if mfStatus == "done" then
                QuestLedger.MarkDone("MF_Flag", "Parlus xác nhận đã kéo cờ xong")
            else
                local mItems = scanNearbySecretObjects(1000, isl)
                local actedFlag = false
                for _, it in ipairs(mItems) do
                    local lt = string.lower(it.Title)
                    if lt:find("rope", 1, true) then
                        setQuestState(isl, "[Nhóm 2 • Làm Ngay] Tổng Bộ: Nhặt Dây Căng Cờ", "Bước 2/3: Đang nhặt cuộn dây tại bãi quái bên trái...", "Nhặt dây căng cờ rồi ra cột cờ kéo lên.")
                        triggerSecretObject(it)
                        actedFlag = true
                    end
                end
                mItems = scanNearbySecretObjects(1000, isl)
                for _, it in ipairs(mItems) do
                    local lt = string.lower(it.Title)
                    if lt:find("flag", 1, true) or lt:find("pole", 1, true) then
                        setQuestState(isl, "[Nhóm 2 • Làm Ngay] Tổng Bộ: Giữ Vòng Tròn Kéo Cờ (7s)", "Bước 3/3: Đang đứng giữ trong vòng cột cờ 7 giây để kéo cờ lên hết...", "Phải đứng giữ liên tục trong vòng cột cờ cho tới khi cờ kéo lên đỉnh!")
                        holdInsideZone(it.Part, 7.0)
                        actedFlag = true
                    end
                end
                if actedFlag and not QuestLedger.IsDone("MF_Flag") then
                    local _, mfDone = flyAndTalkNpc(isl, {"parlus"}, "[Tổng Bộ] Trả Nhiệm Vụ Parlus (+5 Cấp)", "Đang báo lại Parlus nhận thưởng...", "Hoàn tất nhiệm vụ Kéo Cờ tại Parlus.")
                    if QuestLedger.ClassifyNpcReply(mfDone) == "done" then
                        QuestLedger.MarkDone("MF_Flag", "Đã trả NV Kéo Cờ cho Parlus")
                    else
                        QuestLedger.MarkSessionSkip("MF_Flag")
                    end
                else
                    QuestLedger.MarkSessionSkip("MF_Flag")
                end
            end
        end

        if not doNowOnly and (not QuestLedger.IsSkippedOrDone("MF_Cannon") or not QuestLedger.IsDone("MF_Boss")) then
            QuestLedger.SetActive(not QuestLedger.IsDone("MF_Cannon") and "MF_Cannon" or "MF_Boss")
            local mItems = scanNearbySecretObjects(1000, isl)
            for _, it in ipairs(mItems) do
                local lt = string.lower(it.Title)
                if lt:find("cannon", 1, true) and (it.Kind == "prompt" or it.Kind == "click") then
                    setQuestState(isl, "[Tổng Bộ] Kích Hoạt Pháo Hải Quân", "Đang tương tác pháo: " .. it.Title, "Dùng pháo bắn tàu địch hoặc bắn vỡ pháo đài Boss.")
                    triggerSecretObject(it)
                end
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 6. PRISON: Khóa riêng NV 1 (3 Tù Nhân Vượt Ngục), NV 2 (Ghế Điện Giám Ngục), NV 3 (Cần Gạt 4 Màu Boss)
    if isl.Id == "Prison" then
        if not QuestLedger.IsSkippedOrDone("PR_Escaped3") then
            QuestLedger.SetActive("PR_Escaped3")
            local _, jkReply = flyAndTalkNpc(
                isl, {"jail keeper"},
                "[Nhóm 2 • Làm Ngay 1] Nhà Tù: Nhận NV Bắt 3 Tù Nhân (Jail Keeper)",
                "Bước 1/4: Đang nói chuyện Jail Keeper kích hoạt nhiệm vụ bắt tù nhân vượt ngục...",
                "Bắt buộc nói chuyện Jail Keeper trước -> đi quanh bờ biển/tường/bãi cỏ hạ 3 Escaped Prisoners -> về trả Jail Keeper."
            )
            local jkStatus = QuestLedger.ClassifyNpcReply(jkReply)
            if jkStatus == "done" or (jkStatus == "no_secret" and getPlayerLevel() >= 2800) then
                QuestLedger.MarkDone("PR_Escaped3", "Jail Keeper xác nhận đã bắt đủ 3 tù nhân")
            else
                local livePts = resolveLiveIslandPoints(isl)
                local killedAnyPrisoner = false
                for idx, pt in ipairs(livePts) do
                    if not isSecret3000Enabled() or QuestLedger.IsDone("PR_Escaped3") then break end
                    setQuestState(isl, "[Nhóm 2 • Làm Ngay 1] Nhà Tù: Truy Bắt 3 Tù Nhân Vượt Ngục", string.format("Bước 2/4: Đang quét khu vực %d/%d quanh Nhà Tù...", idx, #livePts), "Hạ đủ 3 tên vượt ngục (đóng bè bờ biển, phá tường, đào hầm bãi cỏ).")
                    if clearSecretMobsWithWaveWait(isl, "[Nhà Tù] Hạ Tù Nhân Vượt Ngục", "Tiêu diệt đủ 3 Escaped Prisoners quanh đảo.", doNowOnly and 1.8 or 2.5, 25, pt, 750, false) then
                        killedAnyPrisoner = true
                    end
                end
                if killedAnyPrisoner and not QuestLedger.IsDone("PR_Escaped3") then
                    local _, jkDone = flyAndTalkNpc(isl, {"jail keeper"}, "[Nhà Tù] Trả NV Bắt 3 Tù Nhân (+5 Cấp)", "Bước 3/4: Đang quay lại trả nhiệm vụ cho Jail Keeper...", "Nhận +5 cấp từ Jail Keeper.")
                    if QuestLedger.ClassifyNpcReply(jkDone) == "done" then
                        QuestLedger.MarkDone("PR_Escaped3", "Đã trả NV 3 Tù Nhân")
                    end
                else
                    QuestLedger.MarkSessionSkip("PR_Escaped3")
                end
            end
        end

        -- 6B. Chìa khóa + Áo hồng / Ghế điện gọi Megalo Guard / Giám Ngục
        if not QuestLedger.IsSkippedOrDone("PR_WardenChair") then
            QuestLedger.SetActive("PR_WardenChair")
            local pItems = scanNearbySecretObjects(900, isl)
            local triggeredChair = false
            for _, it in ipairs(pItems) do
                local lt = string.lower(it.Title)
                if lt:find("key", 1, true) then
                    setQuestState(isl, "[Nhóm 2 • Làm Ngay 2] Nhà Tù: Nhặt Cell Block Key", "Đang nhặt chìa khóa phòng đặc biệt: " .. it.Title, "Lấy chìa khóa sau lưng chỗ Warden đem lên mở phòng trên.")
                    triggerSecretObject(it)
                end
            end
            pItems = scanNearbySecretObjects(900, isl)
            for _, it in ipairs(pItems) do
                local lt = string.lower(it.Title)
                if lt:find("door", 1, true) or lt:find("office", 1, true) or lt:find("coat", 1, true) or lt:find("chair", 1, true) then
                    setQuestState(isl, "[Nhóm 2 • Làm Ngay 2] Nhà Tù: Kích Hoạt Ghế Điện Giám Ngục", "Đang mở cửa & tương tác Ghế/Áo Giám Ngục: " .. it.Title, "Tương tác ghế để gọi Megalo Guard / Boss Giám Ngục trồi lên!")
                    triggerSecretObject(it)
                    triggeredChair = true
                end
            end
            if triggeredChair then
                local killedGuard = clearSecretMobsWithWaveWait(isl, "[Nhà Tù] Hạ Megalo Guard / Giám Ngục", "Đứng chờ 6s cho Boss Giám Ngục trồi từ dưới lên rồi tiêu diệt!", 6.0, 40, nil, 600, false)
                if killedGuard and not QuestLedger.IsDone("PR_WardenChair") then
                    flyAndTalkNpc(isl, {"jail keeper"}, "[Nhà Tù] Trả NV Giám Ngục (+5 Cấp)", "Đang báo lại Jail Keeper...", "Nhận +5 cấp sao thứ 2 Nhà Tù.")
                end
            end
            if not QuestLedger.IsDone("PR_WardenChair") then
                QuestLedger.MarkSessionSkip("PR_WardenChair")
            end
        end

        -- 6C. Chuỗi 4 Cần gạt màu Boss phút :00
        if not doNowOnly and not QuestLedger.IsDone("PR_Boss") then
            QuestLedger.SetActive("PR_Boss")
            local pItems = scanNearbySecretObjects(600, isl)
            local leversByColor = {}
            for _, it in ipairs(pItems) do
                if it.Kind == "click" or it.Kind == "prompt" then
                    local lt = string.lower(it.Title)
                    if lt:find("lever", 1, true) or lt:find("switch", 1, true) then
                        local c = it.Part and it.Part.Color
                        if lt:find("red", 1, true) or (c and c.R > 0.65 and c.G < 0.35 and c.B < 0.35) then
                            leversByColor.red = leversByColor.red or it
                        elseif lt:find("green", 1, true) or (c and c.G > 0.55 and c.R < 0.40 and c.B < 0.45) then
                            leversByColor.green = leversByColor.green or it
                        elseif lt:find("blue", 1, true) or (c and c.B > 0.55 and c.R < 0.40) then
                            leversByColor.blue = leversByColor.blue or it
                        end
                    end
                end
            end
            if leversByColor.red and leversByColor.blue and leversByColor.green then
                setQuestState(isl, "[Nhóm 1 • Boss Nhà Tù] Gạt Cần Màu (Đỏ -> Xanh -> Xanh Lá -> Xanh)", "Đang gạt đúng thứ tự 4 màu...", "Thứ tự chuẩn: Đỏ -> Xanh dương -> Xanh lá -> Xanh dương.")
                for _, stepColor in ipairs({"red", "blue", "green", "blue"}) do
                    if leversByColor[stepColor] then
                        triggerSecretObject(leversByColor[stepColor], nil, true)
                        task.wait(0.35)
                    end
                end
                clearSecretMobsWithWaveWait(isl, "[Nhà Tù] Hạ Awakened Warden", "Chờ Boss & đám tù nhân xuất hiện sau khi gạt cần.", 6.0, 45, nil, 700, false)
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 7. COLOSSEUM: Khóa riêng NV 1 (Emperor 3 Đợt), NV 2 (4 Bức Tượng), NV 3 (Súng Bắn Dấu Chân Cột)
    if isl.Id == "Colosseum" then
        if not QuestLedger.IsSkippedOrDone("CL_Emperor3Waves") then
            QuestLedger.SetActive("CL_Emperor3Waves")
            local talkedEmp, empReply = flyAndTalkNpc(
                isl, {"colosseum emperor", "emperor"},
                "[Nhóm 2 • Làm Ngay 1] Đấu Trường: Nhận Thử Thách 3 Đợt (Colosseum Emperor)",
                "Bước 1/3: Đang gặp Colosseum Emperor trên khán đài mở thử thách...",
                "Nói chuyện Emperor -> xuống giữa sân trụ đủ 3 đợt đấu sĩ (chờ 14s giữa các đợt, KHÔNG bỏ đi sớm!) -> quay lên trả Emperor."
            )
            local empStatus = QuestLedger.ClassifyNpcReply(empReply)
            if empStatus == "done" then
                QuestLedger.MarkDone("CL_Emperor3Waves", "Colosseum Emperor xác nhận đã hoàn thành")
            elseif talkedEmp then
                local _, _, ePos = findNpcAnywhereSea1({"colosseum emperor", "emperor"}, nil, isl)
                local arenaPos = ePos and (ePos + Vector3.new(35, -38, -55)) or centerPos
                local killedWaves = clearSecretMobsWithWaveWait(
                    isl,
                    "[Nhóm 2 • Làm Ngay 1] Đấu Trường: Dọn Đủ 3 Đợt Đấu Sĩ (+5 Cấp)",
                    "Giữ vị trí trong lòng Đấu Trường, dọn sạch liên tiếp cả 3 đợt quái rồi mới lên trả Emperor!",
                    13.5, 95, arenaPos, 650, false
                )
                if killedWaves and not QuestLedger.IsDone("CL_Emperor3Waves") then
                    local _, empAfter = flyAndTalkNpc(
                        isl, {"colosseum emperor", "emperor"},
                        "[Nhóm 2 • Làm Ngay 1] Đấu Trường: Trả Thử Thách Cho Emperor (+5 Cấp)",
                        "Bước 3/3: Đã dọn xong các đợt quái -> đang gặp lại Emperor nhận +5 cấp!",
                        "Nói chuyện lại với Colosseum Emperor sau 3 đợt đấu để hoàn thành sao thứ nhất."
                    )
                    if QuestLedger.ClassifyNpcReply(empAfter) == "done" then
                        QuestLedger.MarkDone("CL_Emperor3Waves", "Đã trả NV 3 đợt đấu sĩ cho Emperor")
                    end
                else
                    QuestLedger.MarkSessionSkip("CL_Emperor3Waves")
                end
            else
                QuestLedger.MarkSessionSkip("CL_Emperor3Waves")
            end
        end

        local cCenter = getMyPosOr(centerPos)
        if not QuestLedger.IsSkippedOrDone("CL_Statues4") then
            QuestLedger.SetActive("CL_Statues4")
            local statues = collectIslandPartsByFilter(cCenter, 1100, function(part, ctxLow)
                return ctxLow:find("statue", 1, true)
            end, isl)
            for idx, entry in ipairs(statues) do
                if idx > 6 or not isSecret3000Enabled() or QuestLedger.IsDone("CL_Statues4") then break end
                setQuestState(
                    isl,
                    "[Nhóm 2 • Làm Ngay 2] Đấu Trường: Đánh 4 Bức Tượng Vũ Khí (+5 Cấp)",
                    string.format("Đang xoay đủ 4 hệ vũ khí (1.35s/hệ) đánh bức tượng %d/%d (%s)...", idx, math.min(#statues, 6), entry.Part.Name),
                    "Tượng cầm hệ vũ khí nào thì đánh bằng đúng thể loại đó (giữ đủ 1.35s mỗi hệ Võ -> Kiếm -> Súng -> Trái + chiêu Z cho tượng vô dáng)."
                )
                activatePropWithTool(entry.Part, entry.Owner, "Cycle4", 5.6, true, true)
            end
            if not QuestLedger.IsDone("CL_Statues4") then
                QuestLedger.MarkSessionSkip("CL_Statues4")
            end
        end

        if not doNowOnly and not QuestLedger.IsSkippedOrDone("CL_PillarMark") then
            QuestLedger.SetActive("CL_PillarMark")
            local marks = collectIslandPartsByFilter(cCenter, 1150, function(part, ctxLow)
                return ctxLow:find("mark", 1, true) or ctxLow:find("target", 1, true)
                    or ctxLow:find("bullseye", 1, true) or (ctxLow:find("symbol", 1, true) and part.Position.Y < 45)
            end, isl)
            for idx, mEntry in ipairs(marks) do
                if idx > 4 or not isSecret3000Enabled() or QuestLedger.IsDone("CL_PillarMark") then break end
                setQuestState(isl, "[Nhóm 3 • Chữ Đỏ] Đấu Trường: Dùng Súng Bắn Dấu Chân Cột (+5 Cấp)", string.format("Đang cầm Súng bắn điểm đánh dấu %d/%d...", idx, math.min(#marks, 4)), "Đi vòng dưới chân đảo dùng Súng bắn vào điểm đánh dấu giữa cây cột.")
                activatePropWithTool(mEntry.Part, mEntry.Owner, "Gun", 3.6, true, true)
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 8. MAGMA VILLAGE: Khóa riêng NV 1 (Tổ Lava The Mayor), NV 2 (Hầm Mỏ Đêm), NV 3 (Tinh Thể Boss)
    if isl.Id == "MagmaVillage" then
        local mCenter = getMyPosOr(centerPos)
        if not QuestLedger.IsSkippedOrDone("MG_LavaNest") then
            QuestLedger.SetActive("MG_LavaNest")
            local _, myReply = flyAndTalkNpc(isl, {"the mayor"}, "[Nhóm 2 • Làm Ngay] Núi Lửa: Gặp The Mayor", "Bước 1/3: Đang nói chuyện The Mayor...", "Đập cục/tổ lava ở hồ giữa làng -> dọn sạch Slime mẹ & Slime con -> trả The Mayor.")
            local myStatus = QuestLedger.ClassifyNpcReply(myReply)
            if myStatus == "done" or (myStatus == "no_secret" and getPlayerLevel() >= 2800) then
                QuestLedger.MarkDone("MG_LavaNest", "The Mayor xác nhận đã dọn xong Tổ Lava")
            else
                local nests = collectIslandPartsByFilter(mCenter, 1050, function(part, ctxLow)
                    return ctxLow:find("nest", 1, true) or ctxLow:find("lava rock", 1, true) or ctxLow:find("slime", 1, true)
                end, isl)
                for idx, entry in ipairs(nests) do
                    if idx > 5 or not isSecret3000Enabled() or QuestLedger.IsDone("MG_LavaNest") then break end
                    setQuestState(isl, "[Nhóm 2 • Làm Ngay] Núi Lửa: Đập Tổ Lava & Dọn Quái", string.format("Bước 2/3: Đang phá mục tiêu %d/%d (%s)...", idx, math.min(#nests, 5), entry.Part.Name), "Đập tổ lava để gọi Magma Elemental / Evil Slimes rồi diệt sạch.")
                    activatePropWithTool(entry.Part, entry.Owner, "Melee", 3.2, true, true)
                    clearSecretMobsWithWaveWait(isl, "[Núi Lửa] Dọn Magma Elemental & Slime Phân Tách", "Chờ 6.5s sau mỗi con để diệt sạch toàn bộ Slime nhỏ phân tách ra!", 6.5, 45, entry.Part.Position, 500, false)
                end
                local killedSlime = clearSecretMobsWithWaveWait(isl, "[Núi Lửa] Quét Quái Bí Mật Còn Sót", "Dọn sạch Evil Slimes quanh hồ lava.", doNowOnly and 1.5 or 3.0, 20, mCenter, 750, false)
                if (#nests > 0 or killedSlime) and not QuestLedger.IsDone("MG_LavaNest") then
                    local _, myDone = flyAndTalkNpc(isl, {"the mayor"}, "[Núi Lửa] Trả Nhiệm Vụ The Mayor (+5 Cấp)", "Bước 3/3: Đang quay về trả nhiệm vụ cho The Mayor...", "Nhận +5 cấp tại The Mayor.")
                    if QuestLedger.ClassifyNpcReply(myDone) == "done" then
                        QuestLedger.MarkDone("MG_LavaNest", "Đã trả NV Tổ Lava cho The Mayor")
                    end
                end
                if not QuestLedger.IsDone("MG_LavaNest") then
                    QuestLedger.MarkSessionSkip("MG_LavaNest")
                end
            end
        end

        if not doNowOnly and (not QuestLedger.IsSkippedOrDone("MG_NightMine") or not QuestLedger.IsDone("MG_Boss")) then
            QuestLedger.SetActive(not QuestLedger.IsDone("MG_NightMine") and "MG_NightMine" or "MG_Boss")
            local mineProps = collectIslandPartsByFilter(mCenter, 1050, function(part, ctxLow)
                return ctxLow:find("drill", 1, true) or ctxLow:find("geyser", 1, true) or ctxLow:find("crystal", 1, true) or ctxLow:find("ore", 1, true)
            end, isl)
            for idx, entry in ipairs(mineProps) do
                if idx > 6 or not isSecret3000Enabled() then break end
                setQuestState(isl, "[Núi Lửa] Sự Kiện Hầm Mỏ / Tinh Thể Dung Nham", string.format("Đang kích hoạt mục tiêu %d/%d (%s)...", idx, math.min(#mineProps, 6), entry.Part.Name), "Dọn sự kiện hầm mỏ ban đêm & tinh thể dung nham miệng núi lửa.")
                activatePropWithTool(entry.Part, entry.Owner, "Melee", 3.0, true, true)
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 9. UNDERWATER CITY: Khóa riêng NV 1 (Bong Bóng Phòng Ẩn), NV 2 (Xoay Gương), NV 3 (Sò Ngọc Trai Boss)
    if isl.Id == "UnderwaterCity" then
        if not QuestLedger.IsSkippedOrDone("UW_BubbleRoom") then
            QuestLedger.SetActive("UW_BubbleRoom")
            local _, knReply = flyAndTalkNpc(isl, {"king neptune"}, "[Nhóm 2 • Làm Ngay] Dưới Biển: Gặp King Neptune", "Bước 1/4: Đang gặp King Neptune...", "Chui giữ trong bong bóng 4s vào phòng ẩn mở rương dọn quái; tắt vũ khí xoay gương chiếu sáng.")
            local knStatus = QuestLedger.ClassifyNpcReply(knReply)
            if knStatus == "done" or (knStatus == "no_secret" and getPlayerLevel() >= 2800) then
                QuestLedger.MarkDone("UW_BubbleRoom", "King Neptune xác nhận đã hoàn thành")
            else
                local uItems = scanNearbySecretObjects(1200, isl)
                local enteredBubble = false
                for _, it in ipairs(uItems) do
                    local lt = string.lower(it.Title)
                    if lt:find("bubble", 1, true) then
                        enteredBubble = true
                        setQuestState(isl, "[Nhóm 2 • Làm Ngay 1] Dưới Biển: Chui Giữ Trong Bong Bóng (4.2s)", "Bước 2/4: Đang đứng trong bong bóng 4.2 giây chờ dịch chuyển tới phòng bí mật...", "Phải ở yên trong bong bóng vài giây để game dịch chuyển vào hang ẩn!")
                        holdInsideZone(it.Part, 4.2)
                        local caveScan = scanNearbySecretObjects(450, nil)
                        for _, cIt in ipairs(caveScan) do
                            if string.lower(cIt.Title):find("chest", 1, true) or cIt.Kind == "prompt" or cIt.Kind == "click" or cIt.Kind == "touch" then
                                setQuestState(isl, "[Nhóm 2 • Làm Ngay 1] Dưới Biển: Mở Rương Phòng Ẩn", "Bước 3/4: Đang mở rương bí mật gọi Course Guardians...", "Mở rương rồi diệt sạch đợt quái xuất hiện trong hang ẩn.")
                                triggerSecretObject(cIt)
                            end
                        end
                        clearSecretMobsWithWaveWait(isl, "[Dưới Biển] Dọn Course Guardians / Wraiths", "Chờ 5.5s và tiêu diệt toàn bộ quái canh rương trong hang ẩn!", 5.5, 40, nil, 450, true)
                        break
                    end
                end
                if enteredBubble and not QuestLedger.IsDone("UW_BubbleRoom") then
                    local _, knDone = flyAndTalkNpc(isl, {"king neptune"}, "[Dưới Biển] Trả Nhiệm Vụ King Neptune (+5 Cấp)", "Bước 4/4: Đang báo lại King Neptune...", "Nhận thưởng cấp độ bí mật Thành Phố Dưới Biển.")
                    if QuestLedger.ClassifyNpcReply(knDone) == "done" then
                        QuestLedger.MarkDone("UW_BubbleRoom", "Đã trả NV Bong Bóng cho King Neptune")
                    end
                end
                if not QuestLedger.IsDone("UW_BubbleRoom") then
                    QuestLedger.MarkSessionSkip("UW_BubbleRoom")
                end
            end
        end

        if not QuestLedger.IsSkippedOrDone("UW_Mirrors") or (not doNowOnly and not QuestLedger.IsDone("UW_Boss")) then
            local uItems = scanNearbySecretObjects(1200, isl)
            local rotatedMirrorAny = false
            for _, it in ipairs(uItems) do
                local lt = string.lower(it.Title)
                local isMirrorDoNow = lt:find("mirror", 1, true) or lt:find("light", 1, true) or lt:find("crystal", 1, true)
                local isClamBoss = (not doNowOnly) and (not QuestLedger.IsDone("UW_Boss")) and (lt:find("clam", 1, true) or lt:find("shell", 1, true) or lt:find("pearl", 1, true))
                if (it.Kind == "click" or it.Kind == "prompt") and isMirrorDoNow and not QuestLedger.IsSkippedOrDone("UW_Mirrors") then
                    QuestLedger.SetActive("UW_Mirrors")
                    setQuestState(isl, "[Nhóm 2 • Làm Ngay 2] Dưới Biển: Xoay Gương Chiếu Sáng (+5 Cấp)", "Đang cất vũ khí & ấn xoay gương nhiều nấc tới khi thông tia sáng: " .. it.Title, "Tắt vũ khí trên tay rồi xoay từng tấm gương nhiều nấc cho tia sáng chiếu thông tới bức tường.")
                    rotateMultiStepPuzzleItem(it, 4)
                    rotatedMirrorAny = true
                elseif (it.Kind == "click" or it.Kind == "prompt") and isClamBoss then
                    QuestLedger.SetActive("UW_Boss")
                    setQuestState(isl, "[Nhóm 1 • Boss Dưới Biển] Mở Sò Ngọc Trai", "Đang mở nắp sò ngọc trai: " .. it.Title, "Mở các con sò ngọc trai quanh đảo gọi Awakened Fishman Lord.")
                    triggerSecretObject(it)
                end
            end
            if not QuestLedger.IsDone("UW_Mirrors") and (rotatedMirrorAny or doNowOnly) then
                QuestLedger.MarkSessionSkip("UW_Mirrors")
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 10. LOWER SKYLANDS: Khóa riêng NV 1 (Mây Tích Điện Mad Scientist), NV 2 (Mây Vàng), NV 3 (Két Lâu Đài)
    if isl.Id == "LowerSkylands" then
        local sCenter = getMyPosOr(centerPos)
        if not QuestLedger.IsSkippedOrDone("LS_StormBolt") then
            QuestLedger.SetActive("LS_StormBolt")
            local _, msReply = flyAndTalkNpc(isl, {"mad scientist", "sky adventurer"}, "[Nhóm 2 • Làm Ngay] Đảo Trời Thấp: Gặp Mad Scientist", "Bước 1/3: Đang gặp Mad Scientist nhận NV...", "Dùng chiêu Kiếm chém mây xám tích điện lấy Lightning Bolt nộp lại cho Mad Scientist.")
            if QuestLedger.ClassifyNpcReply(msReply) == "done" then
                QuestLedger.MarkDone("LS_StormBolt", "Mad Scientist xác nhận đã nộp Lightning Bolt")
            else
                local clouds = collectIslandPartsByFilter(sCenter, 1500, function(part, ctxLow)
                    if part.Position.Y > 2000 or ctxLow:find("golden cloud", 1, true) then return false end
                    return ctxLow:find("storm", 1, true)
                        or (ctxLow:find("cloud", 1, true) and hasLiveBreakableMarker(part, ctxLow))
                end, isl)
                for idx, entry in ipairs(clouds) do
                    if idx > 5 or not isSecret3000Enabled() or QuestLedger.IsDone("LS_StormBolt") then break end
                    setQuestState(isl, "[Nhóm 2 • Làm Ngay] Đảo Trời Thấp: Chiêu Kiếm Phá Mây Điện", string.format("Bước 2/3: Đang dùng Kiếm + chiêu Z phá đám mây %d/%d...", idx, math.min(#clouds, 5)), "Dùng chiêu Kiếm chém vỡ đám mây tích điện để rớt Lightning Bolt.")
                    activatePropWithTool(entry.Part, entry.Owner, "Sword", 3.5, true, true)
                end
                local sItems = scanNearbySecretObjects(1100, isl)
                local pickedBolt = false
                for _, it in ipairs(sItems) do
                    if string.lower(it.Title):find("bolt", 1, true) then
                        setQuestState(isl, "[Đảo Trời Thấp] Nhặt Lightning Bolt", "Đang nhặt: " .. it.Title, "Nhặt Lightning Bolt nộp lại cho Mad Scientist.")
                        triggerSecretObject(it)
                        pickedBolt = true
                    end
                end
                if (#clouds > 0 or pickedBolt) and not QuestLedger.IsDone("LS_StormBolt") then
                    local _, msDone = flyAndTalkNpc(isl, {"mad scientist"}, "[Đảo Trời Thấp] Nộp Lightning Bolt Cho Mad Scientist (+5 Cấp)", "Bước 3/3: Đang quay về nộp cho Mad Scientist...", "Nộp Lightning Bolt nhận +5 cấp.")
                    if QuestLedger.ClassifyNpcReply(msDone) == "done" then
                        QuestLedger.MarkDone("LS_StormBolt", "Đã nộp Lightning Bolt cho Mad Scientist")
                    end
                end
                if not QuestLedger.IsDone("LS_StormBolt") then
                    QuestLedger.MarkSessionSkip("LS_StormBolt")
                end
            end
        end

        if not doNowOnly and (not QuestLedger.IsDone("LS_GoldenCloud") or not QuestLedger.IsDone("LS_CastleSafe")) then
            QuestLedger.SetActive(not QuestLedger.IsDone("LS_GoldenCloud") and "LS_GoldenCloud" or "LS_CastleSafe")
            local sItems = scanNearbySecretObjects(1100, isl)
            for _, it in ipairs(sItems) do
                local lt = string.lower(it.Title)
                if lt:find("password", 1, true) or lt:find("intel", 1, true) or lt:find("safe", 1, true) or lt:find("chest", 1, true) then
                    QuestLedger.SetActive("LS_CastleSafe")
                    setQuestState(isl, "[Đảo Trời Thấp] Mở Két Lâu Đài / Rương Sự Kiện", "Đang tương tác: " .. it.Title, "Lấy mật khẩu mở két sắt lâu đài.")
                    triggerSecretObject(it)
                end
            end
            clearSecretMobsWithWaveWait(isl, "[Đảo Trời Thấp] Dọn Quái Sự Kiện", "Tiêu diệt bầy quái sự kiện nếu đang xuất hiện.", 2.5, 20, nil, 700, false)
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 11. UPPER SKYLANDS: Khóa riêng NV 1 (Mạch Kim Tự Tháp + Né Sét), NV 2 (Boss Warlord), NV 3 (Boss Thần Sấm)
    if isl.Id == "UpperSkylands" then
        if not QuestLedger.IsSkippedOrDone("US_TempleCircuit") then
            QuestLedger.SetActive("US_TempleCircuit")
            local _, usReply = flyAndTalkNpc(isl, {"mole", "sky quest giver 2"}, "[Nhóm 2 • Làm Ngay] Upper Sky: Nói Chuyện NPC Mở Mạch Đền", "Bước 1/4: Đang gặp NPC trước khi vào Kim Tự Tháp (bắt buộc theo video 13:00)...", "Phải nói chuyện NPC trước -> vào Kim Tự Tháp tắt hết vũ khí xoay vòng tròn -> ra ngoài né sét.")
            local usStatus = QuestLedger.ClassifyNpcReply(usReply)
            if usStatus == "done" or (usStatus == "no_secret" and getPlayerLevel() >= 2800) then
                QuestLedger.MarkDone("US_TempleCircuit", "NPC Upper Sky xác nhận đã xong mạch đền")
            else
                local uItems = scanNearbySecretObjects(1300, isl)
                local rotatedAnyCircuit = false
                for _, it in ipairs(uItems) do
                    local lt = string.lower(it.Title)
                    if (it.Kind == "click" or it.Kind == "prompt") and (lt:find("circuit", 1, true) or lt:find("ring", 1, true) or lt:find("dial", 1, true) or lt:find("temple", 1, true) or lt:find("wire", 1, true)) then
                        setQuestState(isl, "[Nhóm 2 • Làm Ngay] Upper Sky: Tắt Vũ Khí Xoay Mạch Kim Tự Tháp", "Bước 2/4: Đã cất vũ khí -> đang xoay đủ các nấc vòng mạch điện: " .. it.Title, "Tắt hết vũ khí trang bị rồi ấn xoay từng vòng tới khi khớp thành vòng tròn khép kín.")
                        rotateMultiStepPuzzleItem(it, 4)
                        rotatedAnyCircuit = true
                    end
                end
                if rotatedAnyCircuit and not QuestLedger.IsDone("US_TempleCircuit") then
                    local dodgeOrigin = getMyPosOr(centerPos) + Vector3.new(0, 14, 55)
                    local tDodgeEnd = os.clock() + 5.0
                    local stepAng = 0
                    while os.clock() < tDodgeEnd and isSecret3000Enabled() and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                        stepAng = stepAng + 0.85
                        local orbitPos = dodgeOrigin + Vector3.new(math.cos(stepAng) * 28, 4, math.sin(stepAng) * 28)
                        setQuestState(isl, "[Nhóm 2 • Làm Ngay] Upper Sky: Lượn Vòng Né Sét Thần Sấm", string.format("Bước 3/4: Đang cơ động né sét bên ngoài Kim Tự Tháp (%.1fs)...", math.max(0, tDodgeEnd - os.clock())), "Ra ngoài Kim Tự Tháp di chuyển liên tục tránh bị sét đánh trúng để hoàn tất nhiệm vụ!")
                        holdFacingProp(orbitPos, dodgeOrigin)
                        if checkSecretLevelGain(nil) then break end
                        task.wait(0.18)
                    end
                    setNoclip(false)
                    if not QuestLedger.IsDone("US_TempleCircuit") then
                        local _, usDone = flyAndTalkNpc(isl, {"sky quest giver 2", "mole"}, "[Upper Sky] Kiểm Tra & Trả Nhiệm Vụ (+5 Cấp)", "Bước 4/4: Đang báo lại NPC...", "Nhận thưởng cấp độ bí mật Đảo Trời Cao.")
                        if QuestLedger.ClassifyNpcReply(usDone) == "done" then
                            QuestLedger.MarkDone("US_TempleCircuit", "Đã trả NV Mạch Đền Upper Sky")
                        end
                    end
                end
                if not QuestLedger.IsDone("US_TempleCircuit") then
                    QuestLedger.MarkSessionSkip("US_TempleCircuit")
                end
            end
        end

        if not doNowOnly and (not QuestLedger.IsDone("US_BossThunder") or not QuestLedger.IsDone("US_BossWarlord")) then
            local uItems = scanNearbySecretObjects(1300, isl)
            for _, it in ipairs(uItems) do
                local lt = string.lower(it.Title)
                if it.Kind == "breakable" and lt:find("bell", 1, true) and not QuestLedger.IsDone("US_BossThunder") then
                    QuestLedger.SetActive("US_BossThunder")
                    setQuestState(isl, "[Nhóm 1 • Boss Thần Sấm] Rung Chuông Vàng (Melee -> Kiếm -> Súng)", "Đang đánh chuông vàng xoay vòng 3 hệ vũ khí (1.35s/hệ)...", "Rung chuông vàng bằng tổ hợp Melee, Kiếm và Súng.")
                    activatePropWithTool(it.Part, it.Owner, "Cycle3", 4.5, true, false)
                elseif it.Kind == "breakable" and lt:find("cloud", 1, true) and not QuestLedger.IsDone("US_BossWarlord") then
                    QuestLedger.SetActive("US_BossWarlord")
                    setQuestState(isl, "[Nhóm 1 • Boss Bazooka] Phá Mây Đen Quanh Đền", "Đang phá đám mây đen: " .. it.Title, "Phá hủy các đám mây đen gọi Awakened Sky Warlord.")
                    activatePropWithTool(it.Part, it.Owner, "Sword", 3.2, true, true)
                end
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    -- 12. FOUNTAIN CITY (WATER 7): Khóa riêng NV 1 (Sửa Ống Nước + Ghế Thuyền), NV 2 (Nắp Cống Megalo Brute), NV 3 (Dây Điện Boss Cyborg)
    if isl.Id == "FountainCity" then
        local needPipes = not QuestLedger.IsSkippedOrDone("FC_WaterPipes")
        local needSewer = not QuestLedger.IsSkippedOrDone("FC_SewerMegalo")
        if needPipes or needSewer then
            QuestLedger.SetActive(needPipes and "FC_WaterPipes" or "FC_SewerMegalo")
            local _, fcReply = flyAndTalkNpc(isl, {"freezeburg quest giver"}, "[Nhóm 2 • Làm Ngay] Water 7: Gặp NPC Fountain City", "Bước 1/4: Đang gặp NPC mở nhiệm vụ...", "1) Dùng Kiếm sửa các ống nước rò rỉ quanh tháp + ngồi ghế thuyền. 2) Mở nắp cống hạ Megalo Brute.")
            local fcStatus = QuestLedger.ClassifyNpcReply(fcReply)
            if fcStatus == "done" and (not needPipes or not needSewer) then
                if needPipes then QuestLedger.MarkDone("FC_WaterPipes", "NPC Fountain City xác nhận đã xong") end
                if needSewer then QuestLedger.MarkDone("FC_SewerMegalo", "NPC Fountain City xác nhận đã xong") end
                needPipes, needSewer = false, false
            elseif fcStatus == "no_secret" and getPlayerLevel() >= 2800 then
                QuestLedger.MarkDone("FC_WaterPipes", "NPC Fountain City đã đóng nhánh Bí mật")
                QuestLedger.MarkDone("FC_SewerMegalo", "NPC Fountain City đã đóng nhánh Bí mật")
                needPipes, needSewer = false, false
            end
        end

        local fCenter = getMyPosOr(centerPos)
        if needPipes and not QuestLedger.IsDone("FC_WaterPipes") then
            QuestLedger.SetActive("FC_WaterPipes")
            local pipes = collectIslandPartsByFilter(fCenter, 1000, function(part, ctxLow)
                return ctxLow:find("pipe", 1, true) or ctxLow:find("leak", 1, true) or ctxLow:find("burst", 1, true)
            end, isl)
            if #pipes > 0 then
                for idx, entry in ipairs(pipes) do
                    if idx > 10 or not isSecret3000Enabled() or QuestLedger.IsDone("FC_WaterPipes") then break end
                    setQuestState(isl, "[Nhóm 2 • Làm Ngay 1] Water 7: Dùng Kiếm Sửa Ống Nước (+5 Cấp)", string.format("Bước 2/4: Đang dùng Kiếm sửa ống nước %d/%d (%s)...", idx, math.min(#pipes, 10), entry.Part.Name), "Dùng Kiếm/Võ đánh vào tất cả ống nước vỡ quanh tháp cho tới khi chuyển xanh, sau đó ngồi vào ghế lái thuyền cạnh tháp!")
                    activatePropWithTool(entry.Part, entry.Owner, "Sword", 2.8, true, false)
                end
                local seats = collectIslandPartsByFilter(fCenter, 800, function(part, ctxLow)
                    return part:IsA("Seat") or part:IsA("VehicleSeat") or ctxLow:find("seat", 1, true)
                end, isl)
                for idx, sEntry in ipairs(seats) do
                    if idx > 2 or not isSecret3000Enabled() or QuestLedger.IsDone("FC_WaterPipes") then break end
                    setQuestState(isl, "[Nhóm 2 • Làm Ngay 1] Water 7: Ngồi Ghế Thuyền Kích Hoạt Thưởng Ống Nước", "Đang chạm ghế lái thuyền cạnh tháp phun nước...", "Ngồi lên ghế lái chiếc thuyền kẹt cạnh tháp sau khi vá ống nước để nhận +5 cấp!")
                    holdInsideZone(sEntry.Part, 1.8)
                    local ch = Player.Character
                    local hm = ch and ch:FindFirstChildOfClass("Humanoid")
                    if hm and hm.Sit then pcall(function() hm.Sit = false end) end
                end
            end
            if not QuestLedger.IsDone("FC_WaterPipes") then
                QuestLedger.MarkSessionSkip("FC_WaterPipes")
            end
        end

        if needSewer or (not doNowOnly and not QuestLedger.IsDone("FC_BossCyborg")) then
            local fItems = scanNearbySecretObjects(1000, isl)
            local openedSewer = false
            for _, it in ipairs(fItems) do
                local lt = string.lower(it.Title)
                if needSewer and not QuestLedger.IsDone("FC_SewerMegalo")
                    and (lt:find("crane", 1, true) or lt:find("crate", 1, true) or lt:find("manhole", 1, true) or lt:find("hatch", 1, true) or lt:find("sewer", 1, true)) then
                    QuestLedger.SetActive("FC_SewerMegalo")
                    setQuestState(isl, "[Nhóm 2 • Làm Ngay 2] Water 7: Mở Nắp Cống Ngầm", "Bước 3/4: Đang mở nắp cống: " .. it.Title, "Mở nắp cống -> xuống cống phá vách ngăn & diệt Boss Megalo Brute.")
                    triggerSecretObject(it)
                    openedSewer = true
                elseif (not doNowOnly) and (not QuestLedger.IsDone("FC_BossCyborg")) and (lt:find("wire", 1, true) or lt:find("cable", 1, true)) then
                    QuestLedger.SetActive("FC_BossCyborg")
                    setQuestState(isl, "[Nhóm 1 • Boss Cyborg] Water 7: Dùng Melee Đấm Dây Điện", "Đang dùng Võ M1 đấm dây điện dưới đất: " .. it.Title, "Lại gần dây điện phóng tia lửa dưới đất dùng Melee đấm sửa điện gọi Awakened Cyborg.")
                    activatePropWithTool(it.Part, it.Owner, "Melee", 2.8, true, false)
                end
            end
            if openedSewer and not QuestLedger.IsDone("FC_SewerMegalo") then
                QuestLedger.SetActive("FC_SewerMegalo")
                clearSecretMobsWithWaveWait(isl, "[Water 7] Dọn Quái Cống & Boss Megalo Brute (+5 Cấp)", "Tiêu diệt sạch đám quái & Megalo Brute dưới cống ngầm.", doNowOnly and 2.0 or 5.5, doNowOnly and 22 or 45, nil, 700, false)
                if not QuestLedger.IsDone("FC_SewerMegalo") then
                    flyAndTalkNpc(isl, {"freezeburg quest giver"}, "[Water 7] Trả Nhiệm Vụ Fountain City", "Bước 4/4: Đang báo lại NPC...", "Kiểm tra nhận thưởng cấp độ bí mật Water 7.")
                end
            end
            if needSewer and not QuestLedger.IsDone("FC_SewerMegalo") then
                QuestLedger.MarkSessionSkip("FC_SewerMegalo")
            end
        end

        QuestLedger.SetActive(nil)
        islandRoutineCooldownUntil[isl.Id] = os.clock() + ((getPlayerLevel() > lvlBefore) and 5 or idleCd)
        return true
    end

    return false
end

local BOSS_HUNT_IDS = {
    "MiddleTown", "Jungle", "PirateVillage", "FrozenVillage", "MarineFortress",
    "Prison", "MagmaVillage", "UnderwaterCity", "UpperSkylands", "FountainCity",
}

local function getActiveRouteList()
    if _G.AutoSecret3000DoNow then
        return DO_NOW_SWEEP_IDS
    end
    local strat = tostring(_G.Secret3000Strategy or "")
    if strat == STRATEGY_OPTIONS[2] then
        return NOOP_DO_NOW_IDS
    elseif strat == STRATEGY_OPTIONS[3] then
        return BOSS_HUNT_IDS
    elseif strat == STRATEGY_OPTIONS[4] then
        return NOOP_EVENT_IDS
    end
    return OPTIMAL_PATROL_IDS
end

local function getNextDoNowSweepIsland()
    refreshMaxedSecretIslands()
    for idx, id in ipairs(DO_NOW_SWEEP_IDS) do
        local allDoNowDone = (id ~= "MiddleTown") and QuestLedger.AreAllDoNowDone(id)
        if allDoNowDone then
            doNowSweepDone[id] = true
        end
        if not doNowSweepDone[id] and not (id ~= "MiddleTown" and maxedSecretIslands[id] == true) then
            patrolIslandIdx = idx
            return ISLAND_BY_ID[id], idx, #DO_NOW_SWEEP_IDS
        end
    end
    return nil, #DO_NOW_SWEEP_IDS, #DO_NOW_SWEEP_IDS
end

local function resolveTargetMapForMapMode()
    if oneShotMapIslandId and ISLAND_BY_ID[oneShotMapIslandId] then
        return ISLAND_BY_ID[oneShotMapIslandId]
    end
    local sel = tostring(_G.SelectedSecretIsland or "")
    if ISLAND_BY_NAME[sel] then
        lockedCurrentMapId = ISLAND_BY_NAME[sel].Id
        return ISLAND_BY_NAME[sel]
    end
    -- Chế độ "Map Đang Đứng Hiện Tại" (hoặc để Auto khi bật "Auto Làm NV Theo Map")
    if WorldSea == 1 then
        local detected = detectNearestSecretIsland()
        if not lockedCurrentMapId or not ISLAND_BY_ID[lockedCurrentMapId] then
            lockedCurrentMapId = detected and detected.Id or "MiddleTown"
        elseif sel == CURRENT_MAP_LABEL and detected and detected.Id ~= lockedCurrentMapId then
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local oldRef = getLiveSecretPoint(ISLAND_BY_ID[lockedCurrentMapId], 1)
            if hrp and oldRef and (hrp.Position - oldRef).Magnitude > 1700 then
                lockedCurrentMapId = detected.Id
                islandRoutineCooldownUntil[detected.Id] = nil
            end
        end
    end
    return ISLAND_BY_ID[lockedCurrentMapId or "MiddleTown"] or SECRET_ISLANDS[1]
end

local function getCurrentOptimalIsland()
    -- Khi đã đạt Cấp >= 2995 (39/40 Bí mật): ưu tiên tuyệt đối về Middle Town mở khóa Bí mật thứ 40 (THE FINALE -> Lv.3000)!
    if getPlayerLevel() >= 2995 and not _G.AutoSecret3000ByMap and not _G.AutoSecret3000DoNow then
        return ISLAND_BY_ID["MiddleTown"]
    end
    if _G.AutoSecret3000DoNow then
        local nextNow = getNextDoNowSweepIsland()
        if nextNow then return nextNow end
    end
    refreshMaxedSecretIslands()
    local now = os.clock()
    local route = getActiveRouteList()
    local strat = tostring(_G.Secret3000Strategy or "")

    -- Ưu tiên tranh thủ Ban Đêm cho Lăn Tuyết Đảo Băng, Hầm mỏ Núi Lửa (11:26) & Cống ngầm Water 7 (14:08) — tự bỏ qua đảo đã 3/3 Sao!
    if strat ~= STRATEGY_OPTIONS[3] and not _G.AutoSecret3000DoNow then
        local gh = 12
        pcall(function() gh = Lighting.ClockTime end)
        if gh >= 18.2 or gh < 5.5 then
            for _, nightId in ipairs({"FrozenVillage", "MagmaVillage", "FountainCity"}) do
                local exp = islandDoneUntil[nightId]
                if (not maxedSecretIslands[nightId]) and (not exp or now >= exp) and table.find(route, nightId) then
                    patrolIslandIdx = table.find(route, nightId) or patrolIslandIdx
                    return ISLAND_BY_ID[nightId]
                end
            end
        end
    end

    for offset = 0, #route - 1 do
        local idx = ((patrolIslandIdx - 1 + offset) % #route) + 1
        local id = route[idx]
        local doneUntil = islandDoneUntil[id]
        local skipDoNowRoute = (strat == STRATEGY_OPTIONS[2]) and QuestLedger.AreAllDoNowPermanentlyDone(id)
        if (not maxedSecretIslands[id]) and (not skipDoNowRoute) and (not doneUntil or now >= doneUntil) then
            patrolIslandIdx = idx
            return ISLAND_BY_ID[id] or SECRET_ISLANDS[1]
        end
    end
    table.clear(islandDoneUntil)
    for idx, id in ipairs(route) do
        if not maxedSecretIslands[id] then
            patrolIslandIdx = idx
            return ISLAND_BY_ID[id] or SECRET_ISLANDS[1]
        end
    end
    patrolIslandIdx = 1
    return ISLAND_BY_ID[route[1]] or SECRET_ISLANDS[1]
end

Secret3000.GetLiveTaskBoxText = function()
    refreshMaxedSecretIslands()
    local lvl = getPlayerLevel()
    local secretLv = lvl >= 2800 and math.clamp(lvl - 2800, 0, 200) or 0
    local starsEst = math.floor(secretLv / 5)
    local maxedCount = 0
    for _, v in pairs(maxedSecretIslands) do
        if v == true then maxedCount = maxedCount + 1 end
    end
    local permDoneCount, sessSkipCount = QuestLedger.CountDone()
    local modeDesc = getSecretModeBadge()
    if not isSecret3000Enabled() then
        modeDesc = "Đang tắt (Bật Auto Toàn Bộ / Auto Làm Ngay / Auto Theo Map bên dưới)"
    end
    return table.concat({
        string.format("• Tiến độ: Cấp %d / 3000 (%d/40 Bí mật • Phiên này: +%d cấp • Đảo full sao: %d)", lvl, starsEst, sessionLevelsGained, maxedCount),
        string.format("• Khóa chống làm lại: Đã xong vĩnh viễn %d NV • Đã bỏ qua phiên này %d NV", permDoneCount, sessSkipCount),
        "• Chế độ chạy: " .. modeDesc,
        "• Lịch Janus & Boss Giờ: " .. getScheduleClockSummary(),
        "• Map hiện tại: " .. tostring(activeIslandLabel),
        "• ĐANG LÀM: " .. tostring(activeQuestName),
        "• Bước thực thi: " .. tostring(activeStepDetail),
        "• CÁCH LÀM: " .. tostring(activeHowToGuide),
    }, "\n")
end

local trackedIslandId = nil
local trackedIslandStartLevel = getPlayerLevel()

Secret3000.SkipCurrentIsland = function()
    local route = getActiveRouteList()
    local curId = trackedIslandId or route[((patrolIslandIdx - 1) % #route) + 1]
    if curId then
        islandDoneUntil[curId] = os.clock() + 300
        if _G.AutoSecret3000DoNow then
            doNowSweepDone[curId] = true
        end
    end
    if priorityIslandId then
        priorityIslandId = nil
        priorityReason = nil
        priorityUntil = 0
    end
    if _G.AutoSecret3000ByMap then
        -- Khi đang ở chế độ Theo Map, bấm "Đảo kế" sẽ nhảy sang Map kế tiếp trong 13 đảo!
        local curIdx = 1
        for i, isl in ipairs(SECRET_ISLANDS) do
            if isl.Id == curId then curIdx = i; break end
        end
        local nextMap = SECRET_ISLANDS[(curIdx % #SECRET_ISLANDS) + 1]
        if nextMap then
            lockedCurrentMapId = nextMap.Id
            _G.SelectedSecretIsland = nextMap.Name
            islandRoutineCooldownUntil[nextMap.Id] = nil
            notifyUiStateSync()
            local def = ISLAND_DEFAULT_QUEST_INFO[nextMap.Id]
            setQuestState(nextMap, def and def.Quest or nextMap.Name, "Đã chuyển sang Map kế tiếp: " .. nextMap.Name, def and def.HowTo or "")
            notify("⏭ Đã chuyển sang Map kế tiếp", "Map mới: " .. nextMap.Name, 5)
            return
        end
    end
    patrolSubIdx = 1
    patrolIslandIdx = (patrolIslandIdx % #route) + 1
    local nextIsl = getCurrentOptimalIsland()
    if nextIsl then
        islandRoutineCooldownUntil[nextIsl.Id] = nil
    end
    local def = nextIsl and ISLAND_DEFAULT_QUEST_INFO[nextIsl.Id]
    setQuestState(
        nextIsl,
        def and def.Quest or (nextIsl and nextIsl.Name or "Đảo kế tiếp"),
        "Đã bỏ qua đảo trước -> bắt đầu quy trình đầy đủ tại " .. (nextIsl and nextIsl.Name or "đảo mới"),
        def and def.HowTo or ""
    )
    notify("⏭ Đã chuyển nhiệm vụ đảo kế", "Chuyển sang: " .. (nextIsl and nextIsl.Name or "") .. "\nNV: " .. tostring(activeQuestName), 5)
end

Secret3000.GetProgressReport = function()
    return Secret3000.GetLiveTaskBoxText()
end

Secret3000.InspectCurrentIsland = function()
    if WorldSea ~= 1 then
        notify("🔬 Quét chẩn đoán", "Bạn đang ở Biển " .. WorldSea .. " — hãy về Biển 1 để quét vật thể Bí mật!", 5)
        return
    end
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local myPos = hrp.Position

    local npcList, mobList, objList = {}, {}, {}
    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, n in ipairs(npcs:GetChildren()) do
            local p = getPartForInstance(n)
            if p and (p.Position - myPos).Magnitude <= 950 then
                table.insert(npcList, string.format("%s (%dm)", n.Name, math.floor((p.Position - myPos).Magnitude)))
            end
        end
    end
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, m in ipairs(enemies:GetChildren()) do
            local p = m:FindFirstChild("HumanoidRootPart")
            if p and (p.Position - myPos).Magnitude <= 950 then
                table.insert(mobList, string.format("%s (%dm)", m.Name, math.floor((p.Position - myPos).Magnitude)))
            end
        end
    end
    local items = scanNearbySecretObjects(950)
    for i = 1, math.min(#items, 14) do
        local it = items[i]
        table.insert(objList, string.format("[%s] %s (%dm)", it.Kind, it.Title, math.floor(it.Dist)))
    end

    local posStr = string.format("Vị trí đứng: (%d, %d, %d)", math.floor(myPos.X), math.floor(myPos.Y), math.floor(myPos.Z))
    local summary = table.concat({
        posStr,
        "NPCs gần (" .. #npcList .. "): " .. (#npcList > 0 and table.concat(npcList, ", ") or "Không"),
        "Enemies gần (" .. #mobList .. "): " .. (#mobList > 0 and table.concat(mobList, ", ") or "Không"),
        "Mục tiêu Bí mật (" .. #items .. "): " .. (#objList > 0 and table.concat(objList, " | ") or "Không thấy"),
    }, "\n")
    print("[HAOTOOL SECRET3000 INSPECT]\n" .. summary)
    notify("🔬 Chẩn đoán Đảo Bí mật (950m)", summary, 11)
end

Secret3000.Step = function()
    if not isSecret3000Enabled() then
        if secretHudGui then destroyLiveQuestHud() end
        return
    end

    checkSecretLevelGain(nil)
    local lvl = getPlayerLevel()
    if lvl >= 3000 then
        clearFarmTarget()
        stopFarmMovement()
        oneShotMapIslandId = nil
        setQuestState(nil, "🎉 HOÀN TẤT MAX LEVEL 3000!", "Đã đạt 40/40 Bí mật Đảo!", "Bạn đã mở khóa tối đa cấp 3000 và nhận đủ điểm chỉ số!")
        return
    end

    if WorldSea ~= 1 then
        if _G.AutoSecret3000Patrol or _G.AutoSecret3000DoNow then
            setQuestState(
                nil,
                "Chuyển vùng về Biển 1 (First Sea)",
                "Đang tự lưu cấu hình & dịch chuyển từ Biển " .. WorldSea .. " về Biển 1...",
                "Toàn bộ 40 nhiệm vụ Bí mật mở cấp 2800 -> 3000 đều nằm tại 13 đảo của Biển 1."
            )
            if (os.clock() - lastTravelSea1At) >= 15 then
                lastTravelSea1At = os.clock()
                saveTeleportState()
                notify("🌊 Auto NV Level 3000", "Đang tự động quay về Biển 1 để làm nhiệm vụ Bí mật Lv 3000...", 5)
                safeCommF("TravelMain")
            end
        else
            setQuestState(
                nil,
                "Đang chờ tại Biển " .. WorldSea,
                "Hãy bấm nút 'Về Biển 1' hoặc bật 'Tự về Biển 1 & tuần tra 13 đảo'!",
                "40 Bí mật cấp 3000 chỉ làm được ở Biển 1 (First Sea)."
            )
        end
        return
    end

    if not modeCanMove("secret3000") then
        updateLiveQuestHud()
        return
    end

    if rescueSecretFromWater() then
        setQuestState(nil, activeQuestName, "Đang nâng lên độ cao an toàn (chống rơi nước)...", activeHowToGuide)
        task.wait(0.15)
        return
    end

    local now = os.clock()
    local strat = tostring(_G.Secret3000Strategy or STRATEGY_OPTIONS[1])
    local selIslandStr = tostring(_G.SelectedSecretIsland or "")
    local hasExplicitMapSelected = (ISLAND_BY_NAME[selIslandStr] ~= nil or selIslandStr == CURRENT_MAP_LABEL)
    local isMapLocked = (_G.AutoSecret3000ByMap == true) or (oneShotMapIslandId ~= nil)
        or (not _G.AutoSecret3000DoNow and hasExplicitMapSelected)
    local isDoNowOnly = (_G.AutoSecret3000DoNow == true)
        or (not isMapLocked and strat == STRATEGY_OPTIONS[2])

    -- ƯU TIÊN 0: Canh phòng JANUS (:00/:30 UTC) — TẮT KHI ĐÃ XONG JANUS HOẶC ĐANG CHẠY "THEO MAP" / "LÀM NGAY"!
    if not isMapLocked and not isDoNowOnly and not QuestLedger.IsDone("MT_Janus") then
        local liveJanusNpc, _, liveJanusPos = findNpcAnywhereSea1({"janus"}, 9500)
        if liveJanusNpc and liveJanusPos then
            local cdJ = interactedCooldowns[liveJanusNpc]
            if not cdJ or now >= cdJ then
                priorityIslandId = "MiddleTown"
                priorityReason = "🚨 JANUS ĐANG CÓ MẶT TẠI MIDDLE TOWN!"
                priorityUntil = now + 180
            end
        elseif strat == STRATEGY_OPTIONS[1] or strat == STRATEGY_OPTIONS[3] then
            local okUtc, utc = pcall(function() return os.date("!*t") end)
            if okUtc and type(utc) == "table" then
                local m = utc.min or 0
                if m <= 3 or (m >= 30 and m <= 33) then
                    local wKey = string.format("%d_%02d_%s", utc.yday or 0, utc.hour or 0, m >= 30 and "30" or "00")
                    if lastJanusWindowKey ~= wKey then
                        lastJanusWindowKey = wKey
                        priorityIslandId = "MiddleTown"
                        priorityReason = "🚨 Kiểm tra gara Janus mốc :" .. (m >= 30 and "30" or "00") .. " UTC"
                        priorityUntil = now + 35
                        patrolSubIdx = 2
                        notify("🚨 ĐẾN KHUNG GIỜ JANUS (:" .. (m >= 30 and "30" or "00") .. " UTC)!", "Đang tự động ghé vào gara Middle Town kiểm tra xem Janus có xuất hiện không!", 7)
                    end
                end
            end
        end
    end

    -- Xác định Đảo/Map mục tiêu trước để kiểm soát chặt chế độ Theo Map & Làm Ngay
    local targetIsland = nil
    if isMapLocked then
        targetIsland = resolveTargetMapForMapMode()
    elseif _G.AutoSecret3000DoNow then
        local nextNowIsl = getNextDoNowSweepIsland()
        if not nextNowIsl then
            -- Đã càn quét xong 100% cả 13 đảo Làm Ngay (Không Phải Đợi)!
            table.clear(doNowSweepDone)
            table.clear(islandRoutineCooldownUntil)
            clearFarmTarget()
            stopFarmMovement()
            if _G.AutoSecret3000Hop and (now - lastHopCycleAt) >= 60 then
                lastHopCycleAt = now
                setQuestState(nil, "Đổi server tiếp tục làm NV Làm Ngay", "Đã quét hết 13/13 đảo Làm Ngay -> đang đổi server Biển 1...", "Đổi máy chủ mới để làm tiếp các sự kiện có sẵn hoặc Boss.")
                notify("🔄 Đã quét xong 13 đảo Làm Ngay", "Đang đổi server Biển 1 theo cấu hình!", 5)
                serverHop(true, _G.LowServerMaxPlayers)
                return
            end
            if not _G.AutoSecret3000 then
                _G.AutoSecret3000DoNow = false
                RuntimeEnv._modeCacheAt = 0
                notifyUiStateSync()
                setQuestState(
                    nil,
                    "✅ ĐÃ HOÀN TẤT TOÀN BỘ NV LÀM NGAY (13/13 ĐẢO)!",
                    string.format("Phiên này đã tăng +%d cấp (hiện Cấp %d / 3000) — không tốn giây nào chờ sự kiện!", sessionLevelsGained, getPlayerLevel()),
                    "Các nhiệm vụ Làm Ngay trên cả 13 đảo đã được xử lý xong. Bật 'Auto Toàn Bộ' hoặc 'Theo Map' nếu muốn săn thêm Boss giờ & Sự kiện thời tiết."
                )
                notify("✅ Hoàn tất NV Làm Ngay (13/13 Đảo)!", string.format("Đã quét xong toàn bộ nhiệm vụ Làm Ngay không phải đợi! (Phiên này: +%d cấp -> Lv.%d)", sessionLevelsGained, getPlayerLevel()), 9)
                return
            else
                _G.AutoSecret3000DoNow = false
                notifyUiStateSync()
                notify("✅ Đã xong lượt NV Làm Ngay!", "Chuyển tiếp sang chế độ tuần tra Boss Thức Tỉnh & Sự kiện!", 6)
                targetIsland = getCurrentOptimalIsland()
            end
        else
            targetIsland = nextNowIsl
        end
    elseif priorityIslandId and now < priorityUntil and ISLAND_BY_ID[priorityIslandId] then
        targetIsland = ISLAND_BY_ID[priorityIslandId]
    elseif _G.AutoSecret3000Patrol then
        local okU, utcNow = pcall(function() return os.date("!*t") end)
        local curMin = (okU and type(utcNow) == "table" and utcNow.min) or -1
        local hourKey = (okU and type(utcNow) == "table") and string.format("%d_%02d", utcNow.yday or 0, utcNow.hour or 0) or ""
        local shouldAskAt30 = (strat == STRATEGY_OPTIONS[1] or strat == STRATEGY_OPTIONS[3])
            and curMin >= 30 and curMin <= 58 and hourKey ~= "" and serverBossAskedThisHour ~= hourKey
        if shouldAskAt30 or (lastSecretsMasterCheckAt > 0 and (now - lastSecretsMasterCheckAt) >= 600) then
            serverBossAskedThisHour = hourKey
            setQuestState(
                ISLAND_BY_ID["MiddleTown"],
                "[Nhóm 1 • Phút :30] Hỏi Secrets Master vị trí Boss Thức Tỉnh",
                "Đang ghé tầng 2 Middle Town hỏi Secrets Master xem phút :00 tới đảo nào mở Boss...",
                "Phút :30 mỗi giờ Secrets Master tiết lộ đảo có Boss Thức Tỉnh (+5 cấp). Hệ thống tự ghim đảo đó để phút :00 làm nghi thức triệu hồi!"
            )
            Secret3000.AskSecretsMaster(true)
            return
        elseif lastSecretsMasterCheckAt == 0 then
            lastSecretsMasterCheckAt = now
        end
        targetIsland = getCurrentOptimalIsland()
    else
        targetIsland = detectNearestSecretIsland()
    end

    -- ƯU TIÊN 1: Boss Thức Tỉnh đang xuất hiện trực tiếp + TỰ ĐỘNG GẶP NPC ĐẢO NHẬN +5 CẤP NGAY SAU KHI HẠ BOSS (03:11 video NoopBF!)
    local globalAwk = findGlobalAwakenedBossSea1()
    if globalAwk and globalAwk.Parent then
        local bRoot = globalAwk:FindFirstChild("HumanoidRootPart")
        if bRoot then
            local bossIsl = nil
            local bLow = string.lower(globalAwk.Name)
            for _, candIsl in ipairs(SECRET_ISLANDS) do
                if type(candIsl.BossKeywords) == "table" and matchKeywordList(bLow, candIsl.BossKeywords) then
                    bossIsl = candIsl
                    break
                end
            end
            if not bossIsl then
                local bestBD = math.huge
                for _, candIsl in ipairs(SECRET_ISLANDS) do
                    local refP = getLiveSecretPoint(candIsl, 1) or candIsl.Pos
                    local d = (bRoot.Position - refP).Magnitude
                    if d < bestBD then
                        bestBD = d
                        bossIsl = candIsl
                    end
                end
            end

            local bossQuestKey = QuestLedger.ResolveBossKey(globalAwk.Name, (bossIsl or targetIsland) and (bossIsl or targetIsland).Id)
            local allowEngageBoss = not (bossQuestKey and QuestLedger.IsDone(bossQuestKey))
            if allowEngageBoss and isMapLocked and targetIsland then
                local mapRef = getLiveSecretPoint(targetIsland, 1) or targetIsland.Pos
                allowEngageBoss = (bossIsl and bossIsl.Id == targetIsland.Id) or ((bRoot.Position - mapRef).Magnitude <= 1650)
            end
            if allowEngageBoss then
                QuestLedger.SetActive(bossQuestKey)
                lastAwakenedBossCtx = {
                    BossName = globalAwk.Name,
                    BossKey = bossQuestKey,
                    Island = bossIsl or targetIsland,
                    At = now,
                    LevelBefore = getPlayerLevel(),
                }
                local qTitle, qHow = resolveSpecificQuestAndHowTo(bossIsl or targetIsland, "awakened", globalAwk.Name)
                setQuestState(bossIsl or targetIsland, qTitle, "Đang bay tới & tấn công Boss Thức Tỉnh: " .. globalAwk.Name, qHow)
                if globalAwk.Parent == ReplicatedStorage then
                    if bRoot.Position.Y > 4500 and (os.clock() - lastEntranceCallAt) >= 4 then
                        lastEntranceCallAt = os.clock()
                        safeCommF("requestEntrance", Vector3.new(-7894.618, 5547.142, -380.291))
                        task.wait(0.5)
                    elseif bRoot.Position.X > 50000 and (os.clock() - lastEntranceCallAt) >= 4 then
                        lastEntranceCallAt = os.clock()
                        safeCommF("requestEntrance", Vector3.new(61163.852, 11.680, 1819.785))
                        task.wait(0.5)
                    end
                    toTarget(CFrame.new(bRoot.Position + Vector3.new(0, 16, 0)))
                    return
                end
                engageTarget(globalAwk, globalAwk.Name, _G.SelectWeapon, false)
                checkSecretLevelGain(nil)
                return
            end
        end
    elseif lastAwakenedBossCtx and (now - lastAwakenedBossCtx.At) <= 18 then
        local ctx = lastAwakenedBossCtx
        lastAwakenedBossCtx = nil
        clearFarmTarget()
        if ctx.BossKey then QuestLedger.SetActive(ctx.BossKey) end
        if not checkSecretLevelGain(nil) and getPlayerLevel() <= ctx.LevelBefore and ctx.Island and type(ctx.Island.NpcNames) == "table" then
            local npcKws = {}
            for _, nm in ipairs(ctx.Island.NpcNames) do
                local nl = string.lower(nm)
                if not nl:find("secrets master", 1, true) and not nl:find("secret master", 1, true) then
                    table.insert(npcKws, nl)
                end
            end
            if #npcKws > 0 then
                local _, bReply = flyAndTalkNpc(
                    ctx.Island,
                    npcKws,
                    "👑 [Nhận Thưởng Boss Thức Tỉnh +5 Cấp] " .. tostring(ctx.BossName),
                    "Đã tiêu diệt " .. tostring(ctx.BossName) .. " -> đang gặp NPC trên đảo nhận +5 cấp!",
                    "Sau khi đánh bại Boss Thức Tỉnh, gặp NPC nhiệm vụ trên đảo để lãnh +5 cấp độ bí mật!"
                )
                if ctx.BossKey and QuestLedger.ClassifyNpcReply(bReply) == "done" then
                    QuestLedger.MarkDone(ctx.BossKey, "NPC xác nhận hoàn tất Boss Thức Tỉnh")
                end
            end
        end
        QuestLedger.SetActive(nil)
    end

    local defInfo = (targetIsland and ISLAND_DEFAULT_QUEST_INFO[targetIsland.Id]) or nil

    if targetIsland and trackedIslandId ~= targetIsland.Id then
        trackedIslandId = targetIsland.Id
        trackedIslandStartLevel = getPlayerLevel()
        patrolSubIdx = 1
        patrolIslandEnteredAt = now
    end

    -- CHỐT CHẶN BẮT BUỘC ĐỨNG ĐÚNG TRÊN MAP MỤC TIÊU: Chưa tới đúng ranh giới Map thì CHỈ BAY TỚI MAP, TUYỆT ĐỐI KHÔNG QUÉT HAY ĐẤM BẤT CỨ VẬT THỂ NÀO TRÊN MAP KHÁC!
    if targetIsland then
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local pts = resolveLiveIslandPoints(targetIsland)
        local activePt = getLiveSecretPoint(targetIsland, patrolSubIdx) or targetIsland.Pos
        local nearestNow = detectNearestSecretIsland()
        local tMeta = ISLAND_LIVE_LOOKUP[targetIsland.Id]
        local onWrongMap = (not posPassesIslandFilter(hrp.Position, tMeta))
            or (nearestNow and nearestNow.Id ~= targetIsland.Id and ((hrp.Position - (getLiveSecretPoint(nearestNow, 1) or nearestNow.Pos)).Magnitude + 180 < (hrp.Position - activePt).Magnitude))
        if onWrongMap or (hrp.Position - activePt).Magnitude > 175 then
            local distM = math.floor((hrp.Position - activePt).Magnitude)
            setQuestState(
                targetIsland,
                defInfo and defInfo.Quest or targetIsland.Name,
                string.format("Đang bay tới đúng Map %s (Điểm %d/%d • còn %dm — khóa đánh trên đường bay)...", targetIsland.Id, patrolSubIdx, math.max(#pts, 1), distM),
                defInfo and defInfo.HowTo or targetIsland.Guide
            )
            moveToSecretIsland(targetIsland, patrolSubIdx)
            patrolIslandEnteredAt = os.clock()
            task.wait(0.45)
            return
        end
    end

    -- ƯU TIÊN 3A: Chạy quy trình giải trọn gói đầu-cuối cho ĐÚNG Map hiện tại
    if targetIsland and runDedicatedIslandSolver(targetIsland, isDoNowOnly, isMapLocked) then
        patrolIslandEnteredAt = os.clock()
        checkSecretLevelGain(nil)
        local gainedOnMap = math.max(0, getPlayerLevel() - trackedIslandStartLevel)

        if oneShotMapIslandId and targetIsland.Id == oneShotMapIslandId then
            oneShotMapIslandId = nil
            RuntimeEnv._modeCacheAt = 0
            clearFarmTarget()
            stopFarmMovement()
            setQuestState(
                targetIsland,
                "✅ Đã chạy xong 1 lượt Map: " .. targetIsland.Name,
                string.format("Kết quả trên Map này: +%d cấp (Hiện Cấp %d / 3000)", gainedOnMap, getPlayerLevel()),
                defInfo and defInfo.HowTo or targetIsland.Guide
            )
            notify("✅ Đã làm xong lượt NV Map!", string.format("%s -> +%d cấp (Lv.%d)", targetIsland.Name, gainedOnMap, getPlayerLevel()), 7)
            return
        end

        if isMapLocked and _G.AutoSecret3000DoNow then
            _G.AutoSecret3000ByMap = false
            _G.AutoSecret3000DoNow = false
            RuntimeEnv._modeCacheAt = 0
            clearFarmTarget()
            stopFarmMovement()
            notifyUiStateSync()
            setQuestState(
                targetIsland,
                "✅ Hoàn tất NV Làm Ngay tại " .. targetIsland.Name,
                string.format("Đã giải xong toàn bộ NV Làm Ngay của Map (+%d cấp) — không phải đợi!", gainedOnMap),
                "Chọn Map khác trong danh sách rồi bật lại để làm tiếp theo từng Map."
            )
            notify("✅ Xong NV Làm Ngay của Map!", string.format("%s (+%d cấp). Hãy chọn Map tiếp theo nếu muốn!", targetIsland.Name, gainedOnMap), 7)
            return
        end

        if _G.AutoSecret3000DoNow and not isMapLocked then
            doNowSweepDone[targetIsland.Id] = true
            islandDoneUntil[targetIsland.Id] = os.clock() + 600
            patrolSubIdx = 1
            local nextNowIsl, nextIdx, totalNow = getNextDoNowSweepIsland()
            if nextNowIsl then
                islandRoutineCooldownUntil[nextNowIsl.Id] = nil
                local nDef = ISLAND_DEFAULT_QUEST_INFO[nextNowIsl.Id]
                setQuestState(
                    nextNowIsl,
                    nDef and nDef.Quest or nextNowIsl.Name,
                    string.format("⚡ Xong %s (+%d cấp) -> chuyển ngay sang Đảo Làm Ngay %d/%d: %s", targetIsland.Id, gainedOnMap, nextIdx, totalNow, nextNowIsl.Name),
                    nDef and nDef.HowTo or nextNowIsl.Guide
                )
            end
            return
        end

        return
    end

    -- ƯU TIÊN 3B: CHỈ đánh Quái/Boss sự kiện xuất hiện & nhặt vật phẩm nhiệm vụ rơi ra trên ĐÚNG Map hiện tại (ĐÃ XÓA vòng đấm bừa vật thể ngẫu nhiên!)
    local items = scanNearbySecretObjects(750, targetIsland)

    for _, item in ipairs(items) do
        if (item.Kind == "awakened" or item.Kind == "combat") and item.Obj and item.Obj.Parent then
            patrolIslandEnteredAt = now
            lastWaveCombatAt = now
            local qTitle, qHow = resolveSpecificQuestAndHowTo(targetIsland, item.Kind, item.Title)
            setQuestState(targetIsland, qTitle, string.format("Đang đánh mục tiêu: %s [%dm]", item.Title, math.floor(item.Dist)), qHow)
            engageTarget(item.Obj, item.Obj.Name, _G.SelectWeapon, false)
            checkSecretLevelGain(nil)
            return
        end
    end

    if not isDoNowOnly and (now - lastWaveCombatAt) < 7.0 then
        setQuestState(
            targetIsland,
            activeQuestName,
            string.format("Đang trụ lại chờ đợt quái kế tiếp (%.1fs)...", math.max(0, 7.0 - (now - lastWaveCombatAt))),
            activeHowToGuide
        )
        return
    end

    for _, item in ipairs(items) do
        if (item.Kind == "touch" or item.Kind == "prompt") and item.Dist <= 260 then
            local lowT = string.lower(item.Title)
            local isDroppedQuestLoot = lowT:find("petal", 1, true) or lowT:find("bolt", 1, true)
                or lowT:find("rear door key", 1, true) or lowT:find("cell block key", 1, true)
                or lowT:find("glasses", 1, true) or lowT:find("treasure", 1, true) or lowT:find("clue", 1, true)
            if isDroppedQuestLoot then
                local cdUntil = interactedCooldowns[item.Obj]
                if not cdUntil or now >= cdUntil then
                    interactedCooldowns[item.Obj] = now + 20
                    local qTitle, qHow = resolveSpecificQuestAndHowTo(targetIsland, item.Kind, item.Title)
                    setQuestState(targetIsland, qTitle, string.format("Đang nhặt vật phẩm nhiệm vụ: %s [%dm]", item.Title, math.floor(item.Dist)), qHow)
                    triggerSecretObject(item)
                    return
                end
            end
        end
    end

    -- ƯU TIÊN 4: Điều phối chuyển điểm trên Map hoặc sang Map tiếp theo
    clearFarmTarget()
    if targetIsland then
        if _G.AutoSecret3000DoNow and not isMapLocked then
            doNowSweepDone[targetIsland.Id] = true
            patrolSubIdx = 1
            return
        end

        local pts = resolveLiveIslandPoints(targetIsland)
        if patrolSubIdx < #pts then
            patrolSubIdx = patrolSubIdx + 1
            setQuestState(
                targetIsland,
                defInfo and defInfo.Quest or targetIsland.Name,
                string.format("Đang sang khu vực thực tế %d/%d trên Map để quét mục tiêu...", patrolSubIdx, #pts),
                defInfo and defInfo.HowTo or targetIsland.Guide
            )
            moveToSecretIsland(targetIsland, patrolSubIdx)
            task.wait(0.45)
            return
        end

        if priorityIslandId and targetIsland.Id == priorityIslandId and (now - patrolIslandEnteredAt) >= 15 then
            priorityIslandId = nil
            priorityReason = nil
            priorityUntil = 0
        end

        if not isMapLocked and _G.AutoSecret3000Patrol then
            if strat == STRATEGY_OPTIONS[4] and not isDoNowOnly and (now - patrolIslandEnteredAt) < 35 then
                patrolSubIdx = 1
                setQuestState(
                    targetIsland,
                    defInfo and defInfo.Quest or targetIsland.Name,
                    string.format("Đang đứng trực trên đảo đón dòng chữ đỏ / sự kiện (%ds/35s)...", math.floor(now - patrolIslandEnteredAt)),
                    "Lưu ý video NoopBF (14:40): Phải đứng trực tiếp trên đảo mới nhận được dòng chữ đỏ thông báo sự kiện!"
                )
                task.wait(1.0)
                return
            end

            local gainedHere = math.max(0, getPlayerLevel() - trackedIslandStartLevel)
            local activeRoute = getActiveRouteList()
            islandDoneUntil[targetIsland.Id] = now + (gainedHere > 0 and 420 or 180)
            patrolSubIdx = 1
            local allCooling = true
            for _, id in ipairs(activeRoute) do
                if not islandDoneUntil[id] or now >= islandDoneUntil[id] then
                    allCooling = false
                    break
                end
            end
            if allCooling then
                table.clear(islandDoneUntil)
                table.clear(islandRoutineCooldownUntil)
                patrolIslandIdx = 1
                if _G.AutoSecret3000Hop and (now - lastHopCycleAt) >= 75 then
                    lastHopCycleAt = now
                    serverBossAskedThisHour = ""
                    setQuestState(nil, "Đổi máy chủ săn Boss Thức Tỉnh / Sự kiện mới", "Đã chạy hết toàn bộ lộ trình -> đang đổi server Biển 1...", "Đổi máy chủ giúp tìm đúng Boss Thức Tỉnh tại Secrets Master, mở nắp cống Water 7, rớt Bản Đồ Middle Town & sự kiện đảo mới.")
                    notify("🔄 Auto NV Level 3000", "Đã chạy hết lộ trình — đang đổi server Biển 1 tìm Boss/Sự kiện mới!", 5)
                    serverHop(true, _G.LowServerMaxPlayers)
                    return
                end
                if not isDoNowOnly then
                    Secret3000.AskSecretsMaster(true)
                end
                return
            end
            local nextIsl = getCurrentOptimalIsland()
            local nextDef = nextIsl and ISLAND_DEFAULT_QUEST_INFO[nextIsl.Id]
            local transitionMsg = gainedHere > 0
                and string.format("✅ Đã nhận +%d cấp tại %s -> chuyển sang %s", gainedHere, targetIsland.Name, nextIsl and nextIsl.Name or "")
                or string.format("Đã thử hết các bước tại %s (+0 cấp — có thể đã làm rồi/chờ sự kiện) -> sang %s", targetIsland.Name, nextIsl and nextIsl.Name or "")
            setQuestState(
                nextIsl,
                nextDef and nextDef.Quest or (nextIsl and nextIsl.Name or "Đảo kế tiếp"),
                transitionMsg,
                nextDef and nextDef.HowTo or ""
            )
            return
        else
            patrolSubIdx = 1
            local remCd = math.max(0, math.ceil((islandRoutineCooldownUntil[targetIsland.Id] or now) - now))
            setQuestState(
                targetIsland,
                defInfo and defInfo.Quest or targetIsland.Name,
                string.format("🗺️ Đang khóa tại Map %s (tự quét lại sau %ds • bấm '⏭ Đảo kế' để sang Map tiếp theo).", targetIsland.Id, remCd),
                defInfo and defInfo.HowTo or targetIsland.Guide
            )
            task.wait(0.8)
            return
        end
    end

    setQuestState(nil, "Đang trực trên Biển 1", "Chọn Map hoặc bật 'Auto Làm Ngay' / 'Auto Theo Map'", "Bật 1 trong 3 chế độ Auto bên dưới để bắt đầu làm nhiệm vụ.")
end

Secret3000.InteractNearestNow = function()
    if WorldSea ~= 1 then
        notify("🌟 Bí mật Lv 3000", "Tính năng này chỉ hoạt động tại Biển 1 (First Sea).", 4)
        return
    end
    task.spawn(function()
        local items = scanNearbySecretObjects(500)
        for _, item in ipairs(items) do
            if item.Kind == "touch" or item.Kind == "prompt" or item.Kind == "click" or item.Kind == "npc" then
                interactedCooldowns[item.Owner] = os.clock() + 6
                triggerSecretObject(item)
                notify("🔑 Đã tương tác Bí mật", item.Title .. " [" .. math.floor(item.Dist) .. "m]", 5)
                return
            elseif item.Kind == "breakable" then
                interactedCooldowns[item.Owner] = os.clock() + 6
                strikeBreakableObject(item)
                notify("💥 Đã đánh vật Bí mật", item.Title .. " [" .. math.floor(item.Dist) .. "m]", 5)
                return
            end
        end
        notify("🔑 Quét Bí mật", "Không thấy vật thể tương tác bí mật nào trong bán kính 500 studs quanh bạn.", 5)
    end)
end

Secret3000.TeleportToIsland = function(islandName)
    if WorldSea ~= 1 then
        notify("🌟 Bí mật Lv 3000", "Bạn đang ở Biển " .. WorldSea .. " — hãy bấm nút 'Về Biển 1' trước!", 5)
        return
    end
    local isl = ISLAND_BY_NAME[islandName]
    if not isl then
        isl = (islandName == CURRENT_MAP_LABEL) and detectNearestSecretIsland() or getCurrentOptimalIsland()
    end
    task.spawn(function()
        local def = isl and ISLAND_DEFAULT_QUEST_INFO[isl.Id]
        setQuestState(isl, def and def.Quest or isl.Name, "Đang bay thủ công tới " .. isl.Name .. "...", def and def.HowTo or isl.Guide)
        notify("✈️ Đảo Bí mật Lv 3000", "Đang bay tới " .. isl.Name .. "...", 4)
        if isl.Entrance then
            safeCommF("requestEntrance", isl.Entrance)
            task.wait(0.6)
        end
        local dest = getLiveSecretPoint(isl, 1) or isl.Pos
        manualTeleportTo(CFrame.new(dest))
        notify("✅ Đã tới " .. isl.Name, "NV: " .. tostring(def and def.Quest or isl.Name) .. "\nCách làm: " .. tostring(def and def.HowTo or ""), 7)
    end)
end

Secret3000.TeleportToSecretsMaster = function()
    task.spawn(function()
        Secret3000.AskSecretsMaster(false)
    end)
end

Secret3000.CheckJanusNow = function()
    if WorldSea ~= 1 then
        notify("🚨 Kiểm tra Janus", "Janus ở Middle Town (Biển 1) — hãy về Biển 1 trước!", 5)
        return
    end
    task.spawn(function()
        local _, _, liveJanus = findNpcAnywhereSea1({"janus"})
        local _, _, liveCap = findNpcAnywhereSea1({"experienced captain"})
        local garagePos = liveJanus or (liveCap and (liveCap + Vector3.new(-30, 0, 35))) or getLiveSecretPoint(ISLAND_BY_ID["MiddleTown"], 1) or Vector3.new(-688, 22, 1588)
        setQuestState(
            ISLAND_BY_ID["MiddleTown"],
            "🚨 Kiểm tra gara Janus (:00/:30 UTC)",
            "Đang bay thẳng vào trong gara cạnh Experienced Captain kiểm tra Janus...",
            "Janus chỉ xuất hiện đúng phút :00 hoặc :30 UTC (1 lần/ngày, dễ ra 18h tối - 7h sáng VN). Đã vào thẳng bên trong khỏi cần đập cửa kính!"
        )
        toTarget(CFrame.new(garagePos))
        stopFarmMovement()
        task.wait(0.6)
        local jNpc, jPart = findNpcAnywhereSea1({"janus"}, 350)
        if jNpc and jPart then
            priorityIslandId = "MiddleTown"
            priorityUntil = os.clock() + 300
            islandRoutineCooldownUntil["MiddleTown"] = nil
            notify("🎉 CÓ JANUS TRONG PHÒNG!", "Đã tìm thấy Janus! Đang tự động nói chuyện & lấy Rear Door Key nhà Robotmega!", 9)
            triggerSecretObject({Obj = jNpc, Owner = jNpc, Part = jPart, Kind = "npc", Title = jNpc.Name, Dist = 0})
        else
            notify("⏱ Phòng Janus hiện đang trống", getScheduleClockSummary() .. "\nJanus chỉ ra ngoài đúng phút :00 hoặc :30 UTC (khung dễ ra: 18:00 tối - 07:00 sáng VN).", 8)
        end
    end)
end

Secret3000.GetStrategyOptions = function() return STRATEGY_OPTIONS end
Secret3000.GetIslandNames = function() return ISLAND_NAMES end
Secret3000.GetGuide = function(name)
    if name == CURRENT_MAP_LABEL then
        local near = (WorldSea == 1) and detectNearestSecretIsland() or nil
        if near then
            return "📍 ĐANG NHẬN DIỆN MAP HIỆN TẠI: " .. near.Name .. "\n" .. tostring(near.Guide or "")
        end
        return "📍 TỰ NHẬN DIỆN MAP ĐANG ĐỨNG: Khi đứng ở bất kỳ đảo nào tại Biển 1 và bật '🗺️ Auto Làm Nhiệm Vụ Theo Map', hệ thống sẽ tự khóa đúng đảo bạn đang đứng và giải toàn bộ nhiệm vụ của đảo đó!"
    end
    if name == AUTO_PATROL_LABEL then
        return "• 3 CHẾ ĐỘ CHẠY LINH HOẠT (v4.6.0):\n"
            .. "1) [⚡ AUTO LÀM NGAY - KHÔNG PHẢI ĐỢI]: Càn quét liền mạch toàn bộ các nhiệm vụ làm được ngay lập tức trên 13 đảo (bỏ qua 100% thời gian chờ tuyết rơi, chờ đêm, chờ phút :00/:30 hay chờ dòng chữ đỏ) — làm xong tự dừng gọn!\n"
            .. "2) [🗺️ AUTO LÀM NHIỆM VỤ THEO MAP]: Chọn 1 Map cụ thể (01..13) hoặc để '📍 Map Đang Đứng Hiện Tại' -> chỉ tập trung giải sạch nhiệm vụ của đúng Map đó, không bao giờ bị kéo sang đảo khác!\n"
            .. "3) [🤖 AUTO TOÀN BỘ 40 BÍ MẬT]: Kết hợp mở đếm tàu 8h, canh Janus (:00/:30 UTC), hỏi Secrets Master săn 10 Boss Thức Tỉnh, nhiệm vụ Làm Ngay & trực Sự Kiện."
    end
    local isl = ISLAND_BY_NAME[name]
    return isl and isl.Guide or "Chọn 1 trong 13 Map Biển 1 để xem hướng dẫn chi tiết 3 bí mật của Map đó."
end
Secret3000.IsActive = isSecret3000Enabled
Secret3000.BindUiSync = function(fn)
    uiSyncCallback = fn
end
Secret3000.ResetModeState = function(modeName)
    table.clear(islandRoutineCooldownUntil)
    patrolSubIdx = 1
    if modeName == "donow" then
        table.clear(doNowSweepDone)
        QuestLedger.ClearSessionSkips()
        patrolIslandIdx = 1
    elseif modeName == "bymap" then
        QuestLedger.ClearSessionSkips()
        local sel = tostring(_G.SelectedSecretIsland or "")
        if ISLAND_BY_NAME[sel] then
            lockedCurrentMapId = ISLAND_BY_NAME[sel].Id
        elseif WorldSea == 1 then
            local near = detectNearestSecretIsland()
            lockedCurrentMapId = near and near.Id or "MiddleTown"
        end
    elseif modeName == "stop_all" then
        oneShotMapIslandId = nil
        lockedCurrentMapId = nil
    end
end
Secret3000.ResetCompletedLedger = function(clearDiskToo)
    QuestLedger.ResetAll(clearDiskToo == true)
    table.clear(doNowSweepDone)
    table.clear(islandDoneUntil)
    table.clear(islandRoutineCooldownUntil)
    middleCaptainOpened = false
    patrolIslandIdx = 1
    patrolSubIdx = 1
    notify("🗑️ Đã xóa sổ nhớ NV đã làm", "Hệ thống sẽ quét và kiểm tra lại toàn bộ các nhiệm vụ trên 13 đảo từ đầu!", 6)
end
Secret3000.OnMapSelectionChanged = function(newSelection)
    local sel = tostring(newSelection or "")
    table.clear(islandRoutineCooldownUntil)
    patrolSubIdx = 1
    if ISLAND_BY_NAME[sel] then
        lockedCurrentMapId = ISLAND_BY_NAME[sel].Id
    elseif sel == CURRENT_MAP_LABEL and WorldSea == 1 then
        local near = detectNearestSecretIsland()
        lockedCurrentMapId = near and near.Id or nil
    else
        lockedCurrentMapId = nil
    end
end
Secret3000.DetectCurrentMapName = function()
    if WorldSea ~= 1 then
        return nil, "Chỉ nhận diện Map Bí mật Lv 3000 khi đang ở Biển 1!"
    end
    local near = detectNearestSecretIsland()
    if near then
        lockedCurrentMapId = near.Id
        islandRoutineCooldownUntil[near.Id] = nil
        return near.Name, near.Guide
    end
    return nil, "Không xác định được Map gần nhất."
end
Secret3000.RunSelectedMapOnce = function(islandName)
    if WorldSea ~= 1 then
        notify("🗺️ Làm NV Theo Map", "Bạn đang ở Biển " .. WorldSea .. " — hãy bấm nút 'Về Biển 1' trước!", 5)
        return
    end
    local sel = tostring(islandName or _G.SelectedSecretIsland or "")
    local isl = ISLAND_BY_NAME[sel]
    if not isl then
        isl = detectNearestSecretIsland()
    end
    if not isl then return end
    lockedCurrentMapId = isl.Id
    islandRoutineCooldownUntil[isl.Id] = nil
    oneShotMapIslandId = isl.Id
    patrolSubIdx = 1
    RuntimeEnv._modeCacheAt = 0
    updateLiveQuestHud()
    notify("▶️ Bắt đầu làm NV Map (1 Lượt)", "Đang giải toàn bộ nhiệm vụ của Map: " .. isl.Name, 5)
end
Secret3000.GetStatus = function() return lastSecretStatus end
Secret3000.ClearESP = clearSecretESP
Secret3000.RefreshHUD = updateLiveQuestHud
Secret3000.CleanupHUD = destroyLiveQuestHud

RuntimeEnv.HAOTOOL_SECRET3000 = Secret3000
end)()

-- ====== Tự cất trái: bỏ qua trái trùng và giữ trái trùng trên tay ======
local FruitStorage = {}
;(function()
local fruitStoreState = setmetatable({}, {__mode = "k"})
local fruitFirstSeenAt = setmetatable({}, {__mode = "k"})
local cachedFruitCatalog = nil
local storeMutexBusy = false
local lastFruitStoreStatus = "Chưa kiểm tra trái đang giữ"

local VI_UTF8_MAP = {
    ["À"]="a",["Á"]="a",["Ạ"]="a",["Ả"]="a",["Ã"]="a",
    ["Â"]="a",["Ầ"]="a",["Ấ"]="a",["Ậ"]="a",["Ẩ"]="a",["Ẫ"]="a",
    ["Ă"]="a",["Ằ"]="a",["Ắ"]="a",["Ặ"]="a",["Ẳ"]="a",["Ẵ"]="a",
    ["à"]="a",["á"]="a",["ạ"]="a",["ả"]="a",["ã"]="a",
    ["â"]="a",["ầ"]="a",["ấ"]="a",["ậ"]="a",["ẩ"]="a",["ẫ"]="a",
    ["ă"]="a",["ằ"]="a",["ắ"]="a",["ặ"]="a",["ẳ"]="a",["ẵ"]="a",
    ["Đ"]="d",["đ"]="d",
    ["È"]="e",["É"]="e",["Ẹ"]="e",["Ẻ"]="e",["Ẽ"]="e",
    ["Ê"]="e",["Ề"]="e",["Ế"]="e",["Ệ"]="e",["Ể"]="e",["Ễ"]="e",
    ["è"]="e",["é"]="e",["ẹ"]="e",["ẻ"]="e",["ẽ"]="e",
    ["ê"]="e",["ề"]="e",["ế"]="e",["ệ"]="e",["ể"]="e",["ễ"]="e",
    ["Ì"]="i",["Í"]="i",["Ị"]="i",["Ỉ"]="i",["Ĩ"]="i",
    ["ì"]="i",["í"]="i",["ị"]="i",["ỉ"]="i",["ĩ"]="i",
    ["Ò"]="o",["Ó"]="o",["Ọ"]="o",["Ỏ"]="o",["Õ"]="o",
    ["Ô"]="o",["Ồ"]="o",["Ố"]="o",["Ộ"]="o",["Ổ"]="o",["Ỗ"]="o",
    ["Ơ"]="o",["Ờ"]="o",["Ớ"]="o",["Ợ"]="o",["Ở"]="o",["Ỡ"]="o",
    ["ò"]="o",["ó"]="o",["ọ"]="o",["ỏ"]="o",["õ"]="o",
    ["ô"]="o",["ồ"]="o",["ố"]="o",["ộ"]="o",["ổ"]="o",["ỗ"]="o",
    ["ơ"]="o",["ờ"]="o",["ớ"]="o",["ợ"]="o",["ở"]="o",["ỡ"]="o",
    ["Ù"]="u",["Ú"]="u",["Ụ"]="u",["Ủ"]="u",["Ũ"]="u",
    ["Ư"]="u",["Ừ"]="u",["Ứ"]="u",["Ự"]="u",["Ử"]="u",["Ữ"]="u",
    ["ù"]="u",["ú"]="u",["ụ"]="u",["ủ"]="u",["ũ"]="u",
    ["ư"]="u",["ừ"]="u",["ứ"]="u",["ự"]="u",["ử"]="u",["ữ"]="u",
    ["Ỳ"]="y",["Ý"]="y",["Ỵ"]="y",["Ỷ"]="y",["Ỹ"]="y",
    ["ỳ"]="y",["ý"]="y",["ỵ"]="y",["ỷ"]="y",["ỹ"]="y",
}

local function stripVietnameseAccents(value)
    if type(value) ~= "string" or value == "" then return "" end
    local out = value:gsub("[%z\1-\127\194-\244][\128-\191]*", function(ch)
        return VI_UTF8_MAP[ch] or ch
    end)
    return string.lower(out)
end
RuntimeEnv.HAOTOOL_STRIP_VI_FN = stripVietnameseAccents

local FruitIdentityAliases = {
    -- Common (< 1M)
    kilo = "rocket", rocket = "rocket", tenlua = "rocket",
    spin = "spin", quay = "spin", xoay = "spin",
    chop = "blade", blade = "blade", luoidao = "blade", tach = "blade", chat = "blade",
    spring = "spring", loxo = "spring",
    bomb = "bomb", bom = "bomb",
    smoke = "smoke", khoi = "smoke",
    spike = "spike", gai = "spike",
    -- Uncommon (< 1M)
    flame = "flame", lua = "flame",
    falcon = "eagle", eagle = "eagle", daibang = "eagle", chimung = "eagle",
    ice = "ice", bang = "ice",
    sand = "sand", cat = "sand",
    dark = "dark", bongtoi = "dark",
    diamond = "diamond", kimcuong = "diamond",
    -- Rare (< 1M)
    light = "light", anhsang = "light",
    rubber = "rubber", caosu = "rubber",
    barrier = "creation", creation = "creation", sangtao = "creation", raochan = "creation",
    revive = "ghost", ghost = "ghost", bongma = "ghost", linhhonma = "ghost", hoisinh = "ghost",
    magma = "magma", dungnham = "magma",
    -- Legendary (>= 1M)
    quake = "quake", chandong = "quake",
    buddha = "buddha", phatto = "buddha", phat = "buddha", connguoiphatto = "buddha",
    love = "love", tinhyeu = "love",
    string = "spider", spider = "spider", nhen = "spider", to = "spider",
    sound = "sound", amthanh = "sound",
    phoenix = "phoenix", phuonghoang = "phoenix", chimphuonghoang = "phoenix",
    door = "portal", portal = "portal", congkhonggian = "portal", cong = "portal",
    rumble = "lightning", lightning = "lightning", samset = "lightning", loi = "lightning",
    paw = "pain", pain = "pain", daudon = "pain", demthit = "pain",
    blizzard = "blizzard", baotuyet = "blizzard",
    -- Mythical (>= 2.5M)
    gravity = "gravity", trongluc = "gravity",
    mammoth = "mammoth", voimamut = "mammoth", mamut = "mammoth",
    trex = "trex", khunglong = "trex",
    dough = "dough", bot = "dough",
    shadow = "shadow", bongdem = "shadow",
    venom = "venom", doc = "venom",
    control = "control", kiemsoat = "control",
    gas = "gas", khi = "gas", khigas = "gas",
    soul = "spirit", spirit = "spirit", linhhon = "spirit",
    leopard = "leopard", baodom = "leopard", bao = "leopard",
    yeti = "yeti", nguoituyet = "yeti",
    kitsune = "kitsune", caochinduoi = "kitsune", holy = "kitsune",
    dragon = "dragon", dragoneast = "dragon", dragonwest = "dragon",
    rong = "dragon", rongdong = "dragon", rongtay = "dragon",
    rongphuongdong = "dragon", rongphuongtay = "dragon",
    magnet = "magnet", tutruong = "magnet", namcham = "magnet",
}

local CanonicalFruitInternalNames = {
    rocket = "Rocket-Rocket",
    spin = "Spin-Spin",
    blade = "Blade-Blade",
    spring = "Spring-Spring",
    bomb = "Bomb-Bomb",
    smoke = "Smoke-Smoke",
    spike = "Spike-Spike",
    flame = "Flame-Flame",
    eagle = "Eagle-Eagle",
    ice = "Ice-Ice",
    sand = "Sand-Sand",
    dark = "Dark-Dark",
    diamond = "Diamond-Diamond",
    light = "Light-Light",
    rubber = "Rubber-Rubber",
    creation = "Creation-Creation",
    ghost = "Ghost-Ghost",
    magma = "Magma-Magma",
    quake = "Quake-Quake",
    buddha = "Human-Human: Buddha",
    love = "Love-Love",
    spider = "Spider-Spider",
    sound = "Sound-Sound",
    phoenix = "Bird-Bird: Phoenix",
    portal = "Portal-Portal",
    lightning = "Lightning-Lightning",
    pain = "Pain-Pain",
    blizzard = "Blizzard-Blizzard",
    gravity = "Gravity-Gravity",
    mammoth = "Mammoth-Mammoth",
    trex = "T-Rex-T-Rex",
    dough = "Dough-Dough",
    shadow = "Shadow-Shadow",
    venom = "Venom-Venom",
    control = "Control-Control",
    gas = "Gas-Gas",
    spirit = "Spirit-Spirit",
    leopard = "Leopard-Leopard",
    yeti = "Yeti-Yeti",
    kitsune = "Kitsune-Kitsune",
    dragon = "Dragon-Dragon",
    magnet = "Magnet-Magnet",
}

local LegacyFruitInternalNames = {
    buddha = "Human-Human: Buddha",
    phoenix = "Bird-Bird: Phoenix",
    falcon = "Bird-Bird: Falcon",
}

local function fruitBaseName(value)
    if type(value) ~= "string" or value == "" then return "" end
    local text = stripVietnameseAccents(value)
    text = text:gsub("^%s+", ""):gsub("%s+$", "")

    -- Xử lý định dạng lặp "X-X" (vd: "T-Rex-T-Rex", "Cổng Không Gian-Cổng Không Gian", "Bomb-Bomb")
    local repeatedHalf = text:match("^(.+)%-%1$")
    if repeatedHalf and repeatedHalf ~= "" then
        text = repeatedHalf
    end

    text = text:gsub("^trai%s+ac%s+quy%s+", "")
    text = text:gsub("^trai%s+blox%s+", "")
    text = text:gsub("^trai%s+", "")
    text = text:gsub("%s+blox%s+fruit%s*$", "")
    text = text:gsub("%s+fruit%s*$", "")
    text = text:gsub("%s+blox%s*$", "")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")

    local afterColon = text:match(":%s*(.+)$")
    if afterColon and afterColon ~= "" then
        text = afterColon
    elseif (not string.find(text, "t-rex", 1, true)) and string.find(text, "-", 1, true) then
        text = text:match("^([^%-]+)") or text
    end

    text = text:gsub("[^%w]", "")
    return FruitIdentityAliases[text] or text
end
RuntimeEnv.HAOTOOL_FRUIT_BASE_FN = fruitBaseName

local function fruitToolIdentityValues(tool)
    local values, seen = {}, {}
    local function add(value)
        if type(value) == "string" and value ~= "" and not seen[value] then
            seen[value] = true
            table.insert(values, value)
        end
    end

    add(tool and tool.Name)
    if tool then
        for _, attributeName in ipairs({"FruitName", "OriginalName", "InternalName", "ItemName"}) do
            local ok, value = pcall(function() return tool:GetAttribute(attributeName) end)
            if ok then add(value) end
        end
        for _, child in ipairs(tool:GetDescendants()) do
            if child:IsA("StringValue") then
                local lowerName = string.lower(child.Name)
                if string.find(lowerName, "fruit", 1, true)
                    or string.find(lowerName, "original", 1, true)
                    or string.find(lowerName, "item", 1, true) then
                    add(child.Value)
                end
            end
        end
    end
    return values
end

local function getFruitRemote()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    return commF and commF:IsA("RemoteFunction") and commF or nil
end

local function buildFruitNameSet(data)
    local names = {}
    if type(data) ~= "table" then return names end

    for key, entry in pairs(data) do
        local rawName = nil
        if type(entry) == "string" then
            rawName = entry
        elseif type(entry) == "table" then
            rawName = entry.Name or entry.name or entry.FruitName or entry.ItemName
        elseif type(key) == "string" then
            rawName = key
        end

        local base = fruitBaseName(rawName)
        if base ~= "" then names[base] = rawName end
    end
    return names
end

local function fetchStoredFruitNames()
    local ok, inventory = safeCommF("getInventoryFruits")
    if not ok or type(inventory) ~= "table" then
        return nil, "Chưa đọc được danh sách trái trong kho."
    end
    return buildFruitNameSet(inventory), inventory
end

local function resolveFruitInternalName(tool)
    local identityValues = fruitToolIdentityValues(tool)
    local wantedBases = {}
    local directInternalName = nil
    for _, value in ipairs(identityValues) do
        local base = fruitBaseName(value)
        if base ~= "" then wantedBases[base] = true end
        local lowerValue = string.lower(value)
        if string.find(value, "-", 1, true)
            and (not string.find(value, "[\128-\255]"))
            and not string.find(lowerValue, " fruit", 1, true) then
            directInternalName = directInternalName or value
        end
    end

    local catalog = cachedFruitCatalog
    if not catalog then
        local commF = getFruitRemote()
        if commF then
            local ok, res = pcall(function() return commF:InvokeServer("GetFruits") end)
            if ok and type(res) == "table" then
                cachedFruitCatalog = res
                catalog = res
            end
        end
    end
    if type(catalog) == "table" then
        for _, entry in pairs(catalog) do
            local name = type(entry) == "table" and (entry.Name or entry.name) or nil
            if name and wantedBases[fruitBaseName(name)] then
                return name
            end
        end
    end

    if directInternalName then return directInternalName end

    for base in pairs(wantedBases) do
        if CanonicalFruitInternalNames[base] then
            return CanonicalFruitInternalNames[base]
        end
        if LegacyFruitInternalNames[base] then
            return LegacyFruitInternalNames[base]
        end
    end

    local displayName = tool and tool.Name or ""
    displayName = displayName:gsub("%s+[Ff][Rr][Uu][Ii][Tt]%s*$", "")
    displayName = displayName:gsub("^%s+", ""):gsub("%s+$", "")
    if displayName == "" then return nil end
    if string.find(displayName, "-", 1, true) then return displayName end
    return displayName .. "-" .. displayName
end

local function isOwnedPhysicalFruitTool(tool)
    if not tool or not tool.Parent or not tool:IsA("Tool") then return false end
    -- Trái vật lý (nhặt / random) luôn có "Fruit" / "Trái" trong tên HOẶC có EatRemote (tách biệt hoàn toàn với trái đã ăn trên thanh kỹ năng như "Flame-Flame"!)
    if tool:FindFirstChild("EatRemote") then return true end
    local low = string.lower(tool.Name)
    if string.find(low, "fruit", 1, true) or string.find(low, "trái", 1, true) then
        return true
    end
    return false
end

local function getOwnedFruitTools()
    local tools, seen = {}, {}
    local function scan(container)
        if not container then return end
        for _, object in ipairs(container:GetChildren()) do
            if isOwnedPhysicalFruitTool(object) and not seen[object] then
                seen[object] = true
                table.insert(tools, object)
            end
        end
    end
    scan(Player.Character)
    scan(Player:FindFirstChildOfClass("Backpack"))
    return tools
end

local function unequipPhysicalFruitAndRestoreWeapon(tool)
    local char = Player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if char and tool and tool.Parent == char then
        -- Chỉ dùng hàm chuẩn UnequipTools của Roblox (KHÔNG ép tool.Parent = bp thủ công gây xung đột RightGrip / crash client!)
        if hum then pcall(function() hum:UnequipTools() end) end
        task.wait(0.12)
        if equipWeapon then
            pcall(function() equipWeapon(_G.SelectWeapon or "Melee") end)
        end
    end
    if dismissFruitPromptDialog then
        dismissFruitPromptDialog()
    end
end

local DUP_CHIP_UNDER_1M_BASES = {
    rocket = true, spin = true, blade = true, spring = true,
    bomb = true, smoke = true, spike = true, flame = true,
    eagle = true, ice = true, sand = true, dark = true,
    diamond = true, light = true, rubber = true, creation = true,
    ghost = true, magma = true,
}

local FRUIT_RAID_LAB_CFRAMES = {
    [2] = CFrame.new(-6438.735, 250.645, -4501.506), -- Hot & Cold Raid Lab (Sea 2)
    [3] = CFrame.new(-5057.146, 314.541, -2934.799), -- Castle on the Sea Raid Lab (Sea 3)
}

local function isSpecialMicrochipTool(item)
    if not item or not item:IsA("Tool") then return false end
    local candidates = { item.Name }
    for _, attrName in ipairs({ "OriginalName", "ItemName" }) do
        local okAttr, val = pcall(function() return item:GetAttribute(attrName) end)
        if okAttr and type(val) == "string" and val ~= "" then
            table.insert(candidates, val)
        end
    end
    for _, raw in ipairs(candidates) do
        local norm = stripVietnameseAccents(raw)
        if (string.find(norm, "special", 1, true) and (string.find(norm, "microchip", 1, true) or string.find(norm, "chip", 1, true)))
            or ((string.find(norm, "vi mach", 1, true) or string.find(norm, "microchip", 1, true) or string.find(norm, "chip", 1, true))
                and string.find(norm, "dac biet", 1, true)) then
            return true
        end
    end
    return false
end
RuntimeEnv.HAOTOOL_IS_SPECIAL_CHIP_FN = isSpecialMicrochipTool

local function findSpecialMicrochipTool()
    for _, container in ipairs({Player.Character, Player:FindFirstChildOfClass("Backpack")}) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if isSpecialMicrochipTool(item) then
                    return item
                end
            end
        end
    end
    return nil
end

local function isFruitUnder1MForDupChip(tool, toolBase)
    if type(toolBase) == "string" and DUP_CHIP_UNDER_1M_BASES[toolBase] then
        return true
    end
    for _, val in ipairs(fruitToolIdentityValues(tool)) do
        local b = fruitBaseName(val)
        if b ~= "" and DUP_CHIP_UNDER_1M_BASES[b] then
            return true
        end
    end
    return false
end

local function activateDupChipRaidIfEnabled(chipLabel, allowConsumedGrace)
    if _G.AutoRaidOnDupFruit ~= true then return false end
    if WorldSea ~= 2 and WorldSea ~= 3 then return false end
    if getPlayerLevel() < 1100 then return false end
    if findSpecialMicrochipTool() == nil and allowConsumedGrace ~= true then return false end
    RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = true
    RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ARMED_AT = os.clock()
    RuntimeEnv._modeCacheAt = 0
    local inRaidNow = type(RuntimeEnv.HAOTOOL_IS_IN_RAID_FN) == "function" and RuntimeEnv.HAOTOOL_IS_IN_RAID_FN() or false
    if (not inRaidNow) and type(RuntimeEnv.HAOTOOL_RESET_RAID_FN) == "function" then
        pcall(RuntimeEnv.HAOTOOL_RESET_RAID_FN)
    end
    RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚡ Đã có Chip Raid (" .. tostring(chipLabel or _G.RaidChip or "Flame") .. ") từ Trái trùng — đang vào Phòng Lab chạy Raid (Đảo 1 → 5)..."
    return true
end

local function findMysteriousScientistNear(labPos)
    local npcs = workspace:FindFirstChild("NPCs")
    if not npcs then return nil end
    for _, npc in ipairs(npcs:GetChildren()) do
        if npc:IsA("Model") then
            local low = stripVietnameseAccents(npc.Name or "")
            if string.find(low, "mysterious scientist", 1, true)
                or string.find(low, "nha khoa hoc bi an", 1, true) then
                local root = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart or npc:FindFirstChildWhichIsA("BasePart", true)
                if root and (not labPos or (root.Position - labPos).Magnitude <= 320) then
                    return root
                end
            end
        end
    end
    return nil
end

local function tryExchangeDuplicateFruitForRaidChip(tool, state, toolBase)
    if _G.AutoBuyChipOnDupFruit ~= true then return false end
    if os.clock() < (RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL or 0) then return false end
    if WorldSea ~= 2 and WorldSea ~= 3 then return false end
    if getPlayerLevel() < 1100 then return false end
    if not isOwnedPhysicalFruitTool(tool) then return false end
    if state and state.chipAttempted then return false end

    if not isFruitUnder1MForDupChip(tool, toolBase) then
        if state then state.chipSkippedValuable = true end
        return false
    end

    if findSpecialMicrochipTool() ~= nil then
        if state then state.chipDeferredHasChip = true end
        activateDupChipRaidIfEnabled(_G.RaidChip, false)
        return false
    end

    local char = Player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum or hum.Health <= 0 then return false end

    if dismissFruitPromptDialog then dismissFruitPromptDialog() end

    local toolName = tostring(tool.Name or "Fruit")
    local wantedChip = (type(_G.RaidChip) == "string" and _G.RaidChip ~= "") and _G.RaidChip or "Flame"
    local exchangedOk = false

    local okCall, errCall = pcall(function()
        RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 15

        local function ensureFruitEquipped()
            local cNow = Player.Character
            local hNow = cNow and cNow:FindFirstChildOfClass("Humanoid")
            if not cNow or not hNow or hNow.Health <= 0 then return false end
            if hNow.Sit then pcall(function() hNow.Sit = false end) end
            for _ = 1, 3 do
                if tool.Parent == cNow then return true end
                pcall(function() hNow:EquipTool(tool) end)
                local waitEnd = os.clock() + 0.25
                while os.clock() < waitEnd and tool.Parent ~= cNow do
                    task.wait(0.05)
                end
            end
            return tool.Parent == cNow
        end

        local function isConsumedOrChipReady()
            local cNow = Player.Character
            local bpNow = Player:FindFirstChildOfClass("Backpack")
            local consumed = (not tool.Parent) or (tool.Parent ~= cNow and tool.Parent ~= bpNow)
            local chipNow = findSpecialMicrochipTool()
            return consumed, chipNow
        end

        local function invokeTradePass()
            safeCommF("RaidsNpc", "Check")
            safeCommF("RaidsNpc", "Select", wantedChip)
            task.wait(0.45)
            local consumed, chipNow = isConsumedOrChipReady()
            -- Nếu đang chọn Chip nâng cao (Dough / Phoenix) mà chưa mở khóa Raid nâng cao -> fallback sang Flame 1 lần để không phí trái trùng
            if (not consumed) and chipNow == nil and (wantedChip == "Dough" or wantedChip == "Phoenix") then
                wantedChip = "Flame"
                safeCommF("RaidsNpc", "Select", "Flame")
                task.wait(0.45)
                consumed, chipNow = isConsumedOrChipReady()
            end
            return consumed, chipNow
        end

        -- Bắt buộc cầm trái vật lý trên tay trước khi gọi RaidsNpc để game đổi trái (0 Beli), TUYỆT ĐỐI không trừ nhầm 100k Beli!
        if not ensureFruitEquipped() then
            return
        end

        if state then
            state.chipAttempted = true
            state.chipDeferredHasChip = false
        end

        -- Lượt 1: Đổi nhanh từ xa
        local consumed, chipNow = invokeTradePass()

        -- Lượt 2 (Update 30 Fallback): Nếu đứng quá xa Mysterious Scientist (> 45 studs) nên server từ chối đổi từ xa -> tự bay thẳng tới Phòng Lab Đột kích!
        if (not consumed) and chipNow == nil then
            local labCF = FRUIT_RAID_LAB_CFRAMES[WorldSea]
            local cNow = Player.Character
            local hrpNow = cNow and cNow:FindFirstChild("HumanoidRootPart")
            if labCF and toTarget and hrpNow then
                RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 30
                if (hrpNow.Position - labCF.Position).Magnitude > 45 then
                    RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = "⚡ Đang mang " .. toolName .. " tới Phòng Lab đổi Chip Raid..."
                    toTarget(labCF)
                    task.wait(0.35)
                end
                local sciRoot = findMysteriousScientistNear(labCF.Position)
                cNow = Player.Character
                hrpNow = cNow and cNow:FindFirstChild("HumanoidRootPart")
                if sciRoot and hrpNow and (hrpNow.Position - sciRoot.Position).Magnitude > 14 then
                    toTarget(sciRoot.CFrame * CFrame.new(0, 1.5, 4))
                    task.wait(0.25)
                end
                if ensureFruitEquipped() then
                    consumed, chipNow = invokeTradePass()
                end
                -- Lượt 3 dự phòng tại Lab: nếu server check trái nằm trong Backpack thay vì trên tay
                if (not consumed) and chipNow == nil then
                    local hNow = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
                    if hNow then pcall(function() hNow:UnequipTools() end) end
                    task.wait(0.2)
                    consumed, chipNow = invokeTradePass()
                end
            end
        end

        -- Chờ Roblox replicate Special Microchip / Vi Mạch Đặc Biệt vào Backpack nếu trái vừa bị tiêu thụ
        if consumed and chipNow == nil then
            for _ = 1, 6 do
                task.wait(0.2)
                chipNow = findSpecialMicrochipTool()
                if chipNow ~= nil then break end
            end
        end

        if chipNow ~= nil or consumed then
            local cNow = Player.Character
            local hNow = cNow and cNow:FindFirstChildOfClass("Humanoid")
            if chipNow and chipNow.Parent == cNow and hNow then
                pcall(function() hNow:UnequipTools() end)
                task.wait(0.1)
            end
            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
            if equipWeapon and getActiveMovementMode() ~= nil then
                pcall(function() equipWeapon(_G.SelectWeapon or "Melee") end)
            end
            if dismissFruitPromptDialog then dismissFruitPromptDialog() end
            local autoRunRaid = activateDupChipRaidIfEnabled(wantedChip, true)
            if autoRunRaid then
                lastFruitStoreStatus = "Đã đổi trái trùng " .. toolName .. " lấy Chip Raid (" .. wantedChip .. ") -> tự vào Raid!"
                notify(
                    "⚡ Đổi Trái trùng → Tự đi Raid",
                    toolName .. " đã có trong Kho → đã đổi lấy Chip Raid (" .. wantedChip .. ") và đang tự bay vào Phòng Lab chạy Đảo 1 → 5!",
                    6
                )
            else
                lastFruitStoreStatus = "Đã đổi trái trùng " .. toolName .. " lấy Chip Raid (" .. wantedChip .. ")"
                notify(
                    "⚡ Đổi Trái trùng → Chip Raid",
                    toolName .. " đã có trong Kho → đã tự đổi lấy Special Microchip (" .. wantedChip .. ")!",
                    5
                )
            end
            exchangedOk = true
        end
    end)

    RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
    if not okCall then
        warn("[HAOTOOL] tryExchangeDuplicateFruitForRaidChip error: " .. tostring(errCall))
    end
    return exchangedOk
end

local function lockToolAsDuplicate(tool, state, toolBase)
    state.lockedDuplicate = true
    state.nextAttempt = math.huge
    if tryExchangeDuplicateFruitForRaidChip(tool, state, toolBase) then
        state.duplicateNotified = true
        return true
    end
    unequipPhysicalFruitAndRestoreWeapon(tool)
    local extraReason = "đã cất xuống balo & bỏ qua (không spam)"
    if _G.AutoBuyChipOnDupFruit == true then
        if state.chipSkippedValuable then
            extraReason = "trái quý ≥ 1M Beli — giữ an toàn trên balo (không đổi Chip)"
        elseif state.chipDeferredHasChip then
            if activateDupChipRaidIfEnabled(_G.RaidChip, false) then
                extraReason = "đang có sẵn Chip Raid trên người — tự vào Raid trước rồi sẽ đổi tiếp trái này"
            else
                extraReason = "đang có sẵn Chip Raid trên người — chờ dùng xong sẽ tự đổi tiếp"
            end
        elseif WorldSea == 1 then
            extraReason = "đang ở Biển 1 (chưa có Raid Lab) — giữ trên balo"
        end
    end
    lastFruitStoreStatus = tool.Name .. " đã có trong túi — " .. extraReason
    if not state.duplicateNotified then
        state.duplicateNotified = true
        notify(
            "📦 Trái đã có trong túi",
            tool.Name .. " đã có sẵn trong Kho (" .. extraReason .. ").",
            5
        )
    end
    return false
end

local function storeOwnedFruitTool(tool, force)
    if not isOwnedPhysicalFruitTool(tool) then return "ignored" end
    local state = fruitStoreState[tool]
    if not state then
        state = {
            nextAttempt = 0, duplicateNotified = false, lockedDuplicate = false,
            lockedFailed = false, failCount = 0, chipAttempted = false,
            chipDeferredHasChip = false, chipSkippedValuable = false,
        }
        fruitStoreState[tool] = state
    end

    -- Nếu trái này đã xác nhận trùng (hoặc vượt quá số lần thử lỗi) và không bấm ép cất thủ công -> bỏ qua hoàn toàn, KHÔNG gọi remote nữa!
    if not force then
        if state.lockedDuplicate then return "duplicate" end
        if state.lockedFailed then return "failed" end
        if os.clock() < state.nextAttempt then return "waiting" end
    else
        state.lockedDuplicate = false
        state.lockedFailed = false
        state.failCount = 0
        state.duplicateNotified = false
        state.chipAttempted = false
        state.chipDeferredHasChip = false
        state.chipSkippedValuable = false
    end

    state.nextAttempt = os.clock() + 6

    local storedNames, inventoryError = fetchStoredFruitNames()
    local toolBase = ""
    for _, value in ipairs(fruitToolIdentityValues(tool)) do
        toolBase = fruitBaseName(value)
        if toolBase ~= "" then break end
    end
    if toolBase == "" then
        state.failCount = (state.failCount or 0) + 1
        if state.failCount >= 3 then state.lockedFailed = true end
        lastFruitStoreStatus = "Không nhận diện được " .. tostring(tool.Name)
        return "failed"
    end

    local alreadyInBag = storedNames ~= nil and storedNames[toolBase] ~= nil

    local internalName = resolveFruitInternalName(tool)
    local commF = getFruitRemote()
    if not internalName or not commF then
        if alreadyInBag then
            lockToolAsDuplicate(tool, state, toolBase)
            return "duplicate"
        end
        state.failCount = (state.failCount or 0) + 1
        if state.failCount >= 3 then state.lockedFailed = true end
        lastFruitStoreStatus = inventoryError or ("Chưa xác định được tên kho của " .. tool.Name)
        return "failed"
    end

    -- Thử cất ĐÚNG 1 LẦN qua server (hỗ trợ cả người chơi có Gamepass +1 Fruit Storage; nếu đã đầy/trùng thì khóa vĩnh viễn không spam!)
    local ok, result = pcall(function()
        return commF:InvokeServer("StoreFruit", internalName, tool)
    end)
    if not ok then
        if alreadyInBag then
            lockToolAsDuplicate(tool, state, toolBase)
            return "duplicate"
        end
        state.failCount = (state.failCount or 0) + 1
        if state.failCount >= 3 then state.lockedFailed = true end
        lastFruitStoreStatus = "Cất " .. tool.Name .. " thất bại"
        return "failed"
    end

    task.wait(0.35)
    local stored = (not tool.Parent) or (tool.Parent ~= Player.Character and tool.Parent ~= Player:FindFirstChildOfClass("Backpack"))
    if stored then
        lastFruitStoreStatus = "Đã cất " .. tool.Name .. " vào túi"
        notify("📦 Đã cất trái vào túi", tool.Name .. " đã được cất an toàn vào túi đồ.", 4)
        return "stored"
    end

    local inPvpCombat = false
    pcall(function()
        local pg = Player:FindFirstChildOfClass("PlayerGui")
        local mainGui = pg and pg:FindFirstChild("Main")
        local ic = mainGui and mainGui:FindFirstChild("InCombat")
        if ic and ic:IsA("GuiObject") and ic.Visible then
            inPvpCombat = true
        end
    end)

    local function hasDuplicateFruitHudNotification()
        local foundDup = false
        pcall(function()
            local pg = Player:FindFirstChildOfClass("PlayerGui")
            local notifGui = pg and pg:FindFirstChild("Notifications")
            if not notifGui then return end
            for _, desc in ipairs(notifGui:GetDescendants()) do
                if desc:IsA("TextLabel") and desc.Visible and type(desc.Text) == "string" and desc.Text ~= "" then
                    local norm = stripVietnameseAccents(desc.Text)
                    if string.find(norm, "chi co the chua", 1, true)
                        or string.find(norm, "moi loai trai", 1, true)
                        or string.find(norm, "only store", 1, true)
                        or string.find(norm, "each blox fruit", 1, true)
                        or string.find(norm, "khong du cho", 1, true)
                        or string.find(norm, "already have", 1, true)
                        or string.find(norm, "max storage", 1, true) then
                        foundDup = true
                        return
                    end
                end
            end
        end)
        return foundDup
    end

    local resultText = (type(result) == "string") and stripVietnameseAccents(result) or ""
    if alreadyInBag
        or (result == false and not inPvpCombat)
        or ((not inPvpCombat) and hasDuplicateFruitHudNotification())
        or string.find(resultText, "already", 1, true)
        or string.find(resultText, "da co", 1, true)
        or string.find(resultText, "so huu", 1, true)
        or string.find(resultText, "chi co the chua", 1, true)
        or string.find(resultText, "moi loai", 1, true)
        or string.find(resultText, "only store", 1, true)
        or string.find(resultText, "each blox fruit", 1, true)
        or string.find(resultText, "khong du", 1, true)
        or string.find(resultText, "not enough", 1, true)
        or string.find(resultText, "day", 1, true)
        or string.find(resultText, "toi da", 1, true)
        or string.find(resultText, "max", 1, true)
        or string.find(resultText, "full", 1, true)
        or string.find(resultText, "storage", 1, true)
        or string.find(resultText, "limit", 1, true) then
        lockToolAsDuplicate(tool, state, toolBase)
        return "duplicate"
    end

    state.failCount = (state.failCount or 0) + 1
    unequipPhysicalFruitAndRestoreWeapon(tool)
    if state.failCount >= 3 then
        state.lockedFailed = true
        lastFruitStoreStatus = "Không thể cất " .. tool.Name .. " (có thể đang trong PvP hoặc túi đã đầy) — đã dừng thử lại"
        notify("⚠️ Dừng cất trái", lastFruitStoreStatus, 5)
    else
        lastFruitStoreStatus = "Game chưa xác nhận cất " .. tool.Name .. " (" .. state.failCount .. "/3)"
    end
    return "failed"
end

local function storeOwnedFruitsNow(force)
    if storeMutexBusy then
        return 0, 0, 0
    end
    storeMutexBusy = true
    local stored, duplicates, failed = 0, 0, 0
    local okRun, errRun = pcall(function()
        local now = os.clock()
        for _, tool in ipairs(getOwnedFruitTools()) do
            if not fruitFirstSeenAt[tool] then
                fruitFirstSeenAt[tool] = now
            end
            -- Cho Roblox 0.35s hoàn tất gắn Tool vào nhân vật trước khi gửi StoreFruit / UnequipTools (chống văng client Mobile!)
            if (not force) and (now - fruitFirstSeenAt[tool]) < 0.35 then
                task.wait(0.35 - (now - fruitFirstSeenAt[tool]))
            end
            if isOwnedPhysicalFruitTool(tool) then
                local result = storeOwnedFruitTool(tool, force)
                if result == "stored" then
                    stored = stored + 1
                    task.wait(0.15)
                    if equipWeapon and getActiveMovementMode() ~= nil then
                        pcall(function() equipWeapon(_G.SelectWeapon or "Melee") end)
                    end
                elseif result == "duplicate" then
                    duplicates = duplicates + 1
                elseif result == "failed" then
                    failed = failed + 1
                    task.wait(0.15)
                end
            end
        end
    end)
    storeMutexBusy = false
    if not okRun then
        warn("[HAOTOOL] FruitStorage error: " .. tostring(errRun))
    end
    return stored, duplicates, failed
end

local function exchangeHeldDuplicatesNow(allowRetryLocked)
    if storeMutexBusy then return 0 end
    if _G.AutoBuyChipOnDupFruit ~= true then return 0 end
    if WorldSea ~= 2 and WorldSea ~= 3 then return 0 end
    if getPlayerLevel() < 1100 then return 0 end
    if findSpecialMicrochipTool() ~= nil then return 0 end

    storeMutexBusy = true
    local bought = 0
    local okEx, errEx = pcall(function()
        for _, tool in ipairs(getOwnedFruitTools()) do
            local st = fruitStoreState[tool]
            if st and st.lockedDuplicate and (not st.chipSkippedValuable) then
                if allowRetryLocked == true or (st.chipDeferredHasChip and not st.chipAttempted) then
                    st.chipAttempted = false
                    if tryExchangeDuplicateFruitForRaidChip(tool, st) then
                        bought = bought + 1
                        break
                    end
                end
            end
        end
    end)
    storeMutexBusy = false
    if not okEx then
        warn("[HAOTOOL] DupFruit->Chip error: " .. tostring(errEx))
    end
    return bought
end

task.spawn(function()
    task.wait(2)
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        local now = os.clock()
        local storeAllowed = now >= (RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL or 0)

        -- Ghi nhận mốc thời gian trái vừa xuất hiện trên tay/balo để giữ 0.4s ổn định tránh xung đột C++ RightGrip
        for _, t in ipairs(getOwnedFruitTools()) do
            if not fruitFirstSeenAt[t] then
                fruitFirstSeenAt[t] = now
            end
        end

        if _G.AutoStoreFruit and storeAllowed then
            local hasPending = false
            for _, tool in ipairs(getOwnedFruitTools()) do
                local st = fruitStoreState[tool]
                local settled = (now - (fruitFirstSeenAt[tool] or now)) >= 0.35
                if settled and (not st or (not st.lockedDuplicate and not st.lockedFailed and now >= st.nextAttempt)) then
                    hasPending = true
                    break
                end
            end
            if hasPending then
                runFeature("Tự cất trái", function() storeOwnedFruitsNow(false) end)
            end
        end

        -- Nếu còn trái trùng đang chờ trong balo từ lúc trước (khi trên người đã có sẵn Chip) và nay Chip cũ đã dùng xong -> tự đổi tiếp ngay!
        if _G.AutoBuyChipOnDupFruit and storeAllowed and (not storeMutexBusy)
            and (WorldSea == 2 or WorldSea == 3) and findSpecialMicrochipTool() == nil then
            local hasDeferred = false
            for _, tool in ipairs(getOwnedFruitTools()) do
                local st = fruitStoreState[tool]
                if st and st.lockedDuplicate and st.chipDeferredHasChip and not st.chipAttempted and not st.chipSkippedValuable then
                    hasDeferred = true
                    break
                end
            end
            if hasDeferred then
                runFeature("Đổi trái trùng lấy Chip", function() exchangeHeldDuplicatesNow(false) end)
            end
        end

        -- Chỉ bỏ cầm trái vật lý trên tay SAU KHI đã chờ ổn định >= 0.55s và trái không còn chờ cất kho (ví dụ trái trùng hoặc tắt AutoStoreFruit)
        if getActiveMovementMode() ~= nil and storeAllowed and not storeMutexBusy
            and now >= (RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL or 0) then
            if dismissFruitPromptDialog then dismissFruitPromptDialog() end
            local char = Player.Character
            local equipped = char and char:FindFirstChildOfClass("Tool")
            if equipped and isOwnedPhysicalFruitTool(equipped) then
                local seenAt = fruitFirstSeenAt[equipped] or now
                local st = fruitStoreState[equipped]
                local doneTryingStore = (not _G.AutoStoreFruit)
                    or (st and (st.lockedDuplicate or st.lockedFailed or now < st.nextAttempt))
                if (now - seenAt) >= 0.55 and doneTryingStore then
                    unequipPhysicalFruitAndRestoreWeapon(equipped)
                end
            end
        end

        task.wait(_G.AutoStoreFruit and 0.45 or 0.9)
    end
end)

FruitStorage.StoreNow = storeOwnedFruitsNow
FruitStorage.ExchangeHeldDuplicatesNow = exchangeHeldDuplicatesNow
FruitStorage.GetStatus = function() return lastFruitStoreStatus end
FruitStorage.CountHeldFruits = function() return #getOwnedFruitTools() end
FruitStorage.FlushBeforeHop = function()
    -- Không để đồng hồ tạm hoãn sau Gacha cản trở việc cất trái hoặc đổi trái trùng lấy Chip Raid trước khi rời phòng!
    RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0

    local tools = getOwnedFruitTools()
    if #tools == 0 then
        if _G.AutoRaidOnDupFruit == true and findSpecialMicrochipTool() ~= nil then
            activateDupChipRaidIfEnabled(_G.RaidChip, false)
        end
        return 0, 0, 0
    end

    if dismissFruitPromptDialog then dismissFruitPromptDialog() end

    -- Đợi tối đa 3.5s nếu vòng nền FruitStorage đang cất dở
    local waitUntil = os.clock() + 3.5
    while storeMutexBusy and os.clock() < waitUntil and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        task.wait(0.15)
    end

    -- Đảm bảo mọi trái vật lý vừa nhặt ổn định >= 0.45s (chống crash RightGrip trên Mobile)
    local now = os.clock()
    local needWait = 0
    for _, tool in ipairs(getOwnedFruitTools()) do
        if not fruitFirstSeenAt[tool] then
            fruitFirstSeenAt[tool] = now
        end
        local rem = 0.45 - (now - fruitFirstSeenAt[tool])
        if rem > needWait then needWait = rem end
    end
    if needWait > 0 then
        task.wait(needWait)
    end

    local s1, d1, f1 = storeOwnedFruitsNow(false)

    -- Thử lại 1 lượt nếu vẫn còn trái chưa bị đánh dấu trùng / khóa lỗi
    local hasRetryable = false
    for _, tool in ipairs(getOwnedFruitTools()) do
        local st = fruitStoreState[tool]
        if not st or (not st.lockedDuplicate and not st.lockedFailed) then
            hasRetryable = true
            break
        end
    end
    if hasRetryable and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken then
        task.wait(0.40)
        local s2, d2, f2 = storeOwnedFruitsNow(true)
        s1 = (s1 or 0) + (s2 or 0)
        d1 = (d1 or 0) + (d2 or 0)
        f1 = (f1 or 0) + (f2 or 0)
    end

    -- Nếu vẫn còn trái trùng < 1M chưa đổi Chip (ví dụ trước đó bị hoãn do Gacha/đứng xa Lab) -> đổi Chip & kích hoạt Raid NGAY trước khi Hop!
    if _G.AutoBuyChipOnDupFruit == true and (WorldSea == 2 or WorldSea == 3) and getPlayerLevel() >= 1100 then
        if findSpecialMicrochipTool() == nil then
            exchangeHeldDuplicatesNow(true)
        end
        if findSpecialMicrochipTool() ~= nil then
            activateDupChipRaidIfEnabled(_G.RaidChip, false)
        end
    end

    -- Nếu vẫn còn trái trùng kho đang cầm trên tay -> hạ xuống Balo an toàn
    local char = Player.Character
    local equipped = char and char:FindFirstChildOfClass("Tool")
    if equipped and isOwnedPhysicalFruitTool(equipped) then
        unequipPhysicalFruitAndRestoreWeapon(equipped)
    end
    if dismissFruitPromptDialog then dismissFruitPromptDialog() end

    return s1, d1, f1
end
end)()

-- ====== HỆ THỐNG RANDOM TRÁI ÁC QUỶ (GACHA 2 GIỜ/LẦN — KIỂM TRA CẤP, BELI, TÚI ĐỒ & ZIOLES) ======
;(function()
    local GACHA_COOLDOWN_SECONDS = 7205 -- 2 giờ + 5 giây đệm
    -- Tọa độ dự phòng trên cao theo Update 30 (Sea 1 chuyển từ Đảo Khỉ sang Middle Town!)
    local ZIOLES_POS_BY_SEA = {
        [1] = Vector3.new(-655, 45, 1550),      -- Middle Town (Sea 1 — Update 30)
        [2] = Vector3.new(-385, 76, 297),       -- Cafe (Sea 2)
        [3] = Vector3.new(-12550, 340, -7476),  -- Mansion (Sea 3)
    }

    local function isGachaNpcModel(obj)
        if not obj or not obj:IsA("Model") then return false end
        local low = string.lower(obj.Name)
        -- TUYỆT ĐỐI loại trừ "Barista Cousin" (NPC đổi màu Haki tại Castle on the Sea) & Dealer thường!
        if low:find("barista", 1, true) or low:find("aura", 1, true) or low:find("color", 1, true) or low:find("haki", 1, true) then
            return false
        end
        return low:find("zioles", 1, true) ~= nil
            or low:find("gacha", 1, true) ~= nil
            or low == "blox fruit cousin"
            or low == "cousin"
    end

    local function findLiveGachaNpcCFrame()
        -- Ưu tiên tìm thẳng "Shady Zioles" / "Blox Fruit Gacha" / "Zioles" (Update 30)
        local directShady = workspace:FindFirstChild("Shady Zioles")
        if directShady then
            local root = directShady:FindFirstChild("HumanoidRootPart") or directShady.PrimaryPart or directShady:FindFirstChildWhichIsA("BasePart", true)
            if root then return root.CFrame + Vector3.new(0, 5, 4) end
        end

        local containers = {
            workspace:FindFirstChild("NPCs"),
            ReplicatedStorage:FindFirstChild("NPCs"),
            workspace,
        }
        for _, container in ipairs(containers) do
            if container then
                for _, obj in ipairs(container:GetChildren()) do
                    if isGachaNpcModel(obj) then
                        local root = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                        if root then
                            return root.CFrame + Vector3.new(0, 5, 4)
                        end
                    end
                end
            end
        end
        return nil
    end

    local function findGachaFallbackCFrame()
        if WorldSea == 1 then
            local origin = workspace:FindFirstChild("_WorldOrigin")
            local locs = origin and origin:FindFirstChild("Locations")
            local midTown = locs and locs:FindFirstChild("Middle Town")
            if midTown and midTown:IsA("BasePart") then
                return CFrame.new(midTown.Position + Vector3.new(0, 45, 0))
            end
        end
        return CFrame.new(ZIOLES_POS_BY_SEA[WorldSea] or ZIOLES_POS_BY_SEA[1])
    end

    local nextGachaAllowedAt = 0
    local lastGachaStatus = "Sẵn sàng kiểm tra Gacha (mỗi 2 giờ 1 lần, yêu cầu Lv 50+)"

    -- Một giao dịch tại một thời điểm, kể cả khi hai vòng lặp hoặc nút tay trùng nhau.
    local gachaBusy = false
    function FruitStorage.WithGachaLock(callback, isManual)
        if gachaBusy then return false, "Đang xử lý một lượt quay." end
        gachaBusy = true
        local ok, result, message = pcall(callback, isManual)
        gachaBusy = false
        if not ok then error(result, 0) end
        return result, message
    end

    local function formatDuration(sec)
        sec = math.max(0, math.floor(tonumber(sec) or 0))
        local h = math.floor(sec / 3600)
        local m = math.floor((sec % 3600) / 60)
        local s = sec % 60
        if h > 0 then return string.format("%d giờ %d phút", h, m) end
        if m > 0 then return string.format("%d phút %d giây", m, s) end
        return string.format("%d giây", s)
    end

    local function snapshotOwnedFruitTools()
        local counts = {}
        local function scan(container)
            if not container then return end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local low = string.lower(item.Name)
                    local tip = string.lower(tostring(item.ToolTip or ""))
                    if item:FindFirstChild("EatRemote") ~= nil
                        or low:find("fruit", 1, true)
                        or low:find("trái", 1, true)
                        or tip:find("fruit", 1, true) then
                        counts[item.Name] = (counts[item.Name] or 0) + 1
                    end
                end
            end
        end
        scan(Player:FindFirstChild("Backpack"))
        scan(Player.Character)
        return counts
    end

    local function findNewFruitTool(beforeCounts)
        local afterCounts = snapshotOwnedFruitTools()
        for name, cnt in pairs(afterCounts) do
            if cnt > (beforeCounts[name] or 0) then
                return name
            end
        end
        return nil
    end

    FruitStorage.TeleportToGacha = function()
        -- Tạm tắt Auto Farm Level để không bị tranh quyền bay gây giật và kéo ngược
        if _G.AutoFarmLevel then
            _G.AutoFarmLevel = false
            local opt = Fluent and Fluent.Options and Fluent.Options.AutoFarmLevel
            if opt and opt.SetValue then pcall(function() opt:SetValue(false) end) end
        end
        notify("🎰 Zioles Gacha", "Đang dò vị trí NPC Zioles (Biển " .. WorldSea .. ")...", 3)
        task.spawn(function()
            local liveCF = findLiveGachaNpcCFrame()
            local targetCF = liveCF or findGachaFallbackCFrame()
            local arrived = manualTeleportTo(targetCF)
            -- Nếu bay bằng tọa độ dự phòng (Middle Town / Cafe / Mansion), khi tới đảo sẽ dò lại NPC Zioles thật vừa stream vào để đáp sát cạnh
            if arrived and not liveCF then
                task.wait(0.5)
                local streamedCF = findLiveGachaNpcCFrame()
                if streamedCF then
                    arrived = manualTeleportTo(streamedCF)
                end
            end
            notify(arrived and "✅ Đã tới Zioles" or "⚠️ Di chuyển bị gián đoạn", "Bạn có thể bấm Random Trái ngay bây giờ.", 4)
        end)
    end

    FruitStorage.GetGachaStatus = function()
        local remain = nextGachaAllowedAt - os.clock()
        if remain > 0 then
            return lastGachaStatus .. " (còn " .. formatDuration(remain) .. ")"
        end
        return lastGachaStatus
    end

    FruitStorage.GetNextGachaWait = function()
        return math.max(0, nextGachaAllowedAt - os.clock())
    end

    local function formatBeliAmount(num)
        local n = math.floor(tonumber(num) or 0)
        local s = tostring(n)
        local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
        return out:gsub("^,", "")
    end

    local function parseGachaCooldownSeconds(raw)
        if type(raw) ~= "string" or raw == "" then return nil end
        local low = string.lower(raw)
        local looksCooldown = low:find("wait", 1, true) or low:find("come back", 1, true)
            or low:find("cooldown", 1, true) or low:find("recent", 1, true)
            or low:find("quay lại", 1, true) or low:find("quay lai", 1, true)
            or low:find("thử lại", 1, true)
            or low:find("hồi", 1, true) or low:find("chờ", 1, true)
            or low:find("hour", 1, true) or low:find("minute", 1, true)
            or low:find("giờ", 1, true) or low:find("phút", 1, true)
        if not looksCooldown then return nil end

        local h1, m1, s1 = low:match("(%d+):(%d+):(%d+)")
        if h1 and m1 and s1 then
            local total = (tonumber(h1) or 0) * 3600 + (tonumber(m1) or 0) * 60 + (tonumber(s1) or 0)
            if total > 0 then return total end
        end
        local hrs = tonumber(low:match("(%d+)%s*h") or low:match("(%d+)%s*giờ")) or 0
        local mins = tonumber(low:match("(%d+)%s*m") or low:match("(%d+)%s*phút")) or 0
        local secs = tonumber(low:match("(%d+)%s*s") or low:match("(%d+)%s*giây")) or 0
        local total = hrs * 3600 + mins * 60 + secs
        if total > 0 then return total end
        return 600
    end

    local function isMeaningfulGachaResponse(res)
        return res ~= nil and res ~= false and res ~= 0 and res ~= "0" and res ~= ""
    end

    local function tryInvokeGachaRemotes()
        if _G.ChristmasAutoGacha then return false, nil, "Festive only" end
        local okBuy, resBuy = safeCommF("Cousin", "Buy")
        if _G.ChristmasAutoGacha then return false, nil, "Festive only" end
        if okBuy and isMeaningfulGachaResponse(resBuy) then
            return true, resBuy, "CommF_/Cousin"
        end
        -- Quét thêm RemoteFunction Gacha mới trong ReplicatedStorage.Modules.Net (Update 27–30)
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local net = modules and modules:FindFirstChild("Net")
        if net then
            for _, obj in ipairs(net:GetChildren()) do
                if obj:IsA("RemoteFunction") then
                    local low = string.lower(obj.Name)
                    if low:find("gacha", 1, true) or low:find("cousin", 1, true)
                        or low:find("zioles", 1, true) or low:find("rollfruit", 1, true)
                        or (low:find("fruit", 1, true) and (low:find("roll", 1, true) or low:find("spin", 1, true) or low:find("random", 1, true))) then
                        for _, arg in ipairs({"Buy", "Roll", "Spin", "Random"}) do
                            local okN, resN = pcall(function() return obj:InvokeServer(arg) end)
                            if okN and isMeaningfulGachaResponse(resN) then
                                return true, resN, obj.Name .. "(" .. arg .. ")"
                            end
                        end
                        local okN2, resN2 = pcall(function() return obj:InvokeServer() end)
                        if okN2 and isMeaningfulGachaResponse(resN2) then
                            return true, resN2, obj.Name .. "()"
                        end
                    end
                end
            end
        end
        return okBuy, resBuy, "CommF_/Cousin"
    end

    local function fireGuiButtonClicks(btn)
        if not btn or not btn:IsA("GuiButton") or not btn.Visible then return false end
        local fired = false
        local gc = getconnections or (getgenv and getgenv().getconnections)
        if type(gc) == "function" then
            for _, sigName in ipairs({"Activated", "MouseButton1Click", "TouchTap"}) do
                local okS, sig = pcall(function() return btn[sigName] end)
                if okS and sig then
                    for _, conn in ipairs(gc(sig)) do
                        if conn and type(conn.Fire) == "function" then
                            pcall(function() conn:Fire() end)
                            fired = true
                        end
                    end
                end
            end
        end
        if type(firesignal) == "function" then
            pcall(function() firesignal(btn.MouseButton1Click) end)
            pcall(function() firesignal(btn.Activated) end)
            fired = true
        end
        local menuOpen = (type(RuntimeEnv.HAOTOOL_IS_MENU_OPEN) == "function" and RuntimeEnv.HAOTOOL_IS_MENU_OPEN())
            or (RuntimeEnv.HAOTOOL_MENU_VISIBLE == true)
        if (not menuOpen) and not UserInputService:GetFocusedTextBox() then
            pcall(function()
                local sg = btn:FindFirstAncestorOfClass("ScreenGui")
                local ix, iy = 0, 0
                if not (sg and sg.IgnoreGuiInset) then
                    local okG, inset = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
                    ix, iy = (okG and inset and inset.X or 0), (okG and inset and inset.Y or 0)
                end
                local tx = math.floor(btn.AbsolutePosition.X + btn.AbsoluteSize.X * 0.5 + ix)
                local ty = math.floor(btn.AbsolutePosition.Y + btn.AbsoluteSize.Y * 0.5 + iy)
                if UserInputService.TouchEnabled then
                    VirtualInputManager:SendTouchEvent(4, 0, tx, ty)
                    task.wait(0.05)
                    VirtualInputManager:SendTouchEvent(4, 2, tx, ty)
                else
                    VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, true, game, 0)
                    task.wait(0.05)
                    VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, false, game, 0)
                end
                fired = true
            end)
        end
        return fired
    end

    local function readBtnCombinedText(btn)
        local parts = {}
        if btn:IsA("TextButton") and type(btn.Text) == "string" and btn.Text ~= "" then
            table.insert(parts, btn.Text)
        end
        for _, d in ipairs(btn:GetDescendants()) do
            if d:IsA("TextLabel") and type(d.Text) == "string" and d.Text ~= "" then
                table.insert(parts, d.Text)
            end
        end
        return string.lower(table.concat(parts, " "))
    end

    local function isSkipOrCancelText(tLow)
        return tLow:find("bỏ qua", 1, true) ~= nil or tLow:find("bo qua", 1, true) ~= nil
            or tLow:find("cancel", 1, true) ~= nil or tLow:find("nevermind", 1, true) ~= nil
            or tLow:find("đóng", 1, true) ~= nil or tLow:find("close", 1, true) ~= nil
            or tLow == "không" or tLow == "no" or tLow == "exit"
    end

    local function isFestiveDialogueText(tLow)
        return tLow:find("festive", 1, true) ~= nil
            or tLow:find("lễ hội", 1, true) ~= nil or tLow:find("le hoi", 1, true) ~= nil
            or tLow:find("mùa đông", 1, true) ~= nil or tLow:find("mua dong", 1, true) ~= nil
            or tLow:find("winter", 1, true) ~= nil or tLow:find("holiday", 1, true) ~= nil
            or tLow:find("christmas", 1, true) ~= nil
    end

    local function clickZiolesDialogueConfirm(preferFestive)
        if not preferFestive and _G.ChristmasAutoGacha then return false end
        local clicked = false
        pcall(function()
            local pg = Player:FindFirstChild("PlayerGui")
            local mainGui = pg and pg:FindFirstChild("Main")
            local dlg = mainGui and mainGui:FindFirstChild("Dialogue")
            if dlg and dlg.Visible then
                local btns = {}
                for _, child in ipairs(dlg:GetDescendants()) do
                    if child:IsA("GuiButton") and child.Visible then
                        table.insert(btns, { btn = child, txt = readBtnCombinedText(child), name = string.lower(child.Name) })
                    end
                end
                if preferFestive then
                    for _, info in ipairs(btns) do
                        if not isSkipOrCancelText(info.txt) and isFestiveDialogueText(info.txt)
                            and not info.txt:find("ngẫu nhiên", 1, true) and not info.txt:find("random", 1, true) then
                            fireGuiButtonClicks(info.btn)
                            clicked = true
                            return
                        end
                    end
                else
                    -- Ưu tiên 1: Chọn đúng nút "Trái Ngẫu Nhiên" / "Random Fruit" (tránh bấm nhầm Festive Gacha ở Option1!)
                    for _, info in ipairs(btns) do
                        if not isSkipOrCancelText(info.txt) and not isFestiveDialogueText(info.txt)
                            and (info.txt:find("trái ngẫu nhiên", 1, true) or info.txt:find("random fruit", 1, true)
                                or info.txt:find("ngẫu nhiên", 1, true) or info.txt:find("random", 1, true)) then
                            fireGuiButtonClicks(info.btn)
                            clicked = true
                            return
                        end
                    end
                    -- Ưu tiên 2: Trang xác nhận mua ("Mua" / "Buy" / "Confirm" / "Có" / "Yes")
                    for _, info in ipairs(btns) do
                        if not isSkipOrCancelText(info.txt) and not isFestiveDialogueText(info.txt)
                            and (info.txt:find("mua", 1, true) or info.txt:find("buy", 1, true)
                                or info.txt:find("confirm", 1, true) or info.txt:find("xác nhận", 1, true)
                                or info.txt == "có" or info.txt == "yes" or info.txt:find("đồng ý", 1, true)
                                or info.txt:find("roll", 1, true)) then
                            fireGuiButtonClicks(info.btn)
                            clicked = true
                            return
                        end
                    end
                end
            end
            -- Dự phòng giao diện Gacha mới (không bấm vào nút Festive/Kẹo khi đang Random Fruit thường)
            if pg and not preferFestive then
                for _, gui in ipairs(pg:GetChildren()) do
                    local gLow = string.lower(gui.Name)
                    if not gLow:find("haotool", 1, true) and not gLow:find("fluent", 1, true)
                        and (gLow:find("gacha", 1, true) or gLow:find("zioles", 1, true)) then
                        for _, desc in ipairs(gui:GetDescendants()) do
                            if desc:IsA("GuiButton") and desc.Visible then
                                local tLow = readBtnCombinedText(desc)
                                if not isSkipOrCancelText(tLow) and not isFestiveDialogueText(tLow)
                                    and not tLow:find("kẹo", 1, true) and not tLow:find("candy", 1, true)
                                    and (tLow:find("buy", 1, true) or tLow:find("roll", 1, true) or tLow:find("spin", 1, true)
                                        or tLow:find("random", 1, true) or tLow:find("mua", 1, true) or tLow:find("quay", 1, true)) then
                                    fireGuiButtonClicks(desc)
                                    clicked = true
                                    return
                                end
                            end
                        end
                    end
                end
            end
        end)
        return clicked
    end

    local function findWinterGachaGuiInPlayerGui()
        local pg = Player:FindFirstChild("PlayerGui")
        if not pg then return nil end
        -- Đường dẫn chính thức v31.0.1: PlayerGui.Winter26Gacha_Window
        local exactGui = pg:FindFirstChild("Winter26Gacha_Window")
        if exactGui and exactGui:IsA("ScreenGui") and exactGui.Enabled ~= false then
            return exactGui
        end
        for _, gui in ipairs(pg:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled ~= false then
                local gLow = string.lower(gui.Name)
                if not gLow:find("haotool", 1, true) and not gLow:find("fluent", 1, true) then
                    local matched = gLow:find("winter", 1, true) or gLow:find("festive", 1, true)
                        or gLow:find("holiday", 1, true) or gLow:find("christmas", 1, true)
                    if not matched then
                        for _, d in ipairs(gui:GetDescendants()) do
                            if d:IsA("TextLabel") or d:IsA("TextButton") then
                                local tl = string.lower(d.Text or "")
                                if tl:find("lễ hội mùa đông", 1, true) or tl:find("vòng quay lễ hội", 1, true)
                                    or tl:find("winter", 1, true) or tl:find("festive gacha", 1, true)
                                    or (tl:find("250", 1, true) and (tl:find("kẹo", 1, true) or tl:find("keo", 1, true) or tl:find("candy", 1, true))) then
                                    matched = true
                                    break
                                end
                            end
                        end
                    end
                    if matched then
                        return gui
                    end
                end
            end
        end
        return nil
    end

    local function triggerNearbyZiolesPrompt(preferFestive)
        if not preferFestive and _G.ChristmasAutoGacha then return false end
        local npcs = workspace:FindFirstChild("NPCs")
        local containers = npcs and {npcs, workspace} or {workspace}
        local char = Player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end

        local promptFn = (type(fireproximityprompt) == "function" and fireproximityprompt)
            or (getgenv and type(getgenv().fireproximityprompt) == "function" and getgenv().fireproximityprompt)
            or (type(_G.fireproximityprompt) == "function" and _G.fireproximityprompt)
        local clickFn = (type(fireclickdetector) == "function" and fireclickdetector)
            or (getgenv and type(getgenv().fireclickdetector) == "function" and getgenv().fireclickdetector)
            or (type(_G.fireclickdetector) == "function" and _G.fireclickdetector)

        for _, container in ipairs(containers) do
            for _, obj in ipairs(container:GetChildren()) do
                if isGachaNpcModel(obj) then
                    local root = obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                    if root and (root.Position - hrp.Position).Magnitude <= 35 then
                        -- Áp sát trong bán kính ProximityPrompt (<= 8 studs) để server không từ chối tương tác!
                        if (root.Position - hrp.Position).Magnitude > 10 then
                            pcall(function()
                                hrp.CFrame = root.CFrame * CFrame.new(0, 1.5, 4)
                                hrp.AssemblyLinearVelocity = Vector3.zero
                            end)
                            task.wait(0.15)
                        end
                        local triggered = false
                        local pp = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if pp and type(promptFn) == "function" then
                            pcall(function() promptFn(pp) end)
                            triggered = true
                        end
                        if not triggered then
                            local cd = obj:FindFirstChildWhichIsA("ClickDetector", true)
                            if cd and type(clickFn) == "function" then
                                pcall(function() clickFn(cd) end)
                                triggered = true
                            end
                        end
                        if triggered then
                            task.wait(0.4)
                            clickZiolesDialogueConfirm(preferFestive == true)
                            task.wait(0.45)
                            clickZiolesDialogueConfirm(preferFestive == true)
                            task.wait(0.45)
                            clickZiolesDialogueConfirm(preferFestive == true)
                            return true
                        end
                    end
                end
            end
        end
        return false
    end

    FruitStorage.FindZiolesCFrame = findLiveGachaNpcCFrame
    FruitStorage.GetZiolesFallbackCFrame = findGachaFallbackCFrame
    FruitStorage.ResetGachaTimer = function() nextGachaAllowedAt = 0 end

    FruitStorage.RollFestiveWinterGacha = function()
        local beforeFruits = snapshotOwnedFruitTools()
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 10
        local wheelGui = findWinterGachaGuiInPlayerGui()
        if not wheelGui then
            triggerNearbyZiolesPrompt(true)
            local waitUntil = os.clock() + 2.6
            while os.clock() < waitUntil and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                wheelGui = findWinterGachaGuiInPlayerGui()
                if wheelGui then break end
                clickZiolesDialogueConfirm(true)
                task.wait(0.25)
            end
        end

        local clickedSpin = false
        local detectedCooldownSec = nil
        if wheelGui then
            local rollBtn, closeBtn = nil, nil
            -- Đường dẫn chính thức v31.0.1: Winter26Gacha_Window.Frame.MainGachaUI.Main.Footer.PurchaseButton ("250 Kẹo")
            local exactBuy = wheelGui:FindFirstChild("PurchaseButton", true)
            if exactBuy and exactBuy:IsA("GuiButton") and exactBuy.Visible then
                local buyTxt = readBtnCombinedText(exactBuy)
                if buyTxt:find("250", 1, true) and not buyTxt:find("robux", 1, true) then
                    rollBtn = exactBuy
                end
            end
            for _, d in ipairs(wheelGui:GetDescendants()) do
                if d:IsA("GuiButton") and d.Visible then
                    local tLow = readBtnCombinedText(d)
                    local nLow = string.lower(d.Name)
                    local trimmedClose = tLow:gsub("^%s+", ""):gsub("%s+$", "")
                    if (not closeBtn) and (trimmedClose == "đóng" or trimmedClose == "dong" or trimmedClose == "close" or nLow == "close") then
                        closeBtn = d
                    elseif (not rollBtn) and not isSkipOrCancelText(tLow) and not tLow:find("vòng quay", 1, true)
                        and not tLow:find("xem", 1, true)
                        and tLow:find("%f[%d]250%f[%D]") and not tLow:find("robux", 1, true)
                        and (tLow:find("kẹo", 1, true) or tLow:find("keo", 1, true) or tLow:find("candy", 1, true)) then
                        rollBtn = d
                    end
                end
            end
            if not rollBtn then
                for _, d in ipairs(wheelGui:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and type(d.Text) == "string" and #d.Text >= 4 then
                        local tl = d.Text
                        local hh, mm, ss = tl:match("(%d+):(%d+):(%d+)")
                        if hh and mm and ss then
                            detectedCooldownSec = tonumber(hh) * 3600 + tonumber(mm) * 60 + tonumber(ss)
                        else
                            local m2, s2 = tl:match("(%d+):(%d+)")
                            if m2 and s2 then
                                detectedCooldownSec = tonumber(m2) * 60 + tonumber(s2)
                            elseif type(parseGachaCooldownSeconds) == "function" then
                                local parsed = parseGachaCooldownSeconds(tl)
                                if parsed and parsed > 0 then detectedCooldownSec = parsed end
                            end
                        end
                        if detectedCooldownSec and detectedCooldownSec > 0 then break end
                    end
                end
            end
            if rollBtn then
                clickedSpin = fireGuiButtonClicks(rollBtn)
                local spinWait = os.clock() + 5.2
                while os.clock() < spinWait and RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
                    task.wait(0.3)
                    if findNewFruitTool(beforeFruits) ~= nil then
                        break
                    end
                end
            end
            if closeBtn and closeBtn.Parent then
                pcall(fireGuiButtonClicks, closeBtn)
                task.wait(0.2)
            end
        end

        local wonFruit = findNewFruitTool(beforeFruits)
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
        if dismissFruitPromptDialog then pcall(dismissFruitPromptDialog) end
        if _G.AutoStoreFruit ~= false and FruitStorage.StoreNow then
            task.delay(0.6, function() FruitStorage.StoreNow(false) end)
        end
        return clickedSpin, wonFruit, (wheelGui ~= nil), detectedCooldownSec
    end

    local function rollRegularGacha(isManual)
        local now = os.clock()
        if not isManual and now < nextGachaAllowedAt then
            return false, FruitStorage.GetGachaStatus()
        end

        -- 1. Kiểm tra cấp độ tối thiểu (Blox Fruits yêu cầu cấp 50+)
        local level = getPlayerLevel()
        if level < 50 then
            lastGachaStatus = "Chưa đủ cấp 50 để random Trái (hiện tại: Lv " .. level .. ")"
            if not isManual then nextGachaAllowedAt = now + 300 end
            if isManual then notify("🎰 Chưa đủ cấp", lastGachaStatus, 5) end
            return false, lastGachaStatus
        end

        -- 2. Kiểm tra Beli ước tính (25.000 + (Lv - 50) * 150)
        local beli = getPlayerBeli()
        local estCost = 25000 + math.max(0, level - 50) * 150
        if beli < estCost then
            lastGachaStatus = string.format("Chưa đủ Beli (hiện có %s, cần khoảng %s Beli)", formatBeliAmount(beli), formatBeliAmount(estCost))
            if not isManual then nextGachaAllowedAt = now + 180 end
            if isManual then notify("🎰 Thiếu Beli", lastGachaStatus, 5) end
            return false, lastGachaStatus
        end

        -- 2B. Kiểm tra nhanh hồi chiêu 2 giờ từ server trước khi tốn công bay sang Zioles
        local _, preCheck = safeCommF("Cousin", "Check")
        local preCooldown = parseGachaCooldownSeconds(preCheck)
        if preCooldown then
            nextGachaAllowedAt = os.clock() + preCooldown + 5
            lastGachaStatus = "Đang hồi chiêu Gacha (" .. tostring(preCheck) .. ")"
            if isManual then
                notify("⏳ Đang hồi chiêu Gacha", "Còn khoảng " .. formatDuration(preCooldown) .. "\n(" .. tostring(preCheck) .. ")", 7)
            end
            return false, lastGachaStatus
        end

        -- Tạm khóa Auto Cất Trái 6 giây để kịp đọc tên trái vừa quay ra
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 6

        -- 3. Thử quay từ xa trước (CommF_ Cousin/Buy + Modules.Net Gacha)
        local beforeFruits = snapshotOwnedFruitTools()
        local beforeBeli = beli
        local _, resBuy, usedRemote = tryInvokeGachaRemotes()
        task.wait(0.75)

        local newFruit = findNewFruitTool(beforeFruits)
        local afterBeli = getPlayerBeli()
        local beliSpent = afterBeli < beforeBeli

        -- Nếu server trả về thông báo hồi chiêu ngay sau lệnh Buy -> dừng luôn, KHÔNG bay tới Zioles vô ích!
        local buyCooldown = (not newFruit and not beliSpent) and parseGachaCooldownSeconds(resBuy) or nil
        if buyCooldown then
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
            nextGachaAllowedAt = os.clock() + buyCooldown + 5
            lastGachaStatus = "Đang hồi chiêu Gacha (" .. tostring(resBuy) .. ")"
            if isManual then
                notify("⏳ Đang hồi chiêu Gacha", "Còn khoảng " .. formatDuration(buyCooldown) .. "\n(" .. tostring(resBuy) .. ")", 7)
            end
            return false, lastGachaStatus
        end

        -- 4. Blox Fruits Update 27–31 chặn random từ xa -> tự bay sát lại NPC Zioles (≤ 12 studs, áp dụng cho CẢ Thủ công lẫn Tự động 2h!) rồi thử quay + mở thoại tự động!
        if not (newFruit or beliSpent) then
            RuntimeEnv.HAOTOOL_GACHA_HOLD_UNTIL = os.clock() + 14
            if stopFarmMovement then pcall(stopFarmMovement) end
            local targetCF = findLiveGachaNpcCFrame() or findGachaFallbackCFrame()
            local hrp = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if targetCF and (not hrp or (hrp.Position - targetCF.Position).Magnitude > 14) then
                if isManual then
                    notify("🎰 Đang bay tới Zioles", "Bản game Update 31 yêu cầu đứng sát Zioles → đang tự bay tới để chọn Trái Ngẫu Nhiên...", 4)
                end
                local arrived = manualTeleportTo(targetCF)
                if arrived then
                    task.wait(0.5)
                    local liveCF = findLiveGachaNpcCFrame()
                    if liveCF and (liveCF.Position - targetCF.Position).Magnitude > 10 then
                        manualTeleportTo(liveCF)
                        task.wait(0.35)
                    end
                    RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 6
                    beforeFruits = snapshotOwnedFruitTools()
                    beforeBeli = getPlayerBeli()
                    _, resBuy, usedRemote = tryInvokeGachaRemotes()
                    task.wait(0.75)
                    newFruit = findNewFruitTool(beforeFruits)
                    afterBeli = getPlayerBeli()
                    beliSpent = afterBeli < beforeBeli
                    if not (newFruit or beliSpent) then
                        if triggerNearbyZiolesPrompt(false) then
                            task.wait(0.9)
                            newFruit = findNewFruitTool(beforeFruits)
                            afterBeli = getPlayerBeli()
                            beliSpent = afterBeli < beforeBeli
                        end
                    end
                end
            else
                if triggerNearbyZiolesPrompt(false) then
                    task.wait(0.9)
                    newFruit = findNewFruitTool(beforeFruits)
                    afterBeli = getPlayerBeli()
                    beliSpent = afterBeli < beforeBeli
                end
            end
        end

        RuntimeEnv.HAOTOOL_GACHA_HOLD_UNTIL = 0
        if beliSpent then
            nextGachaAllowedAt = os.clock() + GACHA_COOLDOWN_SECONDS
            local fruitLabel = newFruit or "Trái mới trong Balo"
            lastGachaStatus = "Đã random: " .. fruitLabel .. " (hồi chiêu 2 giờ)"
            notify("🎉 Random Trái Thành Công!", "Nhận được: " .. fruitLabel .. "\nLần random kế tiếp sau 2 giờ.", 8)
            RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
            if dismissFruitPromptDialog then pcall(dismissFruitPromptDialog) end
            if _G.AutoStoreFruit and FruitStorage.StoreNow then
                task.delay(0.8, function() FruitStorage.StoreNow(false) end)
            end
            return true, lastGachaStatus
        end

        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
        -- 5. Đọc phản hồi thực từ server & phân tích thời gian hồi chiêu thật (nếu có)
        local _, resChk = safeCommF("Cousin", "Check")
        local msg = nil
        if type(resBuy) == "string" and resBuy ~= "" then
            msg = resBuy
        elseif type(resChk) == "string" and resChk ~= "" then
            msg = resChk
        else
            msg = string.format(
                "Server Update 30 chặn quay remote (%s: Buy=%s, Check=%s). Đã tự đưa tới cạnh Zioles — hãy chạm mở thoại Zioles nếu cần (hoặc đang hồi chiêu 2h).",
                tostring(usedRemote), tostring(resBuy), tostring(resChk)
            )
        end
        lastGachaStatus = msg
        local postCooldown = parseGachaCooldownSeconds(msg)
        if postCooldown then
            nextGachaAllowedAt = os.clock() + postCooldown + 5
        elseif not isManual then
            nextGachaAllowedAt = os.clock() + 300
        end
        if isManual then
            notify("🎰 Kết quả Gacha", msg, 8)
        end
        return false, msg
    end

    FruitStorage.RollGacha = function(isManual)
        if _G.ChristmasAutoGacha then
            local msg = "Đang bật chỉ quay Festive. Đã chặn lượt Trái Ngẫu Nhiên."
            if isManual then notify("Festive Gacha", msg, 4) end
            return false, msg
        end
        return FruitStorage.WithGachaLock(rollRegularGacha, isManual)
    end

    -- ====== CỬA HÀNG TRÁI ÁC QUỶ TRỰC TIẾP TRONG MENU (XEM STOCK THƯỜNG + MIRAGE + MUA BELI + MỞ SHOP GAME) ======
    local DEALER_POS_BY_SEA = {
        [1] = Vector3.new(-655, 24, 1550),     -- Middle Town (Sea 1)
        [2] = Vector3.new(-438, 75, 286),      -- Café (Sea 2)
        [3] = Vector3.new(-290, 46, 5370),     -- Port Town (Sea 3)
    }

    local function parseFruitCatalogTable(catalog, targetList, seenNames, tagPrefix)
        if type(catalog) ~= "table" then return 0, nil end
        local totalEntries = 0
        local sampleKeys = nil
        for key, entry in pairs(catalog) do
            if type(entry) == "table" then
                totalEntries = totalEntries + 1
                if not sampleKeys then
                    local ks = {}
                    for ek, ev in pairs(entry) do
                        table.insert(ks, tostring(ek) .. "=" .. tostring(ev))
                        if #ks >= 5 then break end
                    end
                    sampleKeys = tostring(key) .. "{" .. table.concat(ks, ",") .. "}"
                end
                local isOnSale = (entry.OnSale == true)
                    or (entry.OnSale == 1)
                    or (entry.onSale == true)
                    or (entry.InStock == true)
                    or ((tonumber(entry.Stock) or 0) > 0)
                if isOnSale then
                    local rawKey = tostring(entry.Name or entry.name or entry.FruitName or (type(key) == "string" and key or ""))
                    local price = tonumber(entry.Price or entry.BeliPrice or entry.price or entry.Cost) or 0
                    if rawKey ~= "" and not seenNames[rawKey .. (tagPrefix or "")] then
                        seenNames[rawKey .. (tagPrefix or "")] = true
                        local displayName = rawKey:gsub("%-.*$", "")
                        if displayName == "" then displayName = rawKey end
                        table.insert(targetList, {
                            Key = rawKey,
                            Name = displayName,
                            Price = price,
                            Tag = tagPrefix or "",
                            IsMirage = (tagPrefix ~= nil and tagPrefix ~= ""),
                        })
                    end
                end
            end
        end
        return totalEntries, sampleKeys
    end

    FruitStorage.FetchStock = function()
        local onSale = {}
        local seenNames = {}
        local totalCatalog = 0
        local sampleDebug = nil

        -- 1. Thử lấy Stock thường: CommF_("GetFruits") và fallback CommF_("GetFruits", false)
        local ok1, cat1 = safeCommF("GetFruits")
        local n1, dbg1 = parseFruitCatalogTable(cat1, onSale, seenNames, "")
        totalCatalog = totalCatalog + n1
        sampleDebug = sampleDebug or dbg1

        if #onSale == 0 then
            local ok2, cat2 = safeCommF("GetFruits", false)
            local n2, dbg2 = parseFruitCatalogTable(cat2, onSale, seenNames, "")
            totalCatalog = totalCatalog + n2
            sampleDebug = sampleDebug or dbg2
        end

        -- 2. Quét thêm RemoteFunction GetFruits / FruitStock trong ReplicatedStorage.Modules.Net (Update 27–30) nếu CommF_ trả rỗng
        if #onSale == 0 then
            local modules = ReplicatedStorage:FindFirstChild("Modules")
            local net = modules and modules:FindFirstChild("Net")
            if net then
                for _, obj in ipairs(net:GetChildren()) do
                    if obj:IsA("RemoteFunction") then
                        local low = string.lower(obj.Name)
                        if low:find("fruit", 1, true) and (low:find("stock", 1, true) or low:find("shop", 1, true) or low:find("get", 1, true) or low:find("dealer", 1, true)) then
                            local okN, catN = pcall(function() return obj:InvokeServer() end)
                            if okN and type(catN) == "table" then
                                local nn, dbgn = parseFruitCatalogTable(catN, onSale, seenNames, "")
                                totalCatalog = totalCatalog + nn
                                sampleDebug = sampleDebug or dbgn
                                if #onSale > 0 then break end
                            end
                        end
                    end
                end
            end
        end

        -- 3. Thử lấy thêm Mirage Stock (Advanced Blox Fruit Dealer) nếu đang có Mirage trong server
        local okM, catM = safeCommF("GetFruits", true)
        if okM and type(catM) == "table" then
            local mirageList = {}
            parseFruitCatalogTable(catM, mirageList, {}, "[Mirage] ")
            for _, mItem in ipairs(mirageList) do
                if not seenNames[mItem.Key] then
                    seenNames[mItem.Key .. "[Mirage] "] = true
                    table.insert(onSale, mItem)
                end
            end
        end

        -- 4. Dự phòng cuối: đọc trực tiếp các khung trái đang mở bán trong PlayerGui.Main.FruitShopAndDealer nếu game đã nạp sẵn UI
        if #onSale == 0 then
            pcall(function()
                local pg = Player:FindFirstChildOfClass("PlayerGui")
                local mainGui = pg and pg:FindFirstChild("Main")
                local fsd = mainGui and mainGui:FindFirstChild("FruitShopAndDealer")
                local scroll = fsd and fsd:FindFirstChild("ScrollingFrame", true)
                if scroll then
                    for _, itemFrame in ipairs(scroll:GetChildren()) do
                        if itemFrame:IsA("GuiObject") and itemFrame.Name ~= "UIListLayout" and itemFrame.Name ~= "UIGridLayout" then
                            local inStock = false
                            local priceNum = 0
                            for _, desc in ipairs(itemFrame:GetDescendants()) do
                                if desc:IsA("TextLabel") or desc:IsA("TextButton") then
                                    local txt = tostring(desc.Text or "")
                                    local low = string.lower(txt)
                                    if low:find("in stock", 1, true) or low:find("còn hàng", 1, true) or low:find("đang bán", 1, true) then
                                        inStock = true
                                    end
                                    local digits = txt:gsub("[^%d]", "")
                                    if txt:find("%$") and #digits >= 4 then
                                        priceNum = tonumber(digits) or priceNum
                                    end
                                end
                            end
                            if inStock and not seenNames[itemFrame.Name] then
                                seenNames[itemFrame.Name] = true
                                table.insert(onSale, {Key = itemFrame.Name, Name = itemFrame.Name, Price = priceNum, Tag = ""})
                            end
                        end
                    end
                end
            end)
        end

        table.sort(onSale, function(a, b)
            if a.Tag ~= b.Tag then return a.Tag < b.Tag end
            if a.Price ~= b.Price then return a.Price < b.Price end
            return a.Name < b.Name
        end)

        local labels, labelToName, labelToEntry, lines = {}, {}, {}, {}
        for _, item in ipairs(onSale) do
            local priceText = item.Price > 0 and (formatBeliAmount(item.Price) .. " Beli") or "Đang bán"
            local label = string.format("%s%s — %s", item.Tag, item.Name, priceText)
            table.insert(labels, label)
            labelToName[label] = item.Key
            labelToEntry[label] = item
            table.insert(lines, "• " .. label)
        end

        local summary
        if #lines > 0 then
            summary = "Đang bán " .. #lines .. " trái bằng Beli (trái [Mirage] chỉ mua được khi server có Đảo Mirage):\n" .. table.concat(lines, "\n")
        elseif totalCatalog > 0 then
            summary = "Server trả về " .. totalCatalog .. " trái nhưng không thấy cờ OnSale (mẫu: " .. tostring(sampleDebug) .. ")."
        else
            summary = "Server chưa trả về danh sách Stock (CommF_ GetFruits=" .. tostring(cat1) .. "). Hãy bấm 'Bay tới NPC Blox Fruit Dealer' để mở trực tiếp!"
        end
        if #labels == 0 then
            labels = {"(Chưa có trái đang bán — bấm Làm mới)"}
        end
        return {
            Count = #onSale,
            Summary = summary,
            Labels = labels,
            LabelToName = labelToName,
            LabelToEntry = labelToEntry,
            Items = onSale,
        }
    end

    FruitStorage.BuyStockFruit = function(fruitOrEntry)
        local fruitKey, displayName, isMirage = nil, nil, false
        if type(fruitOrEntry) == "table" then
            fruitKey = fruitOrEntry.Key
            displayName = fruitOrEntry.Name or fruitOrEntry.Key
            isMirage = fruitOrEntry.IsMirage == true
        elseif type(fruitOrEntry) == "string" then
            fruitKey = fruitOrEntry
            displayName = fruitOrEntry
        end

        if type(fruitKey) ~= "string" or fruitKey == "" or fruitKey:find("Chưa có trái", 1, true) then
            notify("🛒 Cửa hàng trái", "Hãy bấm 'Xem / Làm mới Stock' rồi chọn đúng 1 trái đang bán trước.", 4)
            return false
        end

        if isMirage then
            local map = workspace:FindFirstChild("Map")
            local origin = workspace:FindFirstChild("_WorldOrigin")
            local locs = origin and origin:FindFirstChild("Locations")
            local hasMirage = (map and (map:FindFirstChild("MysticIsland") or map:FindFirstChild("Mirage Island")))
                or (locs and (locs:FindFirstChild("Mirage Island") or locs:FindFirstChild("MysticIsland")))
            if not hasMirage then
                notify("⚠️ Chưa có Đảo Mirage", "Trái [Mirage] " .. tostring(displayName) .. " chỉ mua được khi server đang có Đảo Mirage (Advanced Fruit Dealer)!", 7)
                return false
            end
        end

        local beforeBeli = getPlayerBeli()
        local ok, res = safeCommF("PurchaseRawFruit", fruitKey, isMirage)
        task.wait(0.6)
        local afterBeli = getPlayerBeli()
        if afterBeli < beforeBeli then
            notify("✅ Mua Trái Thành Công!", "Đã mua & trang bị " .. tostring(displayName) .. " (" .. fruitKey .. ") (-" .. formatBeliAmount(beforeBeli - afterBeli) .. " Beli).", 7)
            return true
        end

        local msg = (type(res) == "string" and res ~= "" and res)
            or ("Không mua được " .. tostring(displayName) .. " (" .. tostring(res) .. ") — có thể hết stock, không đủ Beli, đang ăn đúng trái đó hoặc server yêu cầu đứng cạnh Dealer.")
        notify("🛒 Kết quả mua " .. tostring(displayName), tostring(msg), 7)
        return false
    end

    FruitStorage.OpenNativeShop = function()
        local opened = false
        local stock = FruitStorage.FetchStock()
        -- 1. Thử mở bằng Controller UI chính chủ của Blox Fruits (để game tự nạp danh sách Stock thật!)
        pcall(function()
            local controllers = ReplicatedStorage:FindFirstChild("Controllers")
            local uiCtrl = controllers and controllers:FindFirstChild("UI")
            local shopMod = (uiCtrl and (uiCtrl:FindFirstChild("FruitShop") or uiCtrl:FindFirstChild("FruitShopAndDealer")))
                or (controllers and controllers:FindFirstChild("FruitShop", true))
            if shopMod and shopMod:IsA("ModuleScript") then
                local okReq, ctrl = pcall(require, shopMod)
                if okReq and type(ctrl) == "table" then
                    for _, fnName in ipairs({"Open", "OpenShop", "Show", "Toggle"}) do
                        if type(ctrl[fnName]) == "function" then
                            local okOpen = pcall(function() ctrl[fnName](ctrl, false) end)
                            if okOpen then
                                opened = true
                                break
                            end
                        end
                    end
                end
            end
        end)
        -- 2. Dự phòng mở trực tiếp GuiObject FruitShopAndDealer trong PlayerGui
        if not opened then
            pcall(function()
                local pGui = Player:FindFirstChildOfClass("PlayerGui")
                local mainGui = pGui and pGui:FindFirstChild("Main")
                if mainGui then
                    local fsd = mainGui:FindFirstChild("FruitShopAndDealer")
                    if fsd then
                        if fsd:IsA("GuiObject") then
                            fsd.Visible = true
                            opened = true
                        end
                        local innerShop = fsd:FindFirstChild("Shop")
                        if innerShop and innerShop:IsA("GuiObject") then
                            innerShop.Visible = true
                            opened = true
                        end
                    end
                end
            end)
        end
        return opened, stock
    end

    FruitStorage.TeleportToDealer = function()
        if _G.AutoFarmLevel then
            _G.AutoFarmLevel = false
            local opt = Fluent and Fluent.Options and Fluent.Options.AutoFarmLevel
            if opt and opt.SetValue then pcall(function() opt:SetValue(false) end) end
        end
        notify("🛒 Blox Fruit Dealer", "Đang bay tới NPC bán Trái Ác Quỷ (Biển " .. WorldSea .. ")...", 3)
        task.spawn(function()
            local fallback = DEALER_POS_BY_SEA[WorldSea] or DEALER_POS_BY_SEA[1]
            local livePos = WorldResolver.FindExactNamedNpcPos("Blox Fruit Dealer", fallback)
            local arrived = manualTeleportTo(CFrame.new((livePos or fallback) + Vector3.new(0, 4, 4)))
            if arrived then
                task.wait(0.45)
                local streamed = WorldResolver.FindExactNamedNpcPos("Blox Fruit Dealer", fallback)
                if streamed and (streamed - (livePos or fallback)).Magnitude > 18 then
                    manualTeleportTo(CFrame.new(streamed + Vector3.new(0, 4, 4)))
                end
            end
            notify(arrived and "✅ Đã tới Blox Fruit Dealer" or "⚠️ Di chuyển bị gián đoạn", "Bạn có thể nói chuyện trực tiếp hoặc mua ngay trong menu.", 4)
        end)
    end
end)()

-- ====== Tự nhập mã x2 EXP / đặt lại chỉ số ======
local RewardCodes = {}
do
-- Danh sách đối chiếu ngày 31/07/2026; game tự bỏ qua mã đã dùng hoặc hết hạn.
local ActiveExpCodes = {
    "EASTEREXP", "LIGHTNINGABUSE", "KITTGAMING", "SUB2FER999",
    "ENYU_IS_PRO", "MAGICBUS", "JCWK", "STARCODEHEO", "BLUXXY",
    "SUB2GAMERROBOT_EXP1", "SUB2NOOBMASTER123", "SUB2DAIGROCK",
    "AXIORE", "TANTAIGAMING", "STRAWHATMAINE", "SUB2OFFICIALNOOBIE",
    "THEGREATACE", "SUB2CAPTAINMAUI",
}
local ActiveResetCodes = {
    "KITT_RESET", "SUB2GAMERROBOT_RESET1", "SUB2UNCLEKIZARU",
}

local redeemAttemptedByCode = {}
local codeCategoryAttempted = {exp = false, reset = false}
local redeemBatchBusy = false
local lastCodeStatus = "Chưa nhập mã"

local function redeemRewardCode(code)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local redeem = remotes and remotes:FindFirstChild("Redeem")
    if not redeem then return false, "Không tìm thấy hệ thống nhập mã." end

    if redeem:IsA("RemoteFunction") then
        local ok, result = pcall(function() return redeem:InvokeServer(code) end)
        return ok, result
    end
    if redeem:IsA("RemoteEvent") then
        local ok, result = pcall(function()
            redeem:FireServer(code)
            return "Đã gửi"
        end)
        return ok, result
    end
    return false, "Remote nhập mã không hợp lệ."
end

local function redeemCodeBatch(codes, label, force)
    if redeemBatchBusy then return false, "Hệ thống đang nhập nhóm mã khác." end
    redeemBatchBusy = true

    local submitted, accepted, rejected, failed = 0, 0, 0, 0
    for _, code in ipairs(codes) do
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
        if force or not redeemAttemptedByCode[code] then
            redeemAttemptedByCode[code] = true
            submitted = submitted + 1
            local ok, result = redeemRewardCode(code)
            if ok then
                local resultText = string.lower(tostring(result or ""))
                if string.find(resultText, "already", 1, true)
                    or string.find(resultText, "invalid", 1, true)
                    or string.find(resultText, "expired", 1, true) then
                    rejected = rejected + 1
                else
                    accepted = accepted + 1
                end
            else
                failed = failed + 1
            end
            task.wait(0.18)
        end
    end

    redeemBatchBusy = false
    lastCodeStatus = string.format(
        "%s: gửi %d • nhận %d • đã dùng/hết hạn %d • lỗi %d",
        label, submitted, accepted, rejected, failed
    )
    notify("Nhập mã " .. label, lastCodeStatus, 6)
    return true, lastCodeStatus
end

task.spawn(function()
    local teamWaitStarted = os.clock()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken
        and Player.Team == nil and os.clock() - teamWaitStarted < 20 do
        task.wait(0.5)
    end
    task.wait(1)

    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if _G.AutoRedeemExpCodes and not codeCategoryAttempted.exp then
            codeCategoryAttempted.exp = true
            redeemCodeBatch(ActiveExpCodes, "x2 EXP", false)
        elseif _G.AutoRedeemResetCodes and not codeCategoryAttempted.reset then
            codeCategoryAttempted.reset = true
            redeemCodeBatch(ActiveResetCodes, "đặt lại chỉ số", false)
        end
        task.wait(1)
    end
end)

RewardCodes.SetPending = function(category)
    if category == "exp" or category == "reset" then
        codeCategoryAttempted[category] = false
    end
end
RewardCodes.RedeemExp = function(force)
    return redeemCodeBatch(ActiveExpCodes, "x2 EXP", force == true)
end
RewardCodes.RedeemReset = function(force)
    return redeemCodeBatch(ActiveResetCodes, "đặt lại chỉ số", force == true)
end
end

-- ====== Tự chọn phe khi vào game / đổi máy chủ ======
local normalizedPreferredTeam, teamIsSelected, choosePreferredTeam
;(function()
local lastTeamAttempt = 0

function normalizedPreferredTeam()
    return _G.PreferredTeam == "Marines" and "Marines" or "Pirates"
end

function teamIsSelected()
    return Player.Team ~= nil and Player.Neutral == false
end

function choosePreferredTeam(force)
    if not force and not _G.AutoChooseTeam then
        return false, "Tự chọn phe đang tắt."
    end
    if teamIsSelected() and not force then
        return true, "Nhân vật đã có phe."
    end

    local now = os.clock()
    if not force and now - lastTeamAttempt < 1 then
        return false, "Đang chờ lần thử kế tiếp."
    end
    lastTeamAttempt = now

    local picker = RuntimeEnv.HAOTOOL_STARTUP_TEAM_PICKER
    if type(picker) == "function" then
        local ok, selected, message = pcall(picker, normalizedPreferredTeam(), false)
        if ok then return selected == true, tostring(message or "") end
    end

    return false, "Đang chờ màn hình chọn phe Blox Fruits tải xong..."
end

RuntimeEnv.HAOTOOL_TEAM_CONTROLLER_READY = true
task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        if _G.AutoChooseTeam and not teamIsSelected() then
            choosePreferredTeam(false)
            task.wait(2.5)
        else
            task.wait(3.0)
        end
    end
end)
end)()
-- ====== Raid helpers: Fruit Raid (RaidSummon2 + trái rẻ) & Law Raid / Order (RaidSummon) ======
local isInRaid, startSelectedRaid, getNextRaidIslandCFrame, stepLawRaid
;(function()
local lastRaidStartAttempt = 0
local lastRaidCapabilityWarning = 0

-- Bảng giá trái rẻ tiền sắp xếp tăng dần (tuyệt đối < 1.000.000 Beli — KHÔNG BAO GIỜ đụng trái hiếm / Mythical / ≥ 1M!)
local CHEAP_RAID_FRUITS = {
    {Key = "rocket",  Names = {"rocket", "kilo"},          Price = 5000,   Label = "Rocket (5k)"},
    {Key = "spin",    Names = {"spin"},                    Price = 7500,   Label = "Spin (7.5k)"},
    {Key = "blade",   Names = {"blade", "chop"},           Price = 30000,  Label = "Blade/Chop (30k)"},
    {Key = "spring",  Names = {"spring"},                  Price = 60000,  Label = "Spring (60k)"},
    {Key = "bomb",    Names = {"bomb"},                    Price = 80000,  Label = "Bomb (80k)"},
    {Key = "smoke",   Names = {"smoke"},                   Price = 100000, Label = "Smoke (100k)"},
    {Key = "spike",   Names = {"spike"},                   Price = 180000, Label = "Spike (180k)"},
    {Key = "flame",   Names = {"flame"},                   Price = 250000, Label = "Flame (250k)"},
    {Key = "eagle",   Names = {"eagle", "falcon"},         Price = 300000, Label = "Eagle/Falcon (300k)"},
    {Key = "ice",     Names = {"ice"},                     Price = 350000, Label = "Ice (350k)"},
    {Key = "sand",    Names = {"sand"},                    Price = 420000, Label = "Sand (420k)"},
    {Key = "dark",    Names = {"dark"},                    Price = 500000, Label = "Dark (500k)"},
    {Key = "diamond", Names = {"diamond"},                 Price = 600000, Label = "Diamond (600k)"},
    {Key = "light",   Names = {"light"},                   Price = 650000, Label = "Light (650k)"},
    {Key = "rubber",   Names = {"rubber"},                  Price = 750000, Label = "Rubber (750k)"},
    {Key = "creation", Names = {"creation", "barrier"},     Price = 800000, Label = "Creation/Barrier (800k)"},
    {Key = "ghost",    Names = {"ghost", "revive"},         Price = 940000, Label = "Ghost (940k)"},
    {Key = "magma",   Names = {"magma"},                   Price = 960000, Label = "Magma (960k)"},
}

local RAID_LAB_CFRAMES = {
    [2] = CFrame.new(-6438.735, 250.645, -4501.506), -- Hot & Cold Raid Lab (Sea 2)
    [3] = CFrame.new(-5057.146, 314.541, -2934.799), -- Castle on the Sea Raid Lab (Sea 3)
}

local function matchCheapFruitTier(rawName, maxPrice)
    if type(rawName) ~= "string" or rawName == "" then return nil end
    local baseFn = RuntimeEnv.HAOTOOL_FRUIT_BASE_FN
    local canonicalBase = type(baseFn) == "function" and baseFn(rawName) or ""
    local low = string.lower(rawName)
    for _, tier in ipairs(CHEAP_RAID_FRUITS) do
        if tier.Price <= maxPrice then
            if canonicalBase ~= "" and tier.Key == canonicalBase then
                return tier
            end
            for _, alias in ipairs(tier.Names) do
                if string.find(low, alias, 1, true) then
                    return tier
                end
            end
        end
    end
    return nil
end

local function isRaidPhysicalFruitTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    if tool:FindFirstChild("EatRemote") then return true end
    local low = string.lower(tool.Name or "")
    return string.find(low, "fruit", 1, true) ~= nil or string.find(low, "trái", 1, true) ~= nil
end

local function findCheapestHeldFruit(maxPrice)
    local bestTool, bestTier = nil, nil
    local containers = {Player:FindFirstChildOfClass("Backpack"), Player.Character}
    for _, container in ipairs(containers) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if isRaidPhysicalFruitTool(item) then
                    local tier = matchCheapFruitTier(item.Name, maxPrice)
                    if tier and (not bestTier or tier.Price < bestTier.Price) then
                        bestTool = item
                        bestTier = tier
                    end
                end
            end
        end
    end
    return bestTool, bestTier
end

local function prepareCheapestFruitForRaid()
    -- Khóa cứng trần giá ≤ 960.000 Beli (tuyệt đối không dùng trái ≥ 1M Beli)
    local maxPrice = math.min(tonumber(_G.RaidMaxFruitPrice) or 600000, 960000)

    -- 1. Ưu tiên dùng trái rẻ nhất đang có sẵn trên người / balo
    local heldTool, heldTier = findCheapestHeldFruit(maxPrice)
    if heldTool and heldTier then
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
        return heldTool, heldTier, false
    end

    -- 2. Rút trái rẻ tiền nhất trong túi đồ (getInventory / getInventoryFruits) theo thứ tự giá tăng dần
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if not commF or not commF:IsA("RemoteFunction") then return nil, nil, false end

    local bestInvName, bestTier = nil, nil
    local function scanInventoryTable(tbl)
        if type(tbl) ~= "table" then return end
        for key, entry in pairs(tbl) do
            local eName = nil
            local isFruitEntry = true
            if type(entry) == "table" then
                eName = entry.Name or entry.name or entry.FruitName
                if entry.Type and entry.Type ~= "Blox Fruit" then
                    isFruitEntry = false
                end
                local cnt = tonumber(entry.Count)
                if cnt and cnt <= 0 then
                    isFruitEntry = false
                end
            elseif type(entry) == "string" then
                eName = entry
            elseif type(key) == "string" then
                eName = key
            end
            if isFruitEntry and eName then
                local tier = matchCheapFruitTier(eName, maxPrice)
                if tier and (not bestTier or tier.Price < bestTier.Price) then
                    bestInvName = eName
                    bestTier = tier
                end
            end
        end
    end

    local ok1, inv1 = safeCommF("getInventory")
    if ok1 then scanInventoryTable(inv1) end
    if not bestInvName then
        local ok2, inv2 = safeCommF("getInventoryFruits")
        if ok2 then scanInventoryTable(inv2) end
    end

    if bestInvName and bestTier then
        -- Tạm dừng Auto Store Fruit 18 giây để trái vừa rút không bị cất ngược lại kho trước khi đổi Chip Raid!
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
        pcall(function() commF:InvokeServer("LoadFruit", bestInvName) end)
        task.wait(0.6)
        local loadedTool, loadedTier = findCheapestHeldFruit(maxPrice)
        if not loadedTool then
            local shortName = bestInvName:gsub("%-.*$", "")
            if shortName ~= bestInvName and shortName ~= "" then
                pcall(function() commF:InvokeServer("LoadFruit", shortName) end)
                task.wait(0.55)
                loadedTool, loadedTier = findCheapestHeldFruit(maxPrice)
            end
        end
        if loadedTool then
            return loadedTool, loadedTier or bestTier, true
        end
    end

    return nil, nil, false
end

local function isGuiActuallyVisible(guiObj)
    if not guiObj then return false end
    local curr = guiObj
    while curr and curr ~= Player and curr.ClassName ~= "PlayerGui" do
        if curr:IsA("LayerCollector") then
            if not curr.Enabled then return false end
        elseif curr:IsA("GuiObject") then
            if not curr.Visible then return false end
        end
        curr = curr.Parent
    end
    return true
end

local function extractRaidTimerText(obj)
    if not obj then return "" end
    if (obj:IsA("TextLabel") or obj:IsA("TextBox") or obj:IsA("TextButton"))
        and type(obj.Text) == "string" and string.find(obj.Text, "%d+:%d+") then
        return obj.Text
    end
    for _, desc in ipairs(obj:GetDescendants()) do
        if (desc:IsA("TextLabel") or desc:IsA("TextBox")) and isGuiActuallyVisible(desc)
            and type(desc.Text) == "string" and string.find(desc.Text, "%d+:%d+") then
            return desc.Text
        end
    end
    return ""
end

local function getLocationPartPos(loc)
    if not loc then return nil end
    if loc:IsA("BasePart") then return loc.Position, loc.CFrame end
    if loc:IsA("Model") then
        local p = loc.PrimaryPart or loc:FindFirstChildWhichIsA("BasePart", true)
        if p then return p.Position, p.CFrame end
    end
    return nil, nil
end

local function isInAwakeningRoom()
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local npcs = workspace:FindFirstChild("NPCs")
    local entity = npcs and npcs:FindFirstChild("Mysterious Entity")
    if entity then
        local ePos = getLocationPartPos(entity)
        if ePos and (hrp.Position - ePos).Magnitude <= 260 then
            return true
        end
    end
    return false
end

-- Thu thập ĐÚNG cụm Đảo Raid 1..5 gần nhân vật nhất từ CẢ _WorldOrigin.Locations lẫn Map.RaidMap.
-- Khắc phục hoàn toàn lỗi FindFirstChild("Island N") lấy nhầm marker của Raid cũ / người chơi khác cách > 5000 studs!
local function collectMyRaidIslands(playerPos, maxDist)
    local byIdx = {}
    local bestDistByIdx = {}
    local limit = maxDist or 5500

    local function scanContainer(container)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do
            local idxStr = tostring(child.Name):match("^Island%s*(%d+)$")
            local idx = idxStr and tonumber(idxStr)
            if idx and idx >= 1 and idx <= 5 then
                local pos, cf = getLocationPartPos(child)
                if pos and cf then
                    local d = playerPos and (playerPos - pos).Magnitude or 0
                    if d <= limit and (not bestDistByIdx[idx] or d < bestDistByIdx[idx]) then
                        bestDistByIdx[idx] = d
                        byIdx[idx] = {Index = idx, Pos = pos, CFrame = cf, Dist = d}
                    end
                end
            end
        end
    end

    local origin = workspace:FindFirstChild("_WorldOrigin")
    scanContainer(origin and origin:FindFirstChild("Locations"))
    local map = workspace:FindFirstChild("Map")
    scanContainer(map and map:FindFirstChild("RaidMap"))

    return byIdx
end

local lastVisitedRaidIslandIdx = 0
local lastRaidSweepIdx = 0

function isInRaid()
    -- Nếu vừa xong Đảo 5 và bị dịch chuyển sang Phòng Thức Tỉnh -> KHÔNG còn trong khu Đột kích!
    if isInAwakeningRoom() then return false end

    -- 1. Kiểm tra đồng hồ RaidTimer phải THỰC SỰ hiển thị trên màn hình & còn thời gian (> 00:00)
    local pGui = Player:FindFirstChild("PlayerGui")
    local mainGui = pGui and pGui:FindFirstChild("Main")
    local raidTimer = mainGui and mainGui:FindFirstChild("RaidTimer", true)
    if raidTimer and isGuiActuallyVisible(raidTimer) then
        local txt = extractRaidTimerText(raidTimer)
        local mins, secs = txt:match("(%d+):(%d+)")
        if mins and secs and ((tonumber(mins) or 0) * 60 + (tonumber(secs) or 0)) > 0 then
            return true
        end
    end

    -- 2. Kiểm tra vị trí vật lý gần các đảo Raid của CHÍNH MÌNH (Island 1..5 trong Locations hoặc Map.RaidMap):
    -- Loại trừ khu vực Phòng Lab / bản đồ chính (≤ 1200 studs quanh Raid Lab).
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local labCF = RAID_LAB_CFRAMES[WorldSea]
    if labCF and (hrp.Position - labCF.Position).Magnitude <= 1200 then
        return false
    end

    local myIslands = collectMyRaidIslands(hrp.Position, 2600)
    for idx = 1, 5 do
        if myIslands[idx] then
            return true
        end
    end
    return false
end
RuntimeEnv.HAOTOOL_IS_IN_RAID_FN = isInRaid

function getNextRaidIslandCFrame(emptySeconds)
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local playerPos = hrp and hrp.Position
    if not playerPos then return nil, nil end

    -- Quét toàn bộ Island 1..5 thuộc cụm Raid của mình (tới 6500 studs vì 5 đảo nối tiếp dài ~5000–6000 studs!)
    local myIslands = collectMyRaidIslands(playerPos, 6500)
    if not next(myIslands) then return nil, nil end

    -- Xác định đảo hiện tại nhân vật đang đứng gần nhất (≤ 450 studs)
    local curIdx, curDist = nil, math.huge
    local highestIdx = 0
    for idx = 1, 5 do
        local info = myIslands[idx]
        if info then
            if idx > highestIdx then highestIdx = idx end
            if info.Dist < curDist then
                curDist = info.Dist
                curIdx = idx
            end
        end
    end
    local onIslandIdx = (curIdx and curDist <= 450) and curIdx or nil
    if onIslandIdx and onIslandIdx > lastVisitedRaidIslandIdx then
        lastVisitedRaidIslandIdx = onIslandIdx
    end

    local baseIdx = onIslandIdx or lastVisitedRaidIslandIdx

    -- Chờ nhẹ 1.2s trên đảo hiện tại (tránh vừa đáp xuống Đảo 1/2/3/4 đã bay đi trước khi đợt quái kịp xuất hiện!)
    if onIslandIdx and (tonumber(emptySeconds) or 0) < 1.2 then
        return myIslands[onIslandIdx].CFrame, onIslandIdx
    end

    -- 1. Ưu tiên đi tuần tự sang Đảo kế tiếp (baseIdx + 1 → 5):
    -- Nếu 5 đảo cùng tồn tại sẵn: đi đúng thứ tự 1 → 2 → 3 → 4 → 5 (không nhảy cóc sang Đảo 5 trống!).
    -- Nếu đảo mở dần từng cái: khi xong Đảo 1 thì Đảo 2 vừa spawn cũng chính là baseIdx + 1!
    for nextIdx = math.max(1, baseIdx + 1), 5 do
        if myIslands[nextIdx] then
            return myIslands[nextIdx].CFrame, nextIdx
        end
    end

    -- 2. Nếu đã đứng ở đảo cao nhất hiện có (hoặc chưa tới đảo nào):
    -- Nếu trống quái quá 5s và còn đảo khác trong cụm (phòng trường hợp sót 1 quái ở đảo trước) -> đảo vòng kiểm tra lại!
    if (tonumber(emptySeconds) or 0) >= 5.0 then
        for step = 1, 5 do
            lastRaidSweepIdx = (lastRaidSweepIdx % 5) + 1
            if myIslands[lastRaidSweepIdx] and lastRaidSweepIdx ~= onIslandIdx then
                return myIslands[lastRaidSweepIdx].CFrame, lastRaidSweepIdx
            end
        end
    end

    if highestIdx > 0 and myIslands[highestIdx] then
        return myIslands[highestIdx].CFrame, highestIdx
    end
    return nil, nil
end

local function findRaidMob()
    local enemies = workspace:FindFirstChild("Enemies")
    if not enemies then return nil end
    local char = Player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local playerPos = hrp and hrp.Position
    if not playerPos then return nil end

    -- Thu thập vị trí cụm đảo Raid của chính mình (≤ 6500 studs) để lọc CHỈ quái trong Raid, KHÔNG bao giờ khóa nhầm quái ở bản đồ chính!
    local myIslands = collectMyRaidIslands(playerPos, 6500)
    local raidIslandPositions = {}
    for idx = 1, 5 do
        if myIslands[idx] then
            table.insert(raidIslandPositions, myIslands[idx].Pos)
        end
    end

    local ghostTable = RuntimeEnv.HAOTOOL_GHOST_MOBS
    local now = os.clock()
    local bestMob, bestDist = nil, math.huge
    for _, mob in ipairs(enemies:GetChildren()) do
        local ghostUntil = ghostTable and ghostTable[mob]
        local hum = mob:FindFirstChildOfClass("Humanoid")
        local mobRoot = mob:FindFirstChild("HumanoidRootPart")
        if (not ghostUntil or now >= ghostUntil) and hum and hum.Health > 0 and mobRoot then
            local head = mob:FindFirstChild("Head")
            local torso = mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Torso")
            local okState, st = pcall(function() return hum:GetState() end)
            local corpseBroken = (okState and st == Enum.HumanoidStateType.Dead)
                or (head and head:IsA("BasePart") and (head.Transparency >= 0.95 or (head.Position - mobRoot.Position).Magnitude >= 16))
                or (torso and torso:IsA("BasePart") and torso.Transparency >= 0.95)
            if not corpseBroken then
                local distPlayer = (mobRoot.Position - playerPos).Magnitude
                local inRaidZone = distPlayer <= 1500
                if not inRaidZone and #raidIslandPositions > 0 then
                    for _, islPos in ipairs(raidIslandPositions) do
                        if (mobRoot.Position - islPos).Magnitude <= 950 then
                            inRaidZone = true
                            break
                        end
                    end
                end
                if inRaidZone and distPlayer < bestDist then
                    bestDist = distPlayer
                    bestMob = mob
                end
            end
        end
    end
    return bestMob
end
RuntimeEnv.HAOTOOL_FIND_RAID_MOB_FN = findRaidMob

local function findRaidChipTool()
    local isSpecFn = RuntimeEnv.HAOTOOL_IS_SPECIAL_CHIP_FN
    local stripFn = RuntimeEnv.HAOTOOL_STRIP_VI_FN
    for _, container in ipairs({Player.Character, Player:FindFirstChild("Backpack")}) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    if type(isSpecFn) == "function" then
                        if isSpecFn(item) then return item end
                    else
                        local norm = type(stripFn) == "function" and stripFn(item.Name or "") or string.lower(item.Name or "")
                        -- Fruit Raid dùng "Special Microchip" / "Vi Mạch Đặc Biệt" (phân biệt rõ với "Microchip" của Law Raid!)
                        if (string.find(norm, "special", 1, true) and string.find(norm, "microchip", 1, true))
                            or ((string.find(norm, "vi mach", 1, true) or string.find(norm, "chip", 1, true)) and string.find(norm, "dac biet", 1, true)) then
                            return item
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function hasRaidChip()
    return findRaidChipTool() ~= nil
end
RuntimeEnv.HAOTOOL_HAS_RAID_CHIP_FN = hasRaidChip

local function findLawMicrochipTool()
    local isSpecFn = RuntimeEnv.HAOTOOL_IS_SPECIAL_CHIP_FN
    local stripFn = RuntimeEnv.HAOTOOL_STRIP_VI_FN
    for _, container in ipairs({Player.Character, Player:FindFirstChild("Backpack")}) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local isSpec = type(isSpecFn) == "function" and isSpecFn(item) or false
                    if not isSpec then
                        local norm = type(stripFn) == "function" and stripFn(item.Name or "") or string.lower(item.Name or "")
                        if (string.find(norm, "microchip", 1, true) or string.find(norm, "vi mach", 1, true))
                            and (not string.find(norm, "special", 1, true))
                            and (not string.find(norm, "dac biet", 1, true)) then
                            return item
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function hasLawMicrochip()
    return findLawMicrochipTool() ~= nil
end

local function getClickDetectorFn()
    if type(fireclickdetector) == "function" then return fireclickdetector end
    if getgenv and type(getgenv().fireclickdetector) == "function" then return getgenv().fireclickdetector end
    if type(_G.fireclickdetector) == "function" then return _G.fireclickdetector end
    return nil
end

local raidPodIndex = 0
local raidStartBusy = false
local raidLaunchingUntil = 0
RuntimeEnv.HAOTOOL_IS_RAID_LAUNCHING_FN = function()
    return raidStartBusy or (os.clock() < raidLaunchingUntil)
end

local function findFruitRaidObjects()
    local map = workspace:FindFirstChild("Map")
    local raidSummon2 = nil
    if map then
        if WorldSea == 2 then
            local ci = map:FindFirstChild("CircleIsland")
            raidSummon2 = ci and ci:FindFirstChild("RaidSummon2")
        elseif WorldSea == 3 then
            local bc = map:FindFirstChild("Boat Castle")
            raidSummon2 = bc and bc:FindFirstChild("RaidSummon2")
        end
    end
    -- Fallback chỉ tìm đúng RaidSummon2 (Fruit Raid) — TUYỆT ĐỐI KHÔNG lấy RaidSummon (Law / Order Raid)!
    if not raidSummon2 and map then
        raidSummon2 = map:FindFirstChild("RaidSummon2", true)
    end
    if not raidSummon2 then
        -- Tránh quét toàn bộ workspace:GetDescendants() (gây tăng vọt RAM trên Mobile) -> chỉ kiểm tra từng thư mục cấp 1 trong Map!
        if map then
            for _, island in ipairs(map:GetChildren()) do
                local rs2 = island:FindFirstChild("RaidSummon2")
                if rs2 then
                    raidSummon2 = rs2
                    break
                end
            end
        end
        if not raidSummon2 then
            return nil, {}, nil
        end
    end

    local btnFolder = raidSummon2:FindFirstChild("Button")
    local btnMain = btnFolder and (btnFolder:FindFirstChild("Main") or btnFolder)
    local detector = (btnMain and btnMain:FindFirstChildWhichIsA("ClickDetector", true))
        or raidSummon2:FindFirstChildWhichIsA("ClickDetector", true)
    local btnPart = (detector and detector.Parent and detector.Parent:IsA("BasePart") and detector.Parent)
        or (btnMain and btnMain:IsA("BasePart") and btnMain)
        or (btnMain and btnMain:FindFirstChildWhichIsA("BasePart", true))

    -- Thu thập các sàn buồng kính (Pod floor) thuộc RaidSummon2 (nằm ngang tầm nút bấm, loại trừ nóc trần)
    local podParts = {}
    local refY = btnPart and btnPart.Position.Y or nil
    local function collectPods(namedOnly)
        for _, obj in ipairs(raidSummon2:GetDescendants()) do
            if obj:IsA("BasePart") and (not btnFolder or not obj:IsDescendantOf(btnFolder)) then
                local yOk = (not refY) or (obj.Position.Y <= refY + 3.5 and obj.Position.Y >= refY - 14)
                local sizeOk = obj.Size.X >= 3 and obj.Size.Z >= 3 and obj.Size.Y <= 5
                if yOk and sizeOk then
                    local low = string.lower(obj.Name)
                    local isNamed = string.find(low, "circle", 1, true)
                        or string.find(low, "pad", 1, true)
                        or string.find(low, "platform", 1, true)
                        or string.find(low, "pod", 1, true)
                        or string.find(low, "floor", 1, true)
                        or string.find(low, "entrance", 1, true)
                    if (not namedOnly) or isNamed then
                        local dup = false
                        for _, existing in ipairs(podParts) do
                            if (existing.Position - obj.Position).Magnitude < 3.5 then
                                dup = true
                                break
                            end
                        end
                        if not dup then
                            table.insert(podParts, obj)
                        end
                    end
                end
            end
        end
    end
    collectPods(true)
    if #podParts == 0 then collectPods(false) end

    if btnPart and #podParts > 1 then
        table.sort(podParts, function(a, b)
            return (a.Position - btnPart.Position).Magnitude < (b.Position - btnPart.Position).Magnitude
        end)
    end
    return detector, podParts, btnPart
end

local function purchaseRaidChip(manualTrigger)
    if hasRaidChip() then return true end

    local usedTier = nil
    local cheapTool = nil
    local loadedFromInv = false
    if _G.UseCheapFruitForRaid then
        cheapTool, usedTier, loadedFromInv = prepareCheapestFruitForRaid()
    end

    local char = Player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    -- QUAN TRỌNG: Trong Blox Fruits, đổi trái vật lý lấy Chip Raid (bỏ qua hồi chiêu 2h Beli) yêu cầu CẦM TRÁI TRÊN TAY trước khi gọi RaidsNpc!
    if cheapTool and cheapTool.Parent and hum and hum.Health > 0 then
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = os.clock() + 18
        RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 8
        pcall(function() hum:EquipTool(cheapTool) end)
        task.wait(0.25)
    end

    local serverMsg = nil
    local ok = runFeature("Mua chip raid", function()
        safeCommF("RaidsNpc", "Check")
        local _, res = safeCommF("RaidsNpc", "Select", _G.RaidChip)
        if type(res) == "string" and res ~= "" then
            serverMsg = res
        end
    end)
    if ok then task.wait(0.75) end

    -- Fallback: nếu server kiểm tra trái trong Backpack thay vì trên tay, bỏ cầm rồi gọi lại 1 lần nữa
    if not hasRaidChip() and cheapTool and cheapTool.Parent == char and hum then
        pcall(function() hum:UnequipTools() end)
        task.wait(0.2)
        runFeature("Mua chip raid (lần 2)", function()
            local _, res2 = safeCommF("RaidsNpc", "Select", _G.RaidChip)
            if type(res2) == "string" and res2 ~= "" then
                serverMsg = res2
            end
        end)
        task.wait(0.6)
    end

    RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
    if hasRaidChip() then
        -- Nếu còn trái vật lý chưa tiêu thụ trên tay (trường hợp mua bằng 100k Beli), bỏ cầm & mở khóa AutoStoreFruit ngay
        if hum and cheapTool and cheapTool.Parent == char then
            pcall(function() hum:UnequipTools() end)
        end
        RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0
        if usedTier and (not cheapTool or not cheapTool.Parent) then
            notify("⚡ Đột kích (Trái rẻ)", "Đã đổi " .. usedTier.Label .. " lấy Chip " .. tostring(_G.RaidChip) .. " (không hồi chiêu 2h).", 5)
        else
            notify("⚡ Đột kích (Beli)", "Đã mua Chip " .. tostring(_G.RaidChip) .. " bằng 100.000 Beli.", 4)
        end
        return true
    end

    -- Nếu không mua được mà lúc nãy vừa rút trái từ kho -> cất trả lại an toàn ngay (tránh mất trái nếu bị đánh chết!)
    if loadedFromInv and cheapTool and cheapTool.Parent then
        if hum and cheapTool.Parent == char then
            pcall(function() hum:UnequipTools() end)
        end
    end
    RuntimeEnv.HAOTOOL_PAUSE_FRUIT_STORE_UNTIL = 0

    -- Không mua được (hết trái rẻ trong giới hạn giá và 100k Beli đang hồi 2h)
    local capK = math.floor((math.min(tonumber(_G.RaidMaxFruitPrice) or 600000, 960000)) / 1000)
    local reasonText = (serverMsg and ("Game báo: " .. serverMsg .. " | ") or "")
        .. "Không còn trái rẻ ≤ " .. capK .. "k trong túi/balo và lượt mua bằng 100k Beli đang hồi 2 giờ."
    RuntimeEnv.HAOTOOL_RAID_STATUS = "Chờ chip: hết trái ≤ " .. capK .. "k / hồi 2h Beli"
    if manualTrigger or (os.clock() - lastRaidCapabilityWarning >= 15) then
        lastRaidCapabilityWarning = os.clock()
        notify("⚠️ Chưa mua được Chip Raid", reasonText, 6)
    end
    return false
end

function startSelectedRaid(manualTrigger)
    local now = os.clock()
    if isInRaid() then
        raidLaunchingUntil = 0
        if manualTrigger then
            notify("⚡ Đột kích", "Nhân vật đang ở bên trong khu Đột kích rồi!", 4)
        end
        return false
    end

    -- Chống mua trùng Chip lần 2 khi Chip vừa bị tiêu thụ & game đang tải bản đồ Đột kích (thường mất 5–15 giây)!
    if raidStartBusy then
        if manualTrigger then
            notify("⚡ Đột kích", "Đang xử lý vào Đột kích, vui lòng chờ giây lát...", 3)
        end
        return false
    end
    if not manualTrigger and now < raidLaunchingUntil then
        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang tải bản đồ Đột kích — chờ dịch chuyển (" .. math.ceil(raidLaunchingUntil - now) .. "s)..."
        return false
    end

    local level = getPlayerLevel()
    if WorldSea == 1 or level < 1100 then
        if manualTrigger or (now - lastRaidCapabilityWarning >= 15) then
            lastRaidCapabilityWarning = now
            notify("Đột kích chưa mở khóa", "Cần đạt cấp 1100 và ở Biển 2 hoặc Biển 3 để tự mua chip.", 6)
        end
        return false
    end
    if not manualTrigger and (now - lastRaidStartAttempt < 8) then return false end

    raidStartBusy = true
    lastRaidStartAttempt = now
    local resultOk = false

    local okCall, err = pcall(function()
        if (not manualTrigger) and (not _G.AutoRaid) and (not _G.AutoFarmFragment) and RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE == true then
            if not hasRaidChip() then
                RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE = false
                RuntimeEnv._modeCacheAt = 0
                return
            end
        end
        if not purchaseRaidChip(manualTrigger) then return end

        local detector, podParts, btnPart = findFruitRaidObjects()
        -- Nếu phòng Raid chưa tải do StreamingEnabled -> tự bay tới Phòng Lab Đột Kích để tải RaidSummon2!
        if not detector then
            local labCF = RAID_LAB_CFRAMES[WorldSea]
            if labCF then
                RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang bay tới Phòng Lab Đột kích..."
                toTarget(labCF)
                task.wait(0.8)
                detector, podParts, btnPart = findFruitRaidObjects()
            end
        end

        local clickFn = getClickDetectorFn()
        if detector and type(clickFn) == "function" then
            -- Chọn luân phiên buồng kính xanh (Pod 1..4) thuộc RaidSummon2 để đứng hẳn BÊN TRONG buồng rồi mới bấm nút!
            local standPart = nil
            if podParts and #podParts > 0 then
                raidPodIndex = (raidPodIndex % #podParts) + 1
                standPart = podParts[raidPodIndex]
            else
                standPart = btnPart or (detector.Parent and detector.Parent:IsA("BasePart") and detector.Parent)
            end

            if standPart then
                local standPos = Vector3.new(
                    standPart.Position.X,
                    standPart.Position.Y + (standPart.Size.Y * 0.5) + 2.8,
                    standPart.Position.Z
                )
                local char = Player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - standPos).Magnitude > 3.5 then
                    RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang di chuyển vào buồng Raid..."
                    toTarget(CFrame.new(standPos))
                    task.wait(0.15)
                end
                -- Tắt lực bay lơ lửng để chân nhân vật đặt chắc chắn trên sàn buồng kính Raid!
                stopFarmMovement()
                char = Player.Character
                hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    hrp.CFrame = CFrame.new(standPos)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
                task.wait(0.2)
            end

            -- Bấm nút xanh RaidSummon2: thử để Chip trong Balo trước (chuẩn ClickDetector Roblox), nếu sau 1.25s chưa nạp thì cầm Chip trên tay bấm lại 1 lần!
            local chipTool = findRaidChipTool()
            local hadChipBeforeClick = chipTool ~= nil
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                pcall(function() hum:UnequipTools() end)
                task.wait(0.12)
            end

            RuntimeEnv.HAOTOOL_RAID_STATUS = "Đang bấm nút kích hoạt Raid " .. tostring(_G.RaidChip or "") .. "..."
            local ok = runFeature("Bắt đầu raid", function()
                clickFn(detector)
            end)
            if ok then
                -- Nếu sau 1.25s bấm nút (để Chip trong Balo) mà Chip vẫn chưa bị nạp -> cầm Special Microchip / Vi Mạch Đặc Biệt trên tay bấm lại 1 lần!
                local triedEquipRetry = false
                -- Sau khi bấm nút, chờ tối đa 20 giây để game tiêu thụ chip -> tải bản đồ -> dịch chuyển vào Đảo 1!
                -- TUYỆT ĐỐI KHÔNG mua thêm chip mới trong lúc chip vừa bị tiêu thụ & bản đồ đang tải!
                local clickAt = os.clock()
                local chipConsumed = false
                for _ = 1, 80 do
                    task.wait(0.25)
                    if isInRaid() then
                        RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
                        raidLaunchingUntil = 0
                        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đã vào Đột kích " .. tostring(_G.RaidChip or "")
                        resultOk = true
                        return
                    end
                    if hadChipBeforeClick and not chipConsumed and not hasRaidChip() then
                        RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
                        chipConsumed = true
                        raidLaunchingUntil = os.clock() + 22
                        RuntimeEnv.HAOTOOL_RAID_STATUS = "Đã nạp Chip — đang tải bản đồ Đột kích..."
                    end
                    if not manualTrigger and not _G.AutoRaid and not _G.AutoFarmFragment and RuntimeEnv.HAOTOOL_DUP_CHIP_RAID_ACTIVE ~= true then
                        break
                    end
                    if (not chipConsumed) and (not triedEquipRetry) and (os.clock() - clickAt) >= 1.25 and hasRaidChip() then
                        triedEquipRetry = true
                        local chipRetry = findRaidChipTool()
                        local cNow = Player.Character
                        local hNow = cNow and cNow:FindFirstChildOfClass("Humanoid")
                        if chipRetry and hNow then
                            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = os.clock() + 3
                            pcall(function() hNow:EquipTool(chipRetry) end)
                            task.wait(0.22)
                            pcall(function() clickFn(detector) end)
                            task.wait(0.25)
                            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
                        end
                    end
                    -- Nếu sau 4.5 giây kể từ lúc bấm nút mà chip vẫn nguyên vẹn chưa bị nạp -> thoát sớm để thử buồng khác
                    if not chipConsumed and (os.clock() - clickAt) >= 4.5 and hasRaidChip() then
                        break
                    end
                end
                RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
                if chipConsumed then
                    raidLaunchingUntil = math.max(raidLaunchingUntil, os.clock() + 10)
                    resultOk = true
                end
            end
            RuntimeEnv.HAOTOOL_HOLD_UTILITY_TOOL_UNTIL = 0
            return
        end

        if manualTrigger or (os.clock() - lastRaidCapabilityWarning >= 15) then
            lastRaidCapabilityWarning = os.clock()
            notify("Đột kích cần thao tác", "Đã có chip nhưng không tìm thấy nút bấm RaidSummon2 hoặc trình thực thi không hỗ trợ click; hãy đứng trong buồng Raid và bấm nút xanh.", 6)
        end
    end)

    lastRaidStartAttempt = os.clock()
    raidStartBusy = false
    if not okCall then
        warn("[HAOTOOL] Lỗi startSelectedRaid: " .. tostring(err))
    end
    return resultOk
end

-- ====== AUTO RAID LAW (ORDER BOSS — SEA 2 HOT & COLD — 1.000 FRAGMENTS/LƯỢT) ======
local ORDER_ARENA_POS = Vector3.new(-6221, 28, -5045)
local lastLawStartAttempt = 0
local lastLawWarnAt = 0
local lawCoreBrainNotified = false

local function getPlayerFragments()
    local data = Player:FindFirstChild("Data")
    local frags = data and data:FindFirstChild("Fragments")
    return frags and tonumber(frags.Value) or 0
end

local function findLawRaidDetector()
    local map = workspace:FindFirstChild("Map")
    local ci = map and map:FindFirstChild("CircleIsland")
    local raidSummon = ci and ci:FindFirstChild("RaidSummon")
    if not raidSummon then return nil end
    local btnFolder = raidSummon:FindFirstChild("Button")
    local btnMain = btnFolder and (btnFolder:FindFirstChild("Main") or btnFolder)
    return (btnMain and btnMain:FindFirstChildWhichIsA("ClickDetector", true))
        or raidSummon:FindFirstChildWhichIsA("ClickDetector", true)
end

local function findOrderBoss()
    local live = findBoss("Order")
    if live then return live end
    for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
        if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") and mobNameMatches(obj.Name, "Order") then
            return obj
        end
    end
    return nil
end

local function checkCoreBrainDrop()
    if lawCoreBrainNotified then return end
    local char = Player.Character
    local bp = Player:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({char, bp}) do
        if cont then
            for _, item in ipairs(cont:GetChildren()) do
                if item:IsA("Tool") and string.lower(item.Name):find("core brain", 1, true) then
                    lawCoreBrainNotified = true
                    notify("🧠 ĐÃ RƠI CORE BRAIN!", "Bạn vừa nhận được Core Brain từ boss Order (Law Raid)! Dùng để mở khóa Tộc Người Máy (Cyborg).", 10)
                    return
                end
            end
        end
    end
end

function stepLawRaid(manualTrigger)
    if WorldSea ~= 2 then
        if manualTrigger or (os.clock() - lastLawWarnAt >= 15) then
            lastLawWarnAt = os.clock()
            notify("⚡ Raid Law (Order)", "Raid Law chỉ hoạt động tại Biển 2 (Hot & Cold Lab).", 5)
        end
        return false
    end

    checkCoreBrainDrop()

    -- 1. Nếu boss Order (Law) đang có mặt -> đánh hạ Order ngay!
    local orderBoss = findOrderBoss()
    if orderBoss then
        if orderBoss.Parent == ReplicatedStorage then
            local bRoot = orderBoss:FindFirstChild("HumanoidRootPart")
            local pos = (bRoot and bRoot.Position) or ORDER_ARENA_POS
            toTarget(CFrame.new(pos + Vector3.new(0, 14, 0)))
        else
            equipWeapon(_G.SelectWeapon)
            engageTarget(orderBoss, orderBoss.Name, _G.SelectWeapon, true)
        end
        return true
    end

    local now = os.clock()
    if not manualTrigger and (now - lastLawStartAttempt) < 5 then
        return false
    end
    lastLawStartAttempt = now

    -- 2. Chưa có Law Microchip -> kiểm tra đủ 1.000 Fragments rồi mua Microchip (BlackbeardReward / Microchip / 2)
    if not hasLawMicrochip() then
        local frags = getPlayerFragments()
        if frags < 1000 then
            if manualTrigger or (now - lastLawWarnAt >= 15) then
                lastLawWarnAt = now
                notify("⚠️ Thiếu Mảnh (Fragments)", "Cần ít nhất 1.000 Fragments để mua Chip Law Raid (hiện có " .. tostring(frags) .. " Fragments).", 6)
            end
            return false
        end
        runFeature("Mua Chip Raid Law", function()
            safeCommF("BlackbeardReward", "Microchip", "1")
            safeCommF("BlackbeardReward", "Microchip", "2")
        end)
        task.wait(0.7)
        if not hasLawMicrochip() then
            if manualTrigger or (now - lastLawWarnAt >= 15) then
                lastLawWarnAt = now
                notify("⚠️ Chưa mua được Chip Law", "Game chưa trả về Microchip (kiểm tra lại số Fragments ≥ 1.000).", 5)
            end
            return false
        end
        notify("⚡ Raid Law", "Đã mua Law Microchip (1.000 Fragments) — đang tới nút triệu hồi Order!", 4)
    end

    -- 3. Tìm nút Map.CircleIsland.RaidSummon (đúng nút Raid Law, KHÔNG đụng RaidSummon2!)
    local detector = findLawRaidDetector()
    if not detector then
        toTarget(RAID_LAB_CFRAMES[2])
        task.wait(0.65)
        detector = findLawRaidDetector()
    end

    local clickFn = getClickDetectorFn()
    if detector and type(clickFn) == "function" then
        local btnPart = detector.Parent
        if btnPart and btnPart:IsA("BasePart") then
            local char = Player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - btnPart.Position).Magnitude > 14 then
                toTarget(btnPart.CFrame * CFrame.new(0, 2, 0))
                task.wait(0.2)
            end
        end
        local lawChip = findLawMicrochipTool()
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if lawChip and hum and lawChip.Parent ~= char then
            pcall(function() hum:EquipTool(lawChip) end)
            task.wait(0.2)
        end
        local ok = runFeature("Triệu hồi Order (Law Raid)", function()
            clickFn(detector)
        end)
        if ok then
            notify("⚡ Raid Law", "Đã bấm nút triệu hồi boss Order! Đang bay ra đấu trường...", 4)
            task.wait(1.2)
            if not findOrderBoss() then
                toTarget(CFrame.new(ORDER_ARENA_POS))
            end
        end
        return ok
    end

    if manualTrigger or (now - lastLawWarnAt >= 15) then
        lastLawWarnAt = now
        notify("⚡ Raid Law", "Đã có Law Microchip nhưng chưa tìm thấy nút bấm RaidSummon; hãy đứng tại phòng Lab Hot & Cold.", 6)
    end
    return false
end

RuntimeEnv.HAOTOOL_RESET_RAID_FN = function()
    lastRaidStartAttempt = 0
    lastRaidCapabilityWarning = 0
    lastLawStartAttempt = 0
    lastLawWarnAt = 0
    raidPodIndex = 0
    raidLaunchingUntil = 0
    lastVisitedRaidIslandIdx = 0
    lastRaidSweepIdx = 0
end
end)()

-- ====== Tự động đánh Nhà Máy (Sea 2) — Đứng trên nóc An Toàn Anti-Ban ======
local FactoryModule = {}
do
local lastFactoryStatus = "Chờ Nhà Máy xuất hiện"
local FACTORY_CORE_FALLBACK = Vector3.new(448.5, 221.0, -441.4)

local function findFactoryCore()
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        local core = enemies:FindFirstChild("Core")
        local hum = core and core:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            return core
        end
    end
    local map = workspace:FindFirstChild("Map")
    local factory = map and map:FindFirstChild("Factory")
    if factory then
        local core = factory:FindFirstChild("Core", true)
        local hum = core and core:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            return core
        end
    end
    for _, child in ipairs(workspace:GetChildren()) do
        if child.Name == "Core" then
            local hum = child:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                return child
            end
        end
    end
    return nil
end

FactoryModule.ShouldRun = function()
    local enabled = _G.AutoFactory or (_G.ServerHopNoFruit and _G.FruitHopFactory)
    return enabled and WorldSea == 2 and findFactoryCore() ~= nil
end

FactoryModule.Step = function()
    local enabled = _G.AutoFactory or (_G.ServerHopNoFruit and _G.FruitHopFactory)
    if not enabled then return end
    if WorldSea ~= 2 then
        lastFactoryStatus = "Auto Factory chỉ hoạt động tại Biển 2."
        return
    end

    local core = findFactoryCore()
    if core then
        if modeCanMove("factory") then
            local hum = core:FindFirstChildOfClass("Humanoid")
            local hpPct = (hum and hum.MaxHealth > 0) and math.floor((hum.Health / hum.MaxHealth) * 100) or 100
            lastFactoryStatus = string.format("🏭 Đang đánh Lõi Nhà Máy (HP %d%%)", hpPct)
            if _G.ServerHopNoFruit == true then
                RuntimeEnv.HAOTOOL_HOP_POST_REWARD_UNTIL = os.clock() + 2.8
                RuntimeEnv.HAOTOOL_FRUIT_HOP_STATUS = lastFactoryStatus .. " — hạ xong nhận Trái thưởng rồi mới Hop!"
            end

            local primaryPart = core:FindFirstChild("HumanoidRootPart") or core.PrimaryPart or core:FindFirstChildWhichIsA("BasePart")
            local hoverPos = primaryPart and (primaryPart.Position + Vector3.new(0, 22, 0)) or FACTORY_CORE_FALLBACK
            equipWeapon(_G.SelectWeapon or "Melee")
            local char = Player.Character
            local myRoot = char and char:FindFirstChild("HumanoidRootPart")
            if not myRoot or (myRoot.Position - hoverPos).Magnitude > 26 then
                toTarget(CFrame.new(hoverPos), function()
                    local liveCore = findFactoryCore()
                    return (not (_G.AutoFactory or (_G.ServerHopNoFruit and _G.FruitHopFactory))) or liveCore == nil
                end)
            else
                holdWaitHover(hoverPos)
            end

            if primaryPart then
                pcall(function()
                    local sz = math.max(_G.HitboxSize or 15, 45)
                    primaryPart.Size = Vector3.new(sz, sz, sz)
                    primaryPart.CanCollide = false
                end)
            end

            activeFarmTarget = core
            attack()
            useSkills(true)
        end
    else
        lastFactoryStatus = "Đang chờ Nhà Máy mở cửa (Vẫn farm level/nhiệm vụ bình thường)"
    end
end

FactoryModule.GetStatus = function()
    return lastFactoryStatus
end
end

-- ====== Tự động Đổi Máy Chủ Khi Phát Hiện Admin / Staff ======
local AdminDetectorModule = {}
do
local BLOX_FRUITS_GROUP_ID = 4372130
local KNOWN_ADMIN_IDS = {
    [15302636] = "mygame43",
    [115264609] = "rip_indra",
    [65691062] = "Zioles",
    [174780521] = "Uzoth",
}
local isHoppingForAdmin = false

local function isPlayerAdmin(plr)
    if not plr or plr == Player then return false end
    if KNOWN_ADMIN_IDS[plr.UserId] then return true, KNOWN_ADMIN_IDS[plr.UserId] end

    local okRank, rank = pcall(function() return plr:GetRankInGroup(BLOX_FRUITS_GROUP_ID) end)
    if okRank and rank and rank >= 2 then
        local okRole, role = pcall(function() return plr:GetRoleInGroup(BLOX_FRUITS_GROUP_ID) end)
        return true, okRole and role or ("Blox Fruits Staff (Rank " .. tostring(rank) .. ")")
    end

    local okRole2, role2 = pcall(function() return plr:GetRoleInGroup(BLOX_FRUITS_GROUP_ID) end)
    if okRole2 and type(role2) == "string" then
        local l = role2:lower()
        if l:find("admin") or l:find("mod") or l:find("staff") or l:find("owner")
            or l:find("developer") or l:find("tester") then
            return true, role2
        end
    end

    return false
end

AdminDetectorModule.Check = function()
    if not _G.AutoHopAdmin or isHoppingForAdmin then return false end
    for _, plr in ipairs(Players:GetPlayers()) do
        local isAdmin, adminRole = isPlayerAdmin(plr)
        if isAdmin then
            isHoppingForAdmin = true
            notify("⚠️ CẢNH BÁO ADMIN", string.format("Phát hiện Quản trị viên '%s' (%s)! Đang tự động chuyển máy chủ...", plr.Name, tostring(adminRole)), 10)
            task.wait(0.5)
            serverHop(true, _G.LowServerMaxPlayers or 5)
            return true
        end
    end
    return false
end

trackConnection(Players.PlayerAdded:Connect(function(plr)
    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
    if _G.AutoHopAdmin and not isHoppingForAdmin then
        task.wait(1)
        local isAdmin, adminRole = isPlayerAdmin(plr)
        if isAdmin then
            isHoppingForAdmin = true
            notify("⚠️ CẢNH BÁO ADMIN", string.format("Quản trị viên '%s' (%s) vừa vào server! Đang tự động chuyển máy chủ...", plr.Name, tostring(adminRole)), 10)
            task.wait(0.5)
            serverHop(true, _G.LowServerMaxPlayers or 5)
        end
    end
end))
end

-- ====== Tự động kiểm tra và Cập nhật Script từ GitHub ======
local GitUpdateModule = {}
do
local isUpdating = false

GitUpdateModule.Check = function(isManual)
    if isUpdating then return false end
    isUpdating = true

    local url = _G.HAOTOOL_GIT_URL
    if type(url) ~= "string" or url == "" then
        url = "https://raw.githubusercontent.com/NePreby/auto_farm/main/main.lua"
    end

    if not game or type(game.HttpGet) ~= "function" then
        isUpdating = false
        if isManual then
            notify("Tự Động Cập Nhật", "Trình thực thi không hỗ trợ game:HttpGet.", 5)
        end
        return false
    end

    if isManual then
        notify("Tự Động Cập Nhật", "Đang kết nối GitHub để tải phiên bản mới nhất...", 4)
    end

    local fetchOk, remoteSource = pcall(function()
        return game:HttpGet(url .. "?t=" .. os.time())
    end)

    if not fetchOk or type(remoteSource) ~= "string" or #remoteSource < 200 then
        isUpdating = false
        if isManual then
            notify("Cập Nhật Thất Bại", "Không tải được mã nguồn từ GitHub. Hãy kiểm tra kết nối mạng hoặc URL.", 6)
        end
        return false
    end

    local runner, compileError = loadstring(remoteSource, "@HAOTOOL_GitAutoUpdate")
    if not runner then
        isUpdating = false
        if isManual then
            notify("Lỗi Biên Dịch Git", "Mã nguồn trên GitHub bị lỗi: " .. tostring(compileError), 6)
        end
        return false
    end

    local remoteVersion = string.match(remoteSource, 'RequestedScriptVersion = "([^"]+)"') or "Mới"
    local currentVersion = RequestedScriptVersion or "3.7.3"

    if isManual or remoteVersion ~= currentVersion then
        if type(writefile) == "function" then
            pcall(function()
                writefile(TELEPORT_SCRIPT_FILE, remoteSource)
            end)
        end

        notify("Cập Nhật Thành Công!", "Đã nạp phiên bản v" .. remoteVersion .. " từ GitHub. Đang khởi động lại giao diện...", 5)
        task.wait(0.8)

        local destroyOldUI = RuntimeEnv.HAOTOOL_DESTROY_UI
        RuntimeEnv.HAOTOOL_RUN_TOKEN = {}
        RuntimeEnv.HAOTOOL_RUNNING = nil
        RuntimeEnv.HAOTOOL_TOGGLE_MENU = nil
        RuntimeEnv.HAOTOOL_DESTROY_UI = nil
        if type(destroyOldUI) == "function" then pcall(destroyOldUI) end
        task.wait(0.2)

        local runOk, runError = pcall(runner)
        isUpdating = false
        if not runOk then
            notify("Lỗi Khởi Chạy", "Không thể khởi chạy bản mới: " .. tostring(runError), 6)
            return false
        end
        return true
    else
        isUpdating = false
        if isManual then
            notify("Đã Mới Nhất", "Bạn đang sử dụng phiên bản mới nhất từ Git (v" .. currentVersion .. ").", 4)
        end
        return false
    end
end
end

-- ====== HỆ THỐNG TỐI ƯU GAME / SIÊU MƯỢT (CHUNKED FPS BOOST + VFX SUPPRESSOR + 3D AFK MODE) ======
;(function()
    local Perf = {}
    local liveFPS = 60
    local frameCounter = 0
    local lastFpsSampleAt = os.clock()
    local chunkBoostBusy = false
    local vfxHookedContainers = setmetatable({}, {__mode = "k"})
    local optimizedContainers = setmetatable({}, {__mode = "k"})
    local mapHooked = false
    local audioMuted = false
    local prevMasterVolume = nil
    local afkOverlayGui = nil
    local afkStatusLabel = nil
    local afkDetailLabel = nil
    local afkStatsLabel = nil

    trackConnection(RunService.Heartbeat:Connect(function()
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        frameCounter = frameCounter + 1
        local now = os.clock()
        local dt = now - lastFpsSampleAt
        if dt >= 1.0 then
            liveFPS = math.max(1, math.floor((frameCounter / dt) + 0.5))
            frameCounter = 0
            lastFpsSampleAt = now
        end
    end))

    local function suppressVfxObject(obj)
        if not obj or not obj.Parent then return false end
        if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
            or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles")
            or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
            if obj.Enabled then
                pcall(function() obj.Enabled = false end)
                return true
            end
        elseif obj:IsA("Explosion") then
            pcall(function() obj.Visible = false end)
            return true
        elseif _G.MultiAccMode == true and (obj:IsA("Highlight") or obj:IsA("SurfaceAppearance")) then
            if obj:IsA("Highlight") and obj.Enabled then
                pcall(function() obj.Enabled = false end)
                return true
            end
        elseif _G.MultiAccMode == true and obj:IsA("Sound") and obj.Volume > 0 then
            pcall(function() obj.Volume = 0 end)
            return true
        elseif _G.MultiAccMode == true and obj:IsA("BillboardGui") and obj.Enabled
            and not string.find(obj.Name, "HAOTOOL", 1, true) then
            pcall(function() obj.Enabled = false end)
            return true
        end
        return false
    end

    local function setAudioMuted(muted)
        local wantMute = muted == true
        if wantMute == audioMuted then return end
        audioMuted = wantMute
        pcall(function()
            local renv = (type(getrenv) == "function") and getrenv() or nil
            local usFn = (renv and renv.UserSettings) or RuntimeEnv.UserSettings
            if type(usFn) == "function" then
                local ugs = usFn():GetService("UserGameSettings")
                if wantMute then
                    if prevMasterVolume == nil then
                        prevMasterVolume = ugs.MasterVolume
                    end
                    ugs.MasterVolume = 0
                elseif prevMasterVolume ~= nil then
                    ugs.MasterVolume = prevMasterVolume
                    prevMasterVolume = nil
                end
            end
        end)
        if wantMute then
            pcall(function()
                local ss = game:GetService("SoundService")
                if ss then
                    for _, obj in ipairs(ss:GetDescendants()) do
                        if obj:IsA("Sound") and obj.Volume > 0 then
                            pcall(function() obj.Volume = 0 end)
                        end
                    end
                end
            end)
        end
    end

    local function stripOtherPlayerCosmetics()
        local stripped = 0
        pcall(function()
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= Player and plr.Character then
                    for _, ch in ipairs(plr.Character:GetChildren()) do
                        if ch:IsA("Accessory") or ch:IsA("Hat") or ch:IsA("Shirt")
                            or ch:IsA("Pants") or ch:IsA("ShirtGraphic") or ch:IsA("CharacterMesh") then
                            pcall(function() ch:Destroy() end)
                            stripped = stripped + 1
                        end
                    end
                    for _, desc in ipairs(plr.Character:GetDescendants()) do
                        if suppressVfxObject(desc) then
                            stripped = stripped + 1
                        end
                    end
                end
            end
        end)
        return stripped
    end

    local function hookVfxContainer(container)
        if not container or vfxHookedContainers[container] then return end
        vfxHookedContainers[container] = true
        trackConnection(container.DescendantAdded:Connect(function(desc)
            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
            if _G.AutoClearVFX or _G.AutoFPSBoost then
                suppressVfxObject(desc)
            end
        end))
        if _G.AutoClearVFX or _G.AutoFPSBoost then
            task.spawn(function()
                local processed = 0
                for _, child in ipairs(container:GetChildren()) do
                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                    local cn = child.Name
                    if cn ~= "Locations" and cn ~= "EnemySpawns" and cn ~= "PlayerSpawns" then
                        suppressVfxObject(child)
                        local sub = child:GetDescendants()
                        for _, desc in ipairs(sub) do
                            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                            suppressVfxObject(desc)
                            processed = processed + 1
                            if processed % 120 == 0 then task.wait() end
                        end
                    end
                end
            end)
        end
    end

    local function ensureVfxHooks()
        hookVfxContainer(Workspace:FindFirstChild("_WorldOrigin"))
        hookVfxContainer(Workspace:FindFirstChild("Effects"))
    end

    local function optimizeLightingAndTerrain()
        pcall(function()
            Lighting.GlobalShadows = false
            Lighting.FogEnd = 9e9
            Lighting.ShadowSoftness = 0
            pcall(function() Lighting.EnvironmentDiffuseScale = 0 end)
            pcall(function() Lighting.EnvironmentSpecularScale = 0 end)
            for _, obj in ipairs(Lighting:GetChildren()) do
                if obj:IsA("BloomEffect") or obj:IsA("BlurEffect")
                    or obj:IsA("SunRaysEffect") or obj:IsA("DepthOfFieldEffect")
                    or obj:IsA("Atmosphere") or obj:IsA("Clouds") then
                    pcall(function() obj.Enabled = false end)
                elseif obj:IsA("ColorCorrectionEffect") then
                    -- Giữ nguyên hiệu ứng Haki Quan Sát (KenColor / Instinct) để không làm lỗi nhận diện Ken!
                    local low = string.lower(obj.Name)
                    if not (low:find("ken", 1, true) or low:find("instinct", 1, true) or low:find("obs", 1, true)) then
                        pcall(function() obj.Enabled = false end)
                    end
                end
            end
        end)
        pcall(function()
            local terrain = Workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                terrain.WaterWaveSize = 0
                terrain.WaterWaveSpeed = 0
                terrain.WaterReflectance = 0
                terrain.WaterTransparency = 0
                pcall(function() terrain.Decoration = false end)
            end
        end)
        pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
    end

    local function optimizeContainerChunked(rootContainer, deepPotato, onDone)
        if not rootContainer or optimizedContainers[rootContainer] then
            if onDone then onDone(0) end
            return
        end
        optimizedContainers[rootContainer] = true
        task.spawn(function()
            local count = 0
            local myChar = Player.Character
            local function processOne(obj)
                if myChar and obj:IsDescendantOf(myChar) then return end
                if suppressVfxObject(obj) then
                    count = count + 1
                elseif obj:IsA("BasePart") then
                    if obj.CastShadow then
                        pcall(function() obj.CastShadow = false end)
                        count = count + 1
                    end
                    if obj.Reflectance ~= 0 then
                        pcall(function() obj.Reflectance = 0 end)
                    end
                    if deepPotato and obj.Material ~= Enum.Material.SmoothPlastic then
                        pcall(function() obj.Material = Enum.Material.SmoothPlastic end)
                    end
                elseif deepPotato and (obj:IsA("Decal") or obj:IsA("Texture")) then
                    if obj.Transparency < 1 then
                        pcall(function() obj.Transparency = 1 end)
                        count = count + 1
                    end
                end
            end

            -- Chia theo từng đảo con thay vì gọi map:GetDescendants() 50.000 phần tử cùng lúc (giảm 90% đỉnh RAM trên Android!)
            local topChildren = rootContainer:GetChildren()
            for _, sub in ipairs(topChildren) do
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                processOne(sub)
                local subList = sub:GetDescendants()
                for i, obj in ipairs(subList) do
                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                    processOne(obj)
                    if i % 90 == 0 then task.wait() end
                end
                task.wait(0.03)
            end
            if onDone then onDone(count) end
        end)
    end

    Perf.ApplyFPSCap = function(capVal)
        local fps = tonumber(capVal) or 60
        local capFn = (type(setfpscap) == "function" and setfpscap)
            or (getgenv and type(getgenv().setfpscap) == "function" and getgenv().setfpscap)
            or (type(_G.setfpscap) == "function" and _G.setfpscap)
        if type(capFn) == "function" then
            pcall(function()
                capFn(fps <= 0 and 999 or fps)
            end)
            return true
        end
        return false
    end

    Perf.SetHideDamageCounter = function(enabled)
        pcall(function()
            local assets = ReplicatedStorage:FindFirstChild("Assets")
            local guiFolder = assets and assets:FindFirstChild("GUI")
            local dmg = guiFolder and guiFolder:FindFirstChild("DamageCounter")
            if dmg then
                if dmg:IsA("BillboardGui") or dmg:IsA("ScreenGui") then
                    dmg.Enabled = not enabled
                end
            end
        end)
    end

    Perf.RunBoost = function(deepPotato, silent)
        if chunkBoostBusy then return end
        chunkBoostBusy = true
        optimizeLightingAndTerrain()
        ensureVfxHooks()
        Perf.SetHideDamageCounter(_G.HideDamageCounter == true)
        Perf.ApplyFPSCap(_G.TargetFPSCap)

        local mapFolder = Workspace:FindFirstChild("Map")
        if mapFolder and not mapHooked then
            mapHooked = true
            trackConnection(mapFolder.ChildAdded:Connect(function(newIsland)
                if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
                if _G.AutoFPSBoost and not chunkBoostBusy and not optimizedContainers[newIsland] then
                    task.delay(1.2, function()
                        if _G.AutoFPSBoost and not chunkBoostBusy and newIsland and newIsland.Parent and not optimizedContainers[newIsland] then
                            chunkBoostBusy = true
                            optimizeContainerChunked(newIsland, true, function()
                                chunkBoostBusy = false
                            end)
                        end
                    end)
                end
            end))
        end

        optimizeContainerChunked(mapFolder or Workspace, deepPotato, function(count)
            chunkBoostBusy = false
            if not silent then
                notify(
                    "🚀 Tối ưu mượt hoàn tất",
                    "Đã tối ưu " .. tostring(count) .. " chi tiết bản đồ + tắt bóng/nước 3D/hiệu ứng (không treo frame).",
                    5
                )
            end
        end)
    end

    Perf.SetClearVFX = function(enabled)
        _G.AutoClearVFX = enabled == true
        if enabled then
            ensureVfxHooks()
        end
    end

    local function destroyAfkOverlay()
        if afkOverlayGui and afkOverlayGui.Parent then
            pcall(function() afkOverlayGui:Destroy() end)
        end
        afkOverlayGui = nil
        afkStatusLabel = nil
        afkDetailLabel = nil
        afkStatsLabel = nil
    end

    Perf.GetActivityInfo = function()
        local mode = getActiveMovementMode()
        local lv = getPlayerLevel()
        local statusTitle = "💤 Đang chờ (Chưa bật Auto)"
        local detail = ""

        if mode == "manual" then
            statusTitle = "🕹️ Đang bay / dịch chuyển thủ công"
        elseif mode == "fruit" then
            statusTitle = "🍎 Đang nhặt Trái ác quỷ"
            detail = tostring(RuntimeEnv.HAOTOOL_FRUIT_STATUS or "")
        elseif mode == "factory" then
            statusTitle = "🏭 Đang đánh Nhà Máy (Factory)"
        elseif mode == "special_item_boss" then
            statusTitle = "👻 Đang triệu hồi & đánh Boss từ vật phẩm hiếm"
            detail = tostring(RuntimeEnv.HAOTOOL_SPECIAL_ITEM_STATUS or "")
        elseif mode == "special_item_melee" then
            statusTitle = "🔥 Đang nộp vật phẩm mở khóa Võ (Melee)"
            detail = tostring(RuntimeEnv.HAOTOOL_SPECIAL_ITEM_STATUS or "")
        elseif mode == "event_darkbeard" then
            statusTitle = "☠️ Đang săn Boss Râu Đen"
        elseif mode == "event_cursed_captain" then
            statusTitle = "👻 Đang săn Boss Tộc Quỷ (Cursed Ship)"
        elseif mode == "event_awakened_boss" then
            statusTitle = "⚡ Đang săn Boss Thức Tỉnh (U30)"
        elseif mode == "event_magnet" then
            statusTitle = "🧲 Đang đánh sự kiện Magnet"
        elseif mode == "event_holiday" then
            statusTitle = "🎁 Đang làm sự kiện mùa"
        elseif mode == "event_boss" then
            statusTitle = "👑 Đang săn Boss sự kiện hiếm"
        elseif mode == "pirate_raid" then
            statusTitle = "🏴‍☠️ Đang đánh Pirate Raid"
        elseif mode == "elite_hunter" then
            statusTitle = "⚔️ Đang săn Elite Hunter"
        elseif mode == "dough_king" then
            statusTitle = "👑 Đang săn & triệu hồi Dough King (Vua Bột)"
            detail = tostring(RuntimeEnv.HAOTOOL_DOUGH_KING_STATUS or "")
        elseif mode == "cake_prince" then
            statusTitle = "🍰 Đang farm Cake Prince / Dough King"
        elseif mode == "race_mirage" then
            statusTitle = "🌙 Đang tìm Bánh Răng (Mirage)"
            detail = (RaceModule and RaceModule.GetShortStatus and RaceModule.GetShortStatus()) or ""
        elseif mode == "race_trial" then
            statusTitle = "✨ Đang làm Trial Tộc V4"
            detail = (RaceModule and RaceModule.GetShortStatus and RaceModule.GetShortStatus()) or ""
        elseif mode == "race_v2" then
            statusTitle = "🧬 Đang làm NV nâng Tộc V2"
            detail = (RaceModule and RaceModule.GetShortStatus and RaceModule.GetShortStatus()) or ""
        elseif mode == "race_v3" then
            statusTitle = "🧬 Đang làm NV nâng Tộc V3"
            detail = (RaceModule and RaceModule.GetShortStatus and RaceModule.GetShortStatus()) or ""
        elseif mode == "race_cyborg" then
            statusTitle = "🤖 Đang săn & mở khóa Tộc Cyborg"
            detail = (RaceModule and RaceModule.GetShortStatus and RaceModule.GetShortStatus()) or ""
        elseif mode == "fist_darkness" then
            statusTitle = "☠️ Đang kiếm Key Râu Đen (Fist of Darkness)"
            detail = (RaceModule and RaceModule.GetShortStatus and RaceModule.GetShortStatus()) or ""
        elseif mode == "sea2" then
            statusTitle = "🌊 Đang làm NV qua Biển 2"
            detail = Sea2Quest and Sea2Quest.GetStatus and Sea2Quest.GetStatus() or ""
        elseif mode == "sea3" then
            statusTitle = "🌊 Đang làm NV qua Biển 3"
            detail = Sea3Quest and Sea3Quest.GetStatus and Sea3Quest.GetStatus() or ""
        elseif mode == "saber" then
            statusTitle = "⚔️ Đang làm NV lấy Saber"
            detail = SaberQuest and SaberQuest.GetStatus and SaberQuest.GetStatus() or ""
        elseif mode == "fighting_style" then
            statusTitle = "🥊 Đang làm NV lấy Võ V1/V2"
            detail = (RuntimeEnv.HAOTOOL_FIGHTING_STYLES and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStatus and RuntimeEnv.HAOTOOL_FIGHTING_STYLES.GetStatus()) or ""
        elseif mode == "sword_quest" then
            statusTitle = "⚔️ Đang làm NV lấy Kiếm / Song Kiếm"
            detail = (RuntimeEnv.HAOTOOL_SWORD_QUESTS and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetStatus and RuntimeEnv.HAOTOOL_SWORD_QUESTS.GetStatus()) or ""
        elseif mode == "soul_guitar" then
            statusTitle = "🎸 Đang làm NV lấy Soul Guitar (Biển 3)"
            detail = (RuntimeEnv.HAOTOOL_SOUL_GUITAR and RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetStatus and RuntimeEnv.HAOTOOL_SOUL_GUITAR.GetStatus()) or ""
        elseif mode == "electric_v1" then
            statusTitle = "⚡ Đang làm NV Electric V1"
            detail = (RuntimeEnv.HAOTOOL_ELECTRIC_V1 and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus and RuntimeEnv.HAOTOOL_ELECTRIC_V1.GetStatus()) or ""
        elseif mode == "secret3000" then
            if _G.AutoSecret3000DoNow and _G.AutoSecret3000ByMap then
                statusTitle = "⚡🗺️ Đang làm NV Làm Ngay theo Map"
            elseif _G.AutoSecret3000DoNow then
                statusTitle = "⚡ Đang làm NV Làm Ngay (Không Đợi)"
            elseif _G.AutoSecret3000ByMap then
                statusTitle = "🗺️ Đang làm NV Lv 3000 theo Map"
            else
                statusTitle = "🌟 Đang Auto NV Lv 3000"
            end
            detail = (RuntimeEnv.HAOTOOL_SECRET3000 and RuntimeEnv.HAOTOOL_SECRET3000.GetStatus and RuntimeEnv.HAOTOOL_SECRET3000.GetStatus()) or ""
        elseif mode == "obs" then
            statusTitle = "👁️ Đang luyện Haki Quan Sát"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "level" then
            if WorldSea == 1 and lv >= 700 then
                statusTitle = "🌊 Đang làm NV qua Biển 2"
                detail = Sea2Quest and Sea2Quest.GetStatus and Sea2Quest.GetStatus() or ""
            elseif WorldSea == 2 and lv >= 1500 then
                statusTitle = "🌊 Đang làm NV qua Biển 3"
                detail = Sea3Quest and Sea3Quest.GetStatus and Sea3Quest.GetStatus() or ""
            else
                detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
                if detail:find("Boss", 1, true) then
                    statusTitle = "👑 Đang đánh Boss theo cấp"
                else
                    statusTitle = "⚔️ Đang Farm Lv"
                end
            end
        elseif mode == "boss" then
            statusTitle = "👑 Đang săn Boss (" .. tostring(_G.SelectedBoss ~= "" and _G.SelectedBoss or "Đã chọn") .. ")"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "mastery" then
            statusTitle = "🔥 Đang cày Thông Thạo (" .. tostring(_G.MasteryWeapon or "Melee") .. ")"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "fruit_mastery" then
            statusTitle = (_G.AutoFarmBone or _G.FruitMasteryMode == "Bone")
                and "🦴🍎 Đang vừa Farm Xương vừa Farm Level Trái"
                or "🍎 Đang Farm Thông Thạo Trái (Kết liễu bằng Chiêu)"
            detail = tostring(RuntimeEnv.HAOTOOL_FRUIT_MASTERY_STATUS or "")
        elseif mode == "sea_beast" then
            statusTitle = "Đang săn Sea Beast"
            detail = "Xoay full chiêu: " .. tostring(RuntimeEnv.HAOTOOL_SEABEAST_LAST_SKILL or "Trái · Võ · Kiếm · Súng")
        elseif mode == "sea_hunt" then
            statusTitle = "⛵ Đang lái thuyền Săn Biển (Sea Events)"
            detail = tostring(RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS or "")
        elseif mode == "sea_mirage" then
            statusTitle = "🏝️ Đang săn Đảo Bí Ẩn (Mirage Island)"
            detail = tostring(RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS or "")
        elseif mode == "sea_kitsune" then
            statusTitle = "🦊 Đang săn Đảo Kitsune (Azure Embers)"
            detail = tostring(RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS or "")
        elseif mode == "sea_prehistoric" then
            statusTitle = "🌋 Đang săn Đảo Tiền Sử (Volcano Event)"
            detail = tostring(RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS or "")
        elseif mode == "sea_frozen" then
            statusTitle = "❄️ Đang ở Đảo Băng Leviathan (Frozen Dimension)"
            detail = tostring(RuntimeEnv.HAOTOOL_SEA_HUNT_STATUS or "")
        elseif mode == "bone" then
            if _G.FruitFinisherUniversal then
                statusTitle = _G.AutoRandomBone and "🦴🍎🎲 Farm Xương + Level Trái + Random Xương" or "🦴🍎 Đang vừa Farm Xương vừa Farm Level Trái"
                detail = tostring(RuntimeEnv.HAOTOOL_FRUIT_MASTERY_STATUS or RuntimeEnv.HAOTOOL_BONE_STATUS or "")
            else
                statusTitle = _G.AutoRandomBone and "🦴 Đang kiếm & Random Xương" or "🦴 Đang kiếm Xương"
                detail = tostring(RuntimeEnv.HAOTOOL_BONE_STATUS or RuntimeEnv.HAOTOOL_FARM_STATUS or "")
            end
        elseif mode == "fragment" then
            statusTitle = "💎 Đang Raid kiếm Mảnh"
            detail = tostring(RuntimeEnv.HAOTOOL_RAID_STATUS or "")
        elseif mode == "law_raid" then
            statusTitle = "⚡ Đang Raid Law (Order Boss)"
            detail = tostring(RuntimeEnv.HAOTOOL_FARM_STATUS or "")
        elseif mode == "raid" then
            statusTitle = "⚡ Đang Raid (" .. tostring(_G.RaidChip or "Flame") .. ")"
            detail = tostring(RuntimeEnv.HAOTOOL_RAID_STATUS or "")
        elseif mode == "chest" then
            statusTitle = "💰 Đang nhặt Rương"
        elseif isInRaid and isInRaid() then
            statusTitle = "⚡ Đang trong khu Đột kích"
            detail = tostring(RuntimeEnv.HAOTOOL_RAID_STATUS or "")
        elseif _G.AutoRandomBone and WorldSea == 3 then
            statusTitle = "🎲 Đang tự Random Xương (Death King)"
            detail = tostring(RuntimeEnv.HAOTOOL_BONE_STATUS or "")
        end

        return statusTitle, detail
    end

    local function updateAfkOverlayText()
        if not afkStatsLabel or not afkStatsLabel.Parent then return end
        local statusTitle, detail = Perf.GetActivityInfo()
        if afkStatusLabel and afkStatusLabel.Parent then
            afkStatusLabel.Text = "TRẠNG THÁI: " .. statusTitle
        end
        if afkDetailLabel and afkDetailLabel.Parent then
            afkDetailLabel.Text = (detail ~= "" and detail ~= statusTitle)
                and ("Chi tiết: " .. detail)
                or "Đang chạy ngầm siêu tiết kiệm GPU & Pin..."
        end
        local data = Player:FindFirstChild("Data")
        local frags = data and data:FindFirstChild("Fragments")
        local totalMb, luaMb = Perf.GetMemoryMb()
        afkStatsLabel.Text = string.format(
            "SEA-%d  |  LV.%d  |  BELI: %s  |  FRAGS: %s\nFPS: %d  |  PING: %dms  |  RAM: %dMB (Lua %dMB)",
            WorldSea,
            getPlayerLevel(),
            tostring(getPlayerBeli()),
            tostring(frags and frags.Value or 0),
            liveFPS,
            Perf.GetPingMs(),
            totalMb,
            luaMb
        )
    end

    Perf.Set3DRenderDisabled = function(disabled)
        local off = disabled == true
        _G.Disable3DRender = off
        pcall(function()
            RunService:Set3dRenderingEnabled(not off)
        end)
        if not off then
            destroyAfkOverlay()
            Perf.ApplyFPSCap(_G.TargetFPSCap)
            return
        end
        if _G.MultiAccMode == true then
            local curCap = tonumber(_G.TargetFPSCap) or 15
            Perf.ApplyFPSCap((curCap > 0 and curCap < 10) and curCap or 10)
        end

        destroyAfkOverlay()
        pcall(function()
            local sg = Instance.new("ScreenGui")
            sg.Name = "HAOTOOL_AFK_Overlay"
            sg.ResetOnSpawn = false
            sg.IgnoreGuiInset = true
            sg.DisplayOrder = 999900
            sg.Parent = getSafeGuiContainer()

            local bg = Instance.new("Frame")
            bg.Size = UDim2.new(1, 0, 1, 0)
            bg.BackgroundColor3 = Color3.fromRGB(12, 14, 19)
            bg.BorderSizePixel = 0
            bg.Parent = sg

            local title = Instance.new("TextLabel")
            title.Size = UDim2.new(1, -40, 0, 36)
            title.Position = UDim2.new(0, 20, 0.18, 0)
            title.BackgroundTransparency = 1
            title.Text = "HAOTOOL · Chế độ AFK (Đã tắt Render 3D)"
            title.TextColor3 = Color3.fromRGB(238, 242, 248)
            title.TextSize = 18
            title.Font = Enum.Font.GothamBold
            title.Parent = bg

            local card = Instance.new("Frame")
            card.Size = UDim2.new(0.84, 0, 0, 144)
            card.AnchorPoint = Vector2.new(0.5, 0)
            card.Position = UDim2.new(0.5, 0, 0.30, 0)
            card.BackgroundColor3 = Color3.fromRGB(20, 24, 33)
            card.BorderSizePixel = 0
            card.Parent = bg
            local cc = Instance.new("UICorner")
            cc.CornerRadius = UDim.new(0, 10)
            cc.Parent = card
            local cs = Instance.new("UIStroke")
            cs.Color = Color3.fromRGB(44, 52, 68)
            cs.Thickness = 1
            cs.Transparency = 0.15
            cs.Parent = card

            local statusLbl = Instance.new("TextLabel")
            statusLbl.Size = UDim2.new(1, -24, 0, 32)
            statusLbl.Position = UDim2.new(0, 12, 0, 14)
            statusLbl.BackgroundTransparency = 1
            statusLbl.TextColor3 = Color3.fromRGB(96, 165, 250)
            statusLbl.TextSize = 17
            statusLbl.Font = Enum.Font.GothamBold
            statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
            statusLbl.Parent = card
            afkStatusLabel = statusLbl

            local detailLbl = Instance.new("TextLabel")
            detailLbl.Size = UDim2.new(1, -24, 0, 36)
            detailLbl.Position = UDim2.new(0, 12, 0, 48)
            detailLbl.BackgroundTransparency = 1
            detailLbl.TextColor3 = Color3.fromRGB(203, 213, 225)
            detailLbl.TextSize = 14
            detailLbl.Font = Enum.Font.Gotham
            detailLbl.TextWrapped = true
            detailLbl.TextTruncate = Enum.TextTruncate.AtEnd
            detailLbl.Parent = card
            afkDetailLabel = detailLbl

            local info = Instance.new("TextLabel")
            info.Size = UDim2.new(1, -24, 0, 44)
            info.Position = UDim2.new(0, 12, 0, 88)
            info.BackgroundTransparency = 1
            info.TextColor3 = Color3.fromRGB(148, 163, 184)
            info.TextSize = 13
            info.Font = Enum.Font.GothamMedium
            info.TextWrapped = true
            info.Parent = card
            afkStatsLabel = info

            local wakeBtn = Instance.new("TextButton")
            wakeBtn.Size = UDim2.fromOffset(230, 42)
            wakeBtn.AnchorPoint = Vector2.new(0.5, 0)
            wakeBtn.Position = UDim2.new(0.5, 0, 0.70, 0)
            wakeBtn.BackgroundColor3 = Color3.fromRGB(59, 130, 246)
            wakeBtn.BorderSizePixel = 0
            wakeBtn.Text = "Bật lại màn hình 3D"
            wakeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            wakeBtn.TextSize = 14
            wakeBtn.Font = Enum.Font.GothamBold
            wakeBtn.Parent = bg
            local wc = Instance.new("UICorner")
            wc.CornerRadius = UDim.new(0, 8)
            wc.Parent = wakeBtn
            local ws = Instance.new("UIStroke")
            ws.Color = Color3.fromRGB(96, 165, 250)
            ws.Thickness = 1
            ws.Transparency = 0.4
            ws.Parent = wakeBtn

            trackConnection(wakeBtn.Activated:Connect(function()
                Perf.Set3DRenderDisabled(false)
                local opt = Fluent and Fluent.Options and Fluent.Options.Disable3DRenderToggle
                if opt and opt.SetValue then pcall(function() opt:SetValue(false) end) end
            end))

            afkOverlayGui = sg
            updateAfkOverlayText()
        end)
    end

    Perf.GetFPS = function()
        return liveFPS
    end

    Perf.GetPingMs = function()
        local ping = 0
        pcall(function()
            local stats = game:GetService("Stats")
            local net = stats and stats:FindFirstChild("Network")
            local ssi = net and net:FindFirstChild("ServerStatsItem")
            local dataPing = ssi and ssi:FindFirstChild("Data Ping")
            if dataPing and dataPing.GetValue then
                ping = math.floor(tonumber(dataPing:GetValue()) or 0)
            end
        end)
        return ping
    end

    Perf.GetMemoryMb = function()
        local totalMb = 0
        pcall(function()
            local stats = game:GetService("Stats")
            if stats and stats.GetTotalMemoryUsageMb then
                totalMb = math.floor(tonumber(stats:GetTotalMemoryUsageMb()) or 0)
            end
        end)
        local luaMb = 0
        pcall(function()
            luaMb = math.floor((tonumber(collectgarbage("count")) or 0) / 1024 + 0.5)
        end)
        return totalMb, luaMb
    end

    local TRACKED_FEATURE_FLAGS = {
        "AutoFarmLevel", "AutoFarmMastery", "AutoFarmFruitMastery", "FruitFinisherUniversal",
        "AutoFarmBone", "AutoRandomBone", "AutoSummonBossItems", "AutoUnlockMeleeItems",
        "AutoFarmBoss", "AutoFarmSeaBeast", "AutoSailSeaEvent", "AutoMirageIsland", "AutoKitsuneIsland", "AutoPrehistoricIsland", "AutoFrozenDimension", "AutoFarmObs", "AutoFarmFragment", "AutoFarmChest",
        "AutoRaid", "AutoRaidFarm", "AutoLawRaid", "AutoFruitFinder", "AutoCollectFruit",
        "AutoGachaFruit", "AutoFightingStyleQuest", "AutoSwordQuest", "AutoSoulGuitar", "AutoSecret3000",
        "AutoRaceV2", "AutoRaceV3", "AutoMirageGear", "AutoRaceTrial",
        "AutoDarkbeard", "AutoCursedCaptain", "AutoCakePrince", "AutoDoughKing", "AutoEliteHunter", "AutoPirateRaid",
    }

    Perf.GetActiveFeatureCount = function()
        local n = 0
        for _, k in ipairs(TRACKED_FEATURE_FLAGS) do
            if _G[k] == true then n = n + 1 end
        end
        return n
    end

    Perf.GetHealthSummary = function()
        local totalMb, luaMb = Perf.GetMemoryMb()
        local activeCnt = Perf.GetActiveFeatureCount()
        local multiOn = _G.MultiAccMode == true
        local highLim = multiOn and 620 or 680
        local midLim = multiOn and 490 or 540
        local badge = totalMb >= highLim and "🔴 RAM cao (khuyên bật Tắt Render 3D / MuMu Lite)"
            or (totalMb >= midLim and "🟡 RAM trung bình (đang tự dọn ngầm)"
            or "🟢 An toàn & ổn định")
        return string.format(
            "RAM: %d MB (Lua %d MB) • FPS: %d • Ping: %dms\nĐang chạy: %d chức năng • MuMu Multi-Acc: %s • %s",
            totalMb, luaMb, liveFPS, Perf.GetPingMs(), activeCnt, multiOn and "BẬT" or "TẮT", badge
        )
    end

    local cleanupBusy = false
    Perf.RunRamCleanup = function(showNotify)
        if cleanupBusy then return end
        cleanupBusy = true
        task.spawn(function()
            local beforeMb = Perf.GetMemoryMb()
            local cleared = 0
            pcall(function()
                -- 1. Tắt/dọn rác hiệu ứng VFX (BỎ QUA Locations / EnemySpawns / PlayerSpawns tránh quét hàng nghìn mốc tĩnh!)
                for _, folderName in ipairs({ "_WorldOrigin", "Effects" }) do
                    local f = Workspace:FindFirstChild(folderName)
                    if f then
                        local processed = 0
                        for _, child in ipairs(f:GetChildren()) do
                            if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                            local cn = child.Name
                            if cn ~= "Locations" and cn ~= "EnemySpawns" and cn ~= "PlayerSpawns" and cn ~= "SafeZones" then
                                if suppressVfxObject(child) then cleared = cleared + 1 end
                                local items = child:GetDescendants()
                                for _, obj in ipairs(items) do
                                    if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then break end
                                    if suppressVfxObject(obj) then
                                        cleared = cleared + 1
                                    end
                                    processed = processed + 1
                                    if processed % 90 == 0 then task.wait() end
                                end
                            end
                        end
                    end
                end
                if _G.MultiAccMode == true then
                    cleared = cleared + stripOtherPlayerCosmetics()
                end
                -- 2. Xả bớt bộ nhớ đệm tên quái / chuỗi nội bộ
                if type(RuntimeEnv.HAOTOOL_TRIM_NAME_CACHE) == "function" then
                    RuntimeEnv.HAOTOOL_TRIM_NAME_CACHE()
                end
                -- 3. Thu gom rác Lua từng bước (không gây đứng hình trên giả lập Android/MuMu)
                local gcSteps = _G.MultiAccMode and 6 or 4
                for _ = 1, gcSteps do
                    collectgarbage("step", 280)
                    task.wait(0.03)
                end
            end)
            cleanupBusy = false
            if showNotify then
                local afterMb, luaMb = Perf.GetMemoryMb()
                local diff = math.max(0, beforeMb - afterMb)
                notify(
                    "🧹 Đã dọn RAM & rác VFX",
                    string.format("RAM hiện tại: %d MB (giảm %d MB • Lua %d MB)\nĐã tối ưu %d hiệu ứng/vật thể thừa.", afterMb, diff, luaMb, cleared),
                    5
                )
            end
        end)
    end

    Perf.SetMultiAccMode = function(enabled, silent)
        local on = enabled == true
        _G.MultiAccMode = on
        setAudioMuted(on)
        if on then
            optimizeLightingAndTerrain()
            ensureVfxHooks()
            Perf.SetHideDamageCounter(true)
            stripOtherPlayerCosmetics()
            if (tonumber(_G.TargetFPSCap) or 60) > 20 or (tonumber(_G.TargetFPSCap) or 60) == 0 then
                _G.TargetFPSCap = 15
            end
            Perf.ApplyFPSCap(_G.Disable3DRender and 10 or _G.TargetFPSCap)
            if not silent then
                notify(
                    "🖥️ Đã bật chế độ Treo Nhiều Acc (MuMu Lite)",
                    "Tắt âm thanh + gỡ phụ kiện người chơi khác + khóa getgc(true) + siết ngưỡng dọn RAM xuống 500MB + giảm tải vòng nền!",
                    6
                )
            end
        else
            Perf.ApplyFPSCap(_G.TargetFPSCap)
            if not silent then
                notify("🖥️ Đã tắt chế độ Treo Nhiều Acc", "Đã khôi phục âm thanh và mức FPS theo cài đặt.", 4)
            end
        end
    end

    Perf.ApplyMuMuMultiAccPreset = function(disable3D)
        local presetValues = {
            MultiAccMode = true,
            AutoAntiCrash = true,
            AutoReconnect = true,
            AntiAFK = true,
            AutoFPSBoost = true,
            AutoClearVFX = true,
            HideDamageCounter = true,
            NoAttackAnimation = true,
            SafetyMode = true,
            TargetFPSCap = 15,
            ESPPlayer = false,
            ESPMob = false,
            ESPBoss = false,
            ESPChest = false,
            ESPGiftBox = false,
            ESPGiftBoxDebug = false,
            ESPFlower = false,
            ESPIsland = false,
            FruitESP = false,
        }
        for k, v in pairs(presetValues) do
            _G[k] = v
        end
        local optMap = {
            MultiAccModeToggle = true,
            AutoAntiCrashToggle = true,
            AutoReconnectToggle = true,
            AntiAFKToggle = true,
            AutoFPSBoostToggle = true,
            AutoClearVFXToggle = true,
            HideDamageCounterToggle = true,
            NoAttackAnimationToggle = true,
            SafetyModeToggle = true,
            ESPPlayerToggle = false,
            ESPMobToggle = false,
            ESPBossToggle = false,
            ESPChestToggle = false,
            ESPGiftBoxToggle = false,
            ESPGiftBoxDebugToggle = false,
            ESPFlowerToggle = false,
            ESPIslandToggle = false,
            FruitESPToggle = false,
        }
        if Fluent and Fluent.Options then
            for optId, val in pairs(optMap) do
                local opt = Fluent.Options[optId]
                if opt and opt.SetValue then pcall(function() opt:SetValue(val) end) end
            end
            local fpsOpt = Fluent.Options.TargetFPSCapDrop
            if fpsOpt and fpsOpt.SetValue then
                pcall(function() fpsOpt:SetValue("15 FPS (Treo 3–5 Acc / MuMu)") end)
            end
        end
        if type(RuntimeEnv.HAOTOOL_CLEAR_ALL_ESP) == "function" then
            pcall(RuntimeEnv.HAOTOOL_CLEAR_ALL_ESP)
        end
        Perf.SetMultiAccMode(true, true)
        Perf.SetHideDamageCounter(true)
        Perf.SetClearVFX(true)
        Perf.RunBoost(true, true)
        Perf.RunRamCleanup(false)
        if disable3D == true then
            Perf.Set3DRenderDisabled(true)
            if Fluent and Fluent.Options and Fluent.Options.Disable3DRenderToggle and Fluent.Options.Disable3DRenderToggle.SetValue then
                pcall(function() Fluent.Options.Disable3DRenderToggle:SetValue(true) end)
            end
            if type(RuntimeEnv.HAOTOOL_TOGGLE_MENU) == "function" and RuntimeEnv.HAOTOOL_MENU_VISIBLE == true then
                pcall(RuntimeEnv.HAOTOOL_TOGGLE_MENU)
            end
        end
        notify(
            "🖥️ Đã tối ưu Treo Nhiều Acc (MuMu Player)",
            disable3D
                and "10 FPS (tắt 3D) + Tắt âm/VFX/Bóng/ESP + Chống OOM 500MB + Tự Reconnect có độ trễ tránh nghẽn!"
                or "15 FPS + Tắt âm/VFX/Bóng/ESP/Hoạt ảnh + Chống OOM 500MB + Tự Reconnect đa acc!",
            7
        )
    end

    Perf.ApplyMultiFeaturePreset = function()
        local presetValues = {
            AutoAntiCrash = true,
            AutoReconnect = true,
            AutoFPSBoost = true,
            AutoClearVFX = true,
            HideDamageCounter = true,
            NoAttackAnimation = true,
            SafetyMode = true,
            TargetFPSCap = 30,
        }
        for k, v in pairs(presetValues) do
            _G[k] = v
        end
        local optMap = {
            AutoAntiCrashToggle = true,
            AutoReconnectToggle = true,
            AutoFPSBoostToggle = true,
            AutoClearVFXToggle = true,
            HideDamageCounterToggle = true,
            NoAttackAnimationToggle = true,
            SafetyModeToggle = true,
        }
        if Fluent and Fluent.Options then
            for optId, val in pairs(optMap) do
                local opt = Fluent.Options[optId]
                if opt and opt.SetValue then pcall(function() opt:SetValue(val) end) end
            end
        end
        Perf.ApplyFPSCap(30)
        Perf.SetHideDamageCounter(true)
        Perf.SetClearVFX(true)
        Perf.RunBoost(true, true)
        Perf.RunRamCleanup(false)
        notify(
            "🛡️ Đã bật chế độ Đa Chức Năng Chống Văng!",
            "Giới hạn 30 FPS + Tắt VFX/Bóng/Damage Counter/Hoạt ảnh + Tự dọn RAM + Tự kết nối lại.\n💡 Mẹo: Treo lâu hãy bật thêm 'Tắt Render 3D' để giảm thêm 70% RAM!",
            8
        )
    end

    Perf.Cleanup = function()
        pcall(function() RunService:Set3dRenderingEnabled(true) end)
        setAudioMuted(false)
        destroyAfkOverlay()
    end

    RuntimeEnv.HAOTOOL_PERF = Perf

    -- Khởi tạo tự động theo cấu hình người dùng sau khi UI mở mượt hoàn toàn (3.2s)
    task.spawn(function()
        task.wait(3.2)
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        if _G.MultiAccMode then Perf.SetMultiAccMode(true, true) end
        if _G.AutoClearVFX then ensureVfxHooks() end
        if _G.HideDamageCounter then Perf.SetHideDamageCounter(true) end
        if _G.TargetFPSCap then Perf.ApplyFPSCap(_G.TargetFPSCap) end
        if _G.AutoFPSBoost then Perf.RunBoost(true, true) end
        if _G.Disable3DRender then Perf.Set3DRenderDisabled(true) end
    end)

    -- Vòng Anti-Crash & Dọn RAM 2 tầng chủ động (chặn OOM trước khi Android/MuMu LMK đóng app ở 750–900MB)
    local autoProtectedTier1 = false
    local autoProtectedTier2 = false
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            local multiOn = _G.MultiAccMode == true
            task.wait(multiOn and 12 or 15)
            if _G.AutoAntiCrash == true then
                local totalMb, luaMb = Perf.GetMemoryMb()
                local activeCnt = Perf.GetActiveFeatureCount()
                local tier1Mb = multiOn and 500 or 580
                local tier2Mb = multiOn and 640 or 720
                if totalMb >= tier2Mb or luaMb >= 58 then
                    if not autoProtectedTier2 then
                        autoProtectedTier2 = true
                        optimizeLightingAndTerrain()
                        ensureVfxHooks()
                        Perf.SetHideDamageCounter(true)
                        setAudioMuted(true)
                        stripOtherPlayerCosmetics()
                        local targetCap = (multiOn or _G.Disable3DRender) and 10 or 20
                        if (tonumber(_G.TargetFPSCap) or 60) > targetCap or (tonumber(_G.TargetFPSCap) or 60) == 0 then
                            Perf.ApplyFPSCap(targetCap)
                        end
                    end
                    Perf.RunRamCleanup(false)
                elseif totalMb >= tier1Mb or luaMb >= 38 or activeCnt >= 3 then
                    if not autoProtectedTier1 and (totalMb >= tier1Mb or activeCnt >= 4) then
                        autoProtectedTier1 = true
                        optimizeLightingAndTerrain()
                        ensureVfxHooks()
                        Perf.SetHideDamageCounter(true)
                        local capLim = multiOn and 15 or 30
                        if (tonumber(_G.TargetFPSCap) or 60) > capLim or (tonumber(_G.TargetFPSCap) or 60) == 0 then
                            Perf.ApplyFPSCap(capLim)
                        end
                    end
                    Perf.RunRamCleanup(false)
                else
                    pcall(function() collectgarbage("step", 160) end)
                end
            end
        end
    end)

    -- Cập nhật thông số + trạng thái live trên màn hình AFK mỗi 2.0s khi đang tắt 3D
    task.spawn(function()
        while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
            task.wait(afkOverlayGui and 2.0 or 5.0)
            if afkOverlayGui then
                updateAfkOverlayText()
            end
        end
    end)
end)()
