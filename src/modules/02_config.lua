------------------------------------------------------------
-- PHẦN 2: BIẾN CẤU HÌNH TOÀN CỤC
------------------------------------------------------------

;(function()
local function setDefault(key, value)
    if _G[key] == nil then
        _G[key] = value
    end
end

-- Farm & chiến đấu
setDefault("AutoFarmLevel", false)
setDefault("AutoFarmBossQuest", true)
setDefault("AutoFarmMastery", false)
setDefault("MasteryWeapon", "Melee")
setDefault("AutoFarmFruitMastery", false)
setDefault("FruitFinisherUniversal", false)
setDefault("FruitMasteryHpPct", 25)
setDefault("FruitMasteryPrepWeapon", "Melee")
setDefault("FruitMasteryMode", "Quest")
setDefault("FruitMasterySkillZ", true)
setDefault("FruitMasterySkillX", true)
setDefault("FruitMasterySkillC", true)
setDefault("FruitMasterySkillV", true)
setDefault("FruitMasterySkillF", false)
setDefault("FruitMasteryAllowM1", false)
setDefault("AutoFarmBoss", false)
setDefault("SelectedBoss", "")
setDefault("AutoFarmSeaBeast", false)
setDefault("AutoSailSeaEvent", false)
setDefault("SeaDangerLevel", "Danger 6 (??? — Mirage / Kitsune / Tiền Sử / Leviathan)")
setDefault("SelectedBoatName", "Guardian")
setDefault("SeaBoatSpeed", 220)
setDefault("AutoHuntSeaBeast", true)
setDefault("AutoHuntTerrorshark", true)
setDefault("AutoHuntSeaMobs", true)
setDefault("AutoHuntShipRaid", true)
setDefault("SeaUseMelee", true)
setDefault("SeaMeleeZ", true)
setDefault("SeaMeleeX", true)
setDefault("SeaMeleeC", true)
setDefault("SeaUseFruit", true)
setDefault("SeaFruitZ", true)
setDefault("SeaFruitX", true)
setDefault("SeaFruitC", true)
setDefault("SeaFruitV", true)
setDefault("SeaFruitF", false)
setDefault("SeaUseSword", true)
setDefault("SeaSwordZ", true)
setDefault("SeaSwordX", true)
setDefault("SeaUseGun", true)
setDefault("SeaGunZ", true)
setDefault("SeaGunX", true)
setDefault("AutoMirageIsland", false)
setDefault("AutoMirageChest", true)
setDefault("AutoKitsuneIsland", false)
setDefault("AutoPrehistoricIsland", false)
setDefault("AutoFrozenDimension", false)
setDefault("AutoFactory", false)
setDefault("AutoPirateRaid", false)
setDefault("AutoCakePrince", false)
setDefault("AutoDoughKing", false)
setDefault("DoughKingMode", "Tự động toàn trình (10 Cocoa → Săn Elite/Cầu mộ → Ghép Chén → 500 Quái → Mở Dough King)")
setDefault("DoughKingSafeBuffer", true)
setDefault("AutoEliteHunter", false)
setDefault("AutoEventBoss", false)
setDefault("AutoDarkbeard", false)
setDefault("AutoFistOfDarkness", false)
setDefault("FistHuntMethod", "Hybrid (Quét Rương 1 vòng → Săn Sea Beast Biển 2)")
setDefault("AutoSummonDarkbeardWithFist", false)
setDefault("AutoCursedCaptain", false)
setDefault("AutoMagnetEvent", false)
setDefault("AutoAwakenedBoss", false)
setDefault("AutoHolidayEvent", false)
setDefault("AutoChristmasEvent", false)
setDefault("AutoFarmCandy", false)
setDefault("CandyIncludeNorthPole", false)
setDefault("ChristmasHourlyPresents", true)
setDefault("ChristmasDeliveries", true)
setDefault("ChristmasFarmGiftBoxes", true)
setDefault("ChristmasAutoKrampus", false)
setDefault("ChristmasAutoGacha", false)
setDefault("AutoSeaDungeon", false)
setDefault("DungeonUnequipForMirror", true)
setDefault("EventNotifier", true)
setDefault("AutoFarmObs", false)
setDefault("AutoFarmBone", false)
setDefault("AutoRandomBone", false)
setDefault("AutoSummonBossItems", true)
setDefault("PreferFistForCyborg", true)
setDefault("AutoUnlockMeleeItems", true)
setDefault("AutoFarmFragment", false)
setDefault("AutoFarmChest", false)
setDefault("SelectWeapon", "Melee")
setDefault("FarmMethod", "Quest")
setDefault("SelectedMob", "")
setDefault("BringMob", true)
setDefault("BringRadius", 420)
setDefault("FarmHeight", 24)
setDefault("FarmDistance", 0)
setDefault("HoldFarmPosition", true)
setDefault("FreezeTarget", true)
setDefault("AttackDelay", 0.03)
setDefault("BackgroundAttack", true)
setDefault("NoAttackAnimation", false)
setDefault("HitboxSize", 12)
setDefault("SafetyMode", true)
setDefault("UseSea3Portals", true)
setDefault("AutoSkill", false)
setDefault("SkillCooldown", 1.5)

-- Raid
setDefault("AutoRaid", false)
setDefault("AutoRaidFarm", false)
setDefault("AutoAwakening", false)
setDefault("AutoLawRaid", false)
setDefault("RaidChip", "Flame")
setDefault("UseCheapFruitForRaid", true)
setDefault("RaidMaxFruitPrice", 600000)

-- Fruit
setDefault("AutoFruitFinder", false)
setDefault("AutoCollectFruit", false)
setDefault("AutoStoreFruit", true)
setDefault("AutoBuyChipOnDupFruit", false)
setDefault("AutoRaidOnDupFruit", true)
setDefault("FruitESP", false)
setDefault("AutoGachaFruit", false)

-- ESP
setDefault("ESPPlayer", false)
setDefault("ESPMob", false)
setDefault("ESPBoss", false)
setDefault("ESPChest", false)
setDefault("ESPGiftBox", false)
setDefault("ESPGiftBoxDebug", false)
setDefault("ESPFlower", false)
setDefault("ESPIsland", false)
setDefault("ESPDistance", 2000)
setDefault("ESPPlayerColor", Color3.fromRGB(0, 170, 255))
setDefault("ESPMobColor", Color3.fromRGB(255, 85, 85))
setDefault("ESPBossColor", Color3.fromRGB(255, 170, 0))
setDefault("ESPFruitColor", Color3.fromRGB(170, 0, 255))
setDefault("ESPChestColor", Color3.fromRGB(255, 255, 0))
setDefault("ESPGiftBoxColor", Color3.fromRGB(0, 255, 220))
setDefault("ESPFlowerColor", Color3.fromRGB(255, 100, 200))
setDefault("ESPTeamCheck", true)

-- Combat
setDefault("AutoHaki", true)
setDefault("AutoKen", true)
setDefault("AutoObsV2", false)
setDefault("AutoDodgeBoss", true)
setDefault("AutoDodge", false)
setDefault("AutoSaberQuest", false)
setDefault("AutoElectricV1Quest", false)
setDefault("AutoFightingStyleQuest", false)
setDefault("SelectedFightingStyleAuto", "All_V1_V2")
setDefault("AutoFSHopBoss", false)
setDefault("AutoSwordQuest", false)
setDefault("SelectedSwordAuto", "CDK_Full")
setDefault("AutoSwordHopBoss", false)
setDefault("AutoSoulGuitar", false)
setDefault("SoulGuitarAutoHopFullMoon", false)
setDefault("SoulGuitarAutoMaterials", true)
setDefault("AutoSecret3000", false)
setDefault("AutoSecret3000DoNow", false)
setDefault("AutoSecret3000ByMap", false)
setDefault("AutoSecret3000Patrol", true)
setDefault("AutoSecret3000Hop", false)
setDefault("Secret3000Strategy", "Lộ trình NoopBF Tối Ưu (Ưu tiên -> Làm Ngay -> Sự kiện)")
setDefault("SelectedSecretIsland", "Auto (Tuần tra toàn bộ 13 đảo)")
setDefault("Secret3000ESP", false)
setDefault("AutoSea2Quest", false)
setDefault("AutoSea3Quest", false)
setDefault("SelectedFightingStyleShop", "Dark Step")

-- Nâng Tộc (Race V2 / V3 / V4)
setDefault("AutoRaceV2", false)
setDefault("AutoRaceV3", false)
setDefault("AutoRaceV4", false)
setDefault("AutoRaceV4SailMirage", true)
setDefault("AutoRaceV4KillTrialPvP", true)
setDefault("AutoRaceV4Train", false)
setDefault("AutoRaceV4HopFullMoon", false)
setDefault("AutoCyborgRace", false)
setDefault("CyborgFistInserted", false)
setDefault("CyborgChestHop", true)
setDefault("CyborgCollectFruit", true)
setDefault("AutoMirageGear", false)
setDefault("AutoRaceTrial", false)
setDefault("AutoRaceV3Skill", false)

-- Misc
setDefault("WalkSpeedHack", false)
setDefault("WalkSpeedVal", 50)
setDefault("JumpPowerHack", false)
setDefault("JumpPowerVal", 100)
setDefault("InfiniteJump", false)
setDefault("InfiniteEnergy", false)
setDefault("AntiAFK", true)
setDefault("AutoStats", false)
setDefault("StatToUpgrade", "Melee")
setDefault("ServerHopNoFruit", false)
setDefault("FruitHopDelay", 4)
setDefault("FruitHopPreferLow", false)
setDefault("FruitHopGhoulBoss", true)
setDefault("FruitHopAutoBuyGhoul", false)
setDefault("FruitHopFactory", true)
setDefault("FruitHopServerBoss", true)
setDefault("FruitHopPirateRaid", true)
setDefault("FruitHopAllMapBoss", false)
setDefault("LowServerMaxPlayers", 5)
setDefault("AutoRedeemExpCodes", false)
setDefault("AutoRedeemResetCodes", false)
setDefault("AutoChooseTeam", true)
setDefault("PreferredTeam", "Pirates")
setDefault("ShowCenterStopButton", true)
setDefault("AutoHopAdmin", true)
setDefault("AutoAntiCrash", true)
setDefault("AutoReconnect", true)
setDefault("AutoFPSBoost", false)
setDefault("AutoClearVFX", true)
setDefault("HideDamageCounter", false)
setDefault("Disable3DRender", false)
setDefault("TargetFPSCap", 60)
setDefault("MultiAccMode", false)
setDefault("AutoUpdateFromGit", false)
setDefault("HAOTOOL_GIT_URL", "https://raw.githubusercontent.com/NePreby/auto_farm/main/main.lua")

-- Teleport
setDefault("SelectedIsland", "")
setDefault("SelectedNPC", "")
setDefault("SelectedBossTP", "")
end)()
-- ====== GIỮ TRẠNG THÁI KHI CHUYỂN SERVER (LẦN ĐẦU VÀO GAME TUYỆT ĐỐI TẮT TOÀN BỘ AUTO!) ======
local teleportState = RuntimeEnv.HAOTOOL_TELEPORT_STATE
RuntimeEnv.HAOTOOL_TELEPORT_STATE = nil

;(function()
    local ALL_ACTION_AUTO_KEYS = {
        "AutoFarmLevel", "AutoFarmMastery", "AutoFarmFruitMastery", "FruitFinisherUniversal", "AutoFarmBoss",
        "AutoCyborgRace", "AutoFistOfDarkness", "AutoRaceV2", "AutoRaceV3", "AutoRaceV4", "AutoRaceV4Train", "AutoMirageGear", "AutoRaceTrial",
        "AutoSailSeaEvent", "AutoFarmSeaBeast", "AutoMirageIsland", "AutoKitsuneIsland",
        "AutoPrehistoricIsland", "AutoFrozenDimension", "AutoSeaDungeon", "AutoFactory", "AutoPirateRaid",
        "AutoCakePrince", "AutoDoughKing", "AutoEliteHunter", "AutoEventBoss", "AutoDarkbeard", "AutoCursedCaptain",
        "AutoMagnetEvent", "AutoAwakenedBoss", "AutoHolidayEvent",
        "AutoChristmasEvent", "AutoFarmCandy", "ChristmasAutoKrampus", "ChristmasAutoGacha",
        "AutoFarmObs", "AutoFarmBone", "AutoRandomBone",
        "AutoFarmFragment", "AutoFarmChest",
        "AutoRaid", "AutoRaidFarm", "AutoAwakening", "AutoLawRaid",
        "AutoFruitFinder", "AutoCollectFruit", "AutoGachaFruit", "ServerHopNoFruit",
        "AutoSaberQuest", "AutoElectricV1Quest", "AutoFightingStyleQuest", "AutoSwordQuest", "AutoSoulGuitar",
        "AutoSecret3000", "AutoSecret3000DoNow", "AutoSecret3000ByMap", "AutoSea2Quest", "AutoSea3Quest",
        "AutoRedeemExpCodes", "AutoRedeemResetCodes",
    }
    RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS = ALL_ACTION_AUTO_KEYS

    if not RuntimeEnv.HAOTOOL_DUP_CHIP_DEFAULT_OFF_V542 then
        RuntimeEnv.HAOTOOL_DUP_CHIP_DEFAULT_OFF_V542 = true
        _G.AutoBuyChipOnDupFruit = false
    end

    local isValidHopResume = type(teleportState) == "table"
        and teleportState.PendingHopResume == true
        and teleportState.UserActivatedSession == true
        and (teleportState.ForceManualReload == true
            or (type(teleportState.HopArmedAtUnix) == "number" and math.abs(os.time() - teleportState.HopArmedAtUnix) <= 300))

    if isValidHopResume then
        local hadV524 = teleportState.TeamDefaultV524 == true
        local hadDupChipV542 = teleportState.DupChipDefaultOffV542 == true
        for key, value in pairs(teleportState) do
            if key ~= "PendingHopResume" and key ~= "UserActivatedSession" and key ~= "HopArmedAtUnix"
                and key ~= "AllowSameJobRejoin" and key ~= "ForceManualReload"
                and key ~= "SavedAtUnix" and key ~= "SourceJobId"
                and key ~= "TeamDefaultMigrated" and key ~= "TeamDefaultV524"
                and key ~= "DupChipDefaultOffV542" then
                _G[key] = value
            end
        end
        if not hadV524 then
            _G.AutoChooseTeam = true
        end
        if not hadDupChipV542 then
            _G.AutoBuyChipOnDupFruit = false
        end
        if _G.ServerHopNoFruit == true then
            _G.AutoCollectFruit = true
            _G.AutoStoreFruit = true
        end
        RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO = true
        local curJobId = tostring(game.JobId or "")
        if curJobId ~= "" and type(RuntimeEnv.HAOTOOL_SERVER_HOP_CACHE) ~= "table" then
            RuntimeEnv.HAOTOOL_SERVER_HOP_CACHE = {
                JobId = curJobId,
                State = teleportState,
                ConsumedAt = os.clock(),
            }
        end
    else
        teleportState = nil
        RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO = false
        for _, autoKey in ipairs(ALL_ACTION_AUTO_KEYS) do
            _G[autoKey] = false
        end
        _G.AutoBuyChipOnDupFruit = false
    end
end)()

-- Cấu hình cũ có thể lưu cả hai chế độ. Festive không được tiêu Beli.
if _G.ChristmasAutoGacha then
    _G.AutoGachaFruit = false
end

-- Level, Mastery và Fruit Mastery dùng chung quyền di chuyển; không cho tranh nhau.
if _G.AutoFarmLevel and _G.AutoFarmMastery then
    _G.AutoFarmMastery = false
end
if _G.AutoFarmFruitMastery then
    _G.AutoFarmLevel = false
    _G.AutoFarmMastery = false
end

local TELEPORT_STATE_FILE = "HaoToolHub/session.json"
local TELEPORT_SCRIPT_FILE = "HaoToolHub/autoload.lua"
local saveTeleportState, teleportReloadReady
;(function()
local TELEPORT_STATE_KEYS = {
    "AutoFarmLevel", "AutoFarmBossQuest", "AutoFarmMastery", "MasteryWeapon",
    "AutoFarmFruitMastery", "FruitFinisherUniversal", "FruitMasteryHpPct", "FruitMasteryPrepWeapon", "FruitMasteryMode",
    "FruitMasterySkillZ", "FruitMasterySkillX", "FruitMasterySkillC", "FruitMasterySkillV", "FruitMasterySkillF", "FruitMasteryAllowM1",
    "AutoFarmBoss", "SelectedBoss", "AutoFarmSeaBeast", "AutoSailSeaEvent", "SeaDangerLevel", "SelectedBoatName", "SeaBoatSpeed",
    "AutoHuntSeaBeast", "AutoHuntTerrorshark", "AutoHuntSeaMobs", "AutoHuntShipRaid",
    "SeaUseMelee", "SeaMeleeZ", "SeaMeleeX", "SeaMeleeC",
    "SeaUseFruit", "SeaFruitZ", "SeaFruitX", "SeaFruitC", "SeaFruitV", "SeaFruitF",
    "SeaUseSword", "SeaSwordZ", "SeaSwordX",
    "SeaUseGun", "SeaGunZ", "SeaGunX",
    "AutoMirageIsland", "AutoMirageChest", "AutoKitsuneIsland", "AutoPrehistoricIsland", "AutoFrozenDimension", "AutoSeaDungeon", "DungeonUnequipForMirror", "AutoFactory",
    "AutoPirateRaid", "AutoCakePrince", "AutoDoughKing", "DoughKingMode", "DoughKingSafeBuffer", "AutoEliteHunter", "AutoEventBoss", "AutoDarkbeard", "AutoFistOfDarkness", "FistHuntMethod", "AutoSummonDarkbeardWithFist", "AutoCursedCaptain", "AutoMagnetEvent", "AutoAwakenedBoss", "AutoHolidayEvent", "AutoChristmasEvent", "AutoFarmCandy", "CandyIncludeNorthPole", "ChristmasHourlyPresents", "ChristmasDeliveries", "ChristmasFarmGiftBoxes", "ChristmasAutoKrampus", "ChristmasAutoGacha", "EventNotifier",
    "AutoFarmObs", "AutoFarmBone", "AutoRandomBone", "AutoSummonBossItems", "PreferFistForCyborg", "AutoUnlockMeleeItems", "AutoFarmFragment", "AutoFarmChest",
    "SelectWeapon", "FarmMethod", "SelectedMob",
    "BringMob", "BringRadius", "FarmHeight", "FarmDistance",
    "HoldFarmPosition", "FreezeTarget", "AttackDelay", "BackgroundAttack", "NoAttackAnimation", "HitboxSize",
    "SafetyMode", "UseSea3Portals", "AutoSkill", "SkillCooldown",
    "AutoRaid", "AutoRaidFarm", "AutoAwakening", "AutoLawRaid", "RaidChip", "UseCheapFruitForRaid", "RaidMaxFruitPrice",
    "AutoHaki", "AutoKen", "AutoObsV2", "AutoDodgeBoss", "AutoDodge", "AutoSaberQuest", "AutoElectricV1Quest", "AutoFightingStyleQuest", "SelectedFightingStyleAuto", "AutoFSHopBoss", "AutoSwordQuest", "SelectedSwordAuto", "AutoSwordHopBoss", "AutoSoulGuitar", "SoulGuitarAutoHopFullMoon", "SoulGuitarAutoMaterials", "AutoSecret3000", "AutoSecret3000DoNow", "AutoSecret3000ByMap", "AutoSecret3000Patrol", "AutoSecret3000Hop", "Secret3000Strategy", "SelectedSecretIsland", "Secret3000ESP", "AutoSea2Quest", "AutoSea3Quest", "SelectedFightingStyleShop",
    "AutoRaceV2", "AutoRaceV3", "AutoRaceV4", "AutoRaceV4SailMirage", "AutoRaceV4KillTrialPvP", "AutoRaceV4Train", "AutoRaceV4HopFullMoon", "AutoCyborgRace", "CyborgFistInserted", "CyborgChestHop", "CyborgCollectFruit", "AutoMirageGear", "AutoRaceTrial", "AutoRaceV3Skill",
    "AutoFruitFinder", "AutoCollectFruit", "AutoStoreFruit", "AutoBuyChipOnDupFruit", "AutoRaidOnDupFruit", "FruitESP", "AutoGachaFruit",
    "ESPPlayer", "ESPMob", "ESPBoss", "ESPChest", "ESPGiftBox", "ESPGiftBoxDebug", "ESPFlower",
    "ESPIsland", "ESPDistance", "ESPTeamCheck",
    "WalkSpeedHack", "WalkSpeedVal", "JumpPowerHack", "JumpPowerVal",
    "InfiniteJump", "InfiniteEnergy", "AntiAFK",
    "AutoStats", "StatToUpgrade", "ServerHopNoFruit", "FruitHopDelay", "FruitHopPreferLow", "FruitHopGhoulBoss", "FruitHopAutoBuyGhoul", "FruitHopFactory", "FruitHopServerBoss", "FruitHopPirateRaid", "FruitHopAllMapBoss", "LowServerMaxPlayers",
    "AutoRedeemExpCodes", "AutoRedeemResetCodes",
    "AutoChooseTeam", "PreferredTeam", "ShowCenterStopButton",
    "AutoHopAdmin", "AutoAntiCrash", "AutoReconnect", "AutoFPSBoost", "AutoClearVFX", "HideDamageCounter", "Disable3DRender", "TargetFPSCap", "MultiAccMode", "AutoUpdateFromGit", "HAOTOOL_GIT_URL",
    "SelectedIsland", "SelectedNPC", "SelectedBossTP",
}

local TELEPORT_FOLDER = "HaoToolHub"
local lastTeleportStateJson = ""
local hopTicketArmedUntil = 0
local hopTicketArmedUnix = 0
local hopTicketAllowSameJob = false

local function collectTeleportState(markPendingHop, allowSameJob)
    local state = {}
    for _, key in ipairs(TELEPORT_STATE_KEYS) do
        local value = _G[key]
        local valueType = type(value)
        if valueType == "boolean" or valueType == "number" or valueType == "string" then
            state[key] = value
        end
    end
    local hasActiveAuto = false
    local actionKeys = RuntimeEnv.HAOTOOL_ACTION_AUTO_KEYS
    if type(actionKeys) == "table" then
        for _, autoKey in ipairs(actionKeys) do
            if state[autoKey] == true then
                hasActiveAuto = true
                break
            end
        end
    end
    state.TeamDefaultMigrated = true
    state.TeamDefaultV524 = true
    state.DupChipDefaultOffV542 = true
    state.SavedAtUnix = os.time()
    state.SourceJobId = tostring(game.JobId or "")
    -- CHỈ đóng dấu vé Hop 1-lần khi chính tay người dùng đã bật Auto trong phiên này VÀ đang thực hiện chuyển server; giữ chốt trong lúc teleport đang bắt tay!
    local ticketArmed = (markPendingHop == true) or (hopTicketArmedUntil > os.clock())
    local sessionActivated = (RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO == true) or (RuntimeEnv.HAOTOOL_UI_READY == true and hasActiveAuto)
    if ticketArmed and sessionActivated and hasActiveAuto then
        state.PendingHopResume = true
        state.UserActivatedSession = true
        state.HopArmedAtUnix = (hopTicketArmedUnix > 0 and hopTicketArmedUnix or os.time())
        if allowSameJob == true or hopTicketAllowSameJob then
            state.AllowSameJobRejoin = true
        end
    else
        state.PendingHopResume = false
        state.UserActivatedSession = false
        state.HopArmedAtUnix = 0
    end
    return state
end

local function ensureTeleportFolder()
    pcall(function()
        if makefolder and (not isfolder or not isfolder(TELEPORT_FOLDER)) then
            makefolder(TELEPORT_FOLDER)
        end
    end)
end

function saveTeleportState(markPendingHop, allowSameJob)
    if markPendingHop == true then
        hopTicketArmedUntil = os.clock() + 60
        hopTicketArmedUnix = os.time()
        hopTicketAllowSameJob = (allowSameJob == true) or hopTicketAllowSameJob
    elseif markPendingHop == false then
        hopTicketArmedUntil = 0
        hopTicketArmedUnix = 0
        hopTicketAllowSameJob = false
    end
    if type(writefile) ~= "function" then return false end
    ensureTeleportFolder()

    local stateObj = collectTeleportState(markPendingHop == true, allowSameJob == true)
    local savedUnix = stateObj.SavedAtUnix
    stateObj.SavedAtUnix = nil
    local httpSvc = game:GetService("HttpService")
    local okSig, sigJson = pcall(function()
        return httpSvc:JSONEncode(stateObj)
    end)
    if not okSig then return false end
    if markPendingHop == nil and sigJson == lastTeleportStateJson then return true end

    stateObj.SavedAtUnix = savedUnix or os.time()
    local okEnc, encoded = pcall(function()
        return httpSvc:JSONEncode(stateObj)
    end)
    if not okEnc then return false end

    local saved = pcall(function()
        writefile(TELEPORT_STATE_FILE, encoded)
    end)
    if saved then lastTeleportStateJson = sigJson end
    return saved
end

RuntimeEnv.HAOTOOL_CAPTURE_INPLACE_RELOAD = function()
    if RuntimeEnv.HAOTOOL_USER_ACTIVATED_AUTO ~= true then return false end
    local snap = collectTeleportState(true, true)
    if snap.PendingHopResume == true then
        snap.ForceManualReload = true
        RuntimeEnv.HAOTOOL_TELEPORT_STATE = snap
        return true
    end
    return false
end

local function ensureAutoloadScriptOnDisk(requireFreshWrite)
    if RuntimeEnv.HAOTOOL_SOURCE_SAVED == true then
        return true
    end
    local hasCached = type(RuntimeEnv.HAOTOOL_CACHED_SOURCE) == "string" and #RuntimeEnv.HAOTOOL_CACHED_SOURCE > 100
    if requireFreshWrite == true and hasCached and type(writefile) == "function" then
        ensureTeleportFolder()
        local okW = pcall(writefile, TELEPORT_SCRIPT_FILE, RuntimeEnv.HAOTOOL_CACHED_SOURCE)
        if okW then
            RuntimeEnv.HAOTOOL_SOURCE_SAVED = true
            return true
        end
    end
    if type(isfile) == "function" then
        local okF, exists = pcall(isfile, TELEPORT_SCRIPT_FILE)
        if okF and exists == true then
            if not hasCached then
                RuntimeEnv.HAOTOOL_SOURCE_SAVED = true
            end
            return true
        end
    end
    if type(writefile) == "function" and hasCached then
        ensureTeleportFolder()
        local okW = pcall(writefile, TELEPORT_SCRIPT_FILE, RuntimeEnv.HAOTOOL_CACHED_SOURCE)
        if okW then
            RuntimeEnv.HAOTOOL_SOURCE_SAVED = true
            return true
        end
    end
    return false
end

local function setupTeleportReload(forceRequeue, requireFreshWrite)
    local fluxusEnv = RuntimeEnv.fluxus
    local queueTeleport = queue_on_teleport or queueonteleport
        or (syn and syn.queue_on_teleport)
        or RuntimeEnv.queue_on_teleport or RuntimeEnv.queueonteleport
        or (type(fluxusEnv) == "table" and fluxusEnv.queue_on_teleport)
    if type(queueTeleport) ~= "function" or type(readfile) ~= "function" then
        return false
    end
    if not ensureAutoloadScriptOnDisk(requireFreshWrite == true) then
        return false
    end
    if forceRequeue == true then
        RuntimeEnv.HAOTOOL_TELEPORT_QUEUED = nil
    end
    if RuntimeEnv.HAOTOOL_TELEPORT_QUEUED then return true end

    local queuedLoader = [==[
task.spawn(function()
    local env = getgenv and getgenv() or _G
    if env.HAOTOOL_TELEPORT_BOOTING or env.HAOTOOL_RUNNING or env.HAOTOOL_BOOTSTRAPPING then return end
    env.HAOTOOL_TELEPORT_BOOTING = true
    env.HAOTOOL_TOGGLE_MENU = nil
    env.HAOTOOL_TELEPORT_QUEUED = nil
    env.HAOTOOL_SOURCE_SAVED = true

    local bannerGui, bannerLbl = nil, nil
    local function destroyBanner()
        if bannerGui then
            pcall(function() bannerGui:Destroy() end)
            bannerGui = nil
            bannerLbl = nil
        end
    end
    local function releaseAndExit()
        destroyBanner()
        if not env.HAOTOOL_RUNNING then
            env.HAOTOOL_TELEPORT_BOOTING = nil
        end
    end

    -- Tuyệt đối KHÔNG đọc/biên dịch autoload.lua (1.75MB) và KHÔNG tạo ScreenGui trong lúc ReplicatedFirst đang tải màn hình biển xanh!
    while not game:IsLoaded() do
        task.wait(0.35)
    end
    task.wait(2.2)

    local playersSvc = game:GetService("Players")
    local plr = playersSvc.LocalPlayer
    while not plr do
        task.wait(0.25)
        plr = playersSvc.LocalPlayer
    end

    local savedState = nil
    pcall(function()
        if type(readfile) == "function" then
            local raw = readfile("HaoToolHub/session.json")
            if type(raw) == "string" and #raw > 2 then
                savedState = game:GetService("HttpService"):JSONDecode(raw)
            end
        end
    end)

    local function normTeam(v)
        if type(v) ~= "string" or v == "" then return nil end
        local low = string.lower(v)
        if low:find("marine", 1, true) or low:find("hải quân", 1, true) or low:find("hai quan", 1, true) then
            return "Marines"
        end
        if low:find("pirate", 1, true) or low:find("hải tặc", 1, true) or low:find("hai tac", 1, true) then
            return "Pirates"
        end
        return nil
    end

    local explicitTeam = normTeam(env.Team) or normTeam(_G.Team)
    local validResume = type(savedState) == "table"
        and savedState.PendingHopResume == true
        and savedState.UserActivatedSession == true
        and type(savedState.HopArmedAtUnix) == "number"
        and math.abs(os.time() - savedState.HopArmedAtUnix) <= 300
    local autoPick = true
    if explicitTeam ~= nil then
        autoPick = true
    elseif type(savedState) == "table" and savedState.TeamDefaultV524 == true then
        autoPick = (savedState.AutoChooseTeam ~= false) or validResume
    end
    local prefTeam = explicitTeam
        or (type(savedState) == "table" and normTeam(savedState.PreferredTeam))
        or normTeam(env.PreferredTeam)
        or normTeam(_G.PreferredTeam)
        or "Pirates"

    local function updateBanner(txt)
        pcall(function()
            if not bannerGui or not bannerGui.Parent then
                local parentTarget = nil
                if type(gethui) == "function" then
                    local okH, h = pcall(gethui)
                    if okH and h then parentTarget = h end
                end
                if not parentTarget then
                    local okC, cg = pcall(function() return game:GetService("CoreGui") end)
                    if okC and cg then parentTarget = cg end
                end
                if not parentTarget then
                    parentTarget = plr:FindFirstChildOfClass("PlayerGui")
                end
                if not parentTarget then return end
                local old = parentTarget:FindFirstChild("HAOTOOL_TeamWaitBanner")
                if old then old:Destroy() end
                local sg = Instance.new("ScreenGui")
                sg.Name = "HAOTOOL_TeamWaitBanner"
                sg.ResetOnSpawn = false
                sg.DisplayOrder = 1500000
                sg.IgnoreGuiInset = true
                local pill = Instance.new("Frame")
                pill.Name = "Pill"
                pill.Size = UDim2.fromOffset(390, 32)
                pill.Position = UDim2.new(0.5, -195, 0, 12)
                pill.BackgroundColor3 = Color3.fromRGB(16, 19, 25)
                pill.BackgroundTransparency = 0.08
                pill.BorderSizePixel = 0
                pill.Active = false
                pill.Parent = sg
                local corner = Instance.new("UICorner")
                corner.CornerRadius = UDim.new(0, 8)
                corner.Parent = pill
                local stroke = Instance.new("UIStroke")
                stroke.Color = Color3.fromRGB(59, 130, 246)
                stroke.Thickness = 1
                stroke.Transparency = 0.35
                stroke.Parent = pill
                local lbl = Instance.new("TextLabel")
                lbl.Name = "Status"
                lbl.Size = UDim2.new(1, -20, 1, 0)
                lbl.Position = UDim2.fromOffset(10, 0)
                lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.GothamMedium
                lbl.TextSize = 12
                lbl.TextColor3 = Color3.fromRGB(226, 232, 240)
                lbl.TextXAlignment = Enum.TextXAlignment.Center
                lbl.TextTruncate = Enum.TextTruncate.AtEnd
                lbl.Active = false
                lbl.Parent = pill
                sg.Parent = parentTarget
                bannerGui = sg
                bannerLbl = lbl
            end
            if bannerLbl then bannerLbl.Text = txt end
        end)
    end

    local function isGuiChainVis(node, pg)
        if not node or not node.Parent or not pg then return false end
        local cur = node
        local hasSg = false
        while cur and cur ~= pg do
            if cur:IsA("GuiObject") then
                if not cur.Visible then return false end
            elseif cur:IsA("ScreenGui") then
                if not cur.Enabled then return false end
                hasSg = true
            end
            cur = cur.Parent
        end
        return cur == pg and hasSg
    end

    local function findChooseGui()
        local pg = plr:FindFirstChildOfClass("PlayerGui")
        if not pg then return nil end
        local minG = pg:FindFirstChild("Main (minimal)")
        local minC = minG and minG:FindFirstChild("ChooseTeam")
        if minC and isGuiChainVis(minC, pg) then return minC end
        local mainG = pg:FindFirstChild("Main")
        local mainC = mainG and mainG:FindFirstChild("ChooseTeam")
        if mainC and isGuiChainVis(mainC, pg) then return mainC end
        for _, desc in ipairs(pg:GetDescendants()) do
            if desc.Name == "ChooseTeam" and isGuiChainVis(desc, pg) then
                return desc
            end
        end
        return nil
    end

    local function findTeamBtn(cg, pg)
        if not cg then return nil end
        local container = cg:FindFirstChild("Container")
        local teamNode = container and container:FindFirstChild(prefTeam)
        if teamNode then
            local frame = teamNode:FindFirstChild("Frame")
            local textBtn = frame and frame:FindFirstChild("TextButton")
            if textBtn and textBtn:IsA("GuiButton") and isGuiChainVis(textBtn, pg) then return textBtn end
            local vp = frame and frame:FindFirstChild("ViewportFrame")
            local vpBtn = vp and vp:FindFirstChild("TextButton")
            if vpBtn and vpBtn:IsA("GuiButton") and isGuiChainVis(vpBtn, pg) then return vpBtn end
            local anyBtn = teamNode:FindFirstChildWhichIsA("TextButton", true) or teamNode:FindFirstChildWhichIsA("GuiButton", true)
            if anyBtn and isGuiChainVis(anyBtn, pg) then return anyBtn end
        end
        local keywords = prefTeam == "Marines" and {"marine", "hải quân", "hai quan"} or {"pirate", "hải tặc", "hai tac"}
        for _, obj in ipairs(cg:GetDescendants()) do
            if obj:IsA("GuiButton") and isGuiChainVis(obj, pg) then
                local parts = {obj.Name}
                if obj:IsA("TextButton") and type(obj.Text) == "string" then
                    table.insert(parts, obj.Text)
                end
                for _, child in ipairs(obj:GetDescendants()) do
                    if child:IsA("TextLabel") and type(child.Text) == "string" and child.Text ~= "" then
                        table.insert(parts, child.Text)
                    end
                end
                local anc = obj.Parent
                for _ = 1, 4 do
                    if not anc or anc == cg then break end
                    table.insert(parts, anc.Name)
                    anc = anc.Parent
                end
                local joined = string.lower(table.concat(parts, " "))
                for _, kw in ipairs(keywords) do
                    if string.find(joined, kw, 1, true) then
                        return obj
                    end
                end
            end
        end
        return nil
    end

    local teamSpawnReadySince = nil
    local function isInGameNow()
        if plr.Team == nil or plr.Neutral == true then
            teamSpawnReadySince = nil
            return false
        end
        local ch = plr.Character
        local hm = ch and ch:FindFirstChildOfClass("Humanoid")
        local rp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not ch or not hm or hm.Health <= 0 or not rp then
            teamSpawnReadySince = nil
            return false
        end
        local data = plr:FindFirstChild("Data")
        if not data or not data:FindFirstChild("Level") then
            teamSpawnReadySince = nil
            return false
        end
        local pg = plr:FindFirstChildOfClass("PlayerGui")
        if not pg or not pg:FindFirstChild("Main") then
            teamSpawnReadySince = nil
            return false
        end
        teamSpawnReadySince = teamSpawnReadySince or os.clock()
        local cg = findChooseGui()
        if cg and (os.clock() - teamSpawnReadySince) < 2.2 then
            return false
        end
        return true
    end

    local vim = game:GetService("VirtualInputManager")
    local guiSvc = game:GetService("GuiService")
    local rs = game:GetService("ReplicatedStorage")
    local fireSig = env.firesignal or _G.firesignal
    local getConns = (type(getconnections) == "function" and getconnections) or env.getconnections

    local function fireSigClean(sig)
        if type(getConns) == "function" then
            local okC, conns = pcall(getConns, sig)
            if okC and type(conns) == "table" then
                for _, c in ipairs(conns) do
                    pcall(function()
                        if c.Enabled ~= false and c.Function ~= nil then
                            c:Fire()
                        end
                    end)
                end
            end
        end
        if type(fireSig) == "function" then
            pcall(fireSig, sig)
        end
    end

    local function activateTeamBtn(btn)
        if not btn or not btn.Parent then return false end
        fireSigClean(btn.Activated)
        task.wait(0.25)
        if plr.Team ~= nil and plr.Neutral == false then return true end
        fireSigClean(btn.MouseButton1Click)
        task.wait(0.15)
        if plr.Team ~= nil and plr.Neutral == false then return true end
        if btn.AbsoluteSize.X <= 10 or btn.AbsoluteSize.Y <= 10 then return false end
        local ancSg = btn:FindFirstAncestorWhichIsA("ScreenGui")
        local inset = Vector2.zero
        if not (ancSg and ancSg.IgnoreGuiInset == true) then
            pcall(function() inset = guiSvc:GetGuiInset() end)
        end
        local cx = math.floor(btn.AbsolutePosition.X + btn.AbsoluteSize.X * 0.5 + inset.X)
        local cy = math.floor(btn.AbsolutePosition.Y + btn.AbsoluteSize.Y * 0.5 + inset.Y)
        if cx <= 0 or cy <= 0 then return false end
        return pcall(function()
            vim:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
            task.wait(0.06)
            vim:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
        end)
    end

    local waitStartAt = os.clock()
    local chooseVisSince = nil
    local uiTriedAt = 0
    local setTeamTries = 0
    local lastSetTeamAt = 0

    while not isInGameNow() do
        if env.HAOTOOL_RUNNING or env.HAOTOOL_BOOTSTRAPPING then
            releaseAndExit()
            return
        end
        local pg = plr:FindFirstChildOfClass("PlayerGui")
        if plr.Team ~= nil and plr.Neutral == false then
            updateBanner("HAOTOOL • Đã vào phe, đang chờ nhân vật & HUD tải xong...")
        else
            local cg = findChooseGui()
            if cg and not chooseVisSince then
                chooseVisSince = os.clock()
            end
            if pg then
                if autoPick then
                    local elapsedWait = os.clock() - waitStartAt
                    local elapsedGui = chooseVisSince and (os.clock() - chooseVisSince) or 0
                    if cg and uiTriedAt == 0 and elapsedGui >= 1.8 then
                        local btn = findTeamBtn(cg, pg)
                        uiTriedAt = os.clock()
                        if btn then
                            updateBanner("HAOTOOL • Tự chọn phe " .. prefTeam .. " & khôi phục Auto...")
                            activateTeamBtn(btn)
                        end
                    elseif setTeamTries < 4
                        and ((uiTriedAt > 0 and (os.clock() - uiTriedAt) >= 1.0) or elapsedWait >= 3.2)
                        and (os.clock() - lastSetTeamAt) >= 2.0 then
                        setTeamTries = setTeamTries + 1
                        lastSetTeamAt = os.clock()
                        updateBanner("HAOTOOL • Đang tự vào phe " .. prefTeam .. " (" .. setTeamTries .. "/4)...")
                        local remotes = rs:FindFirstChild("Remotes")
                        local commF = remotes and remotes:FindFirstChild("CommF_")
                        if commF and commF:IsA("RemoteFunction") then
                            pcall(function() commF:InvokeServer("SetTeam", prefTeam) end)
                        end
                    elseif cg or elapsedWait >= 1.5 then
                        updateBanner("HAOTOOL • Đang chuẩn bị tự chọn phe " .. prefTeam .. "...")
                    end
                elseif cg then
                    updateBanner("HAOTOOL • Hãy chạm chọn Hải Tặc / Hải Quân để khôi phục Auto")
                end
            end
        end
        task.wait(0.30)
    end

    -- Chờ 2.8s sau khi vào nhân vật để Blox Fruits khởi tạo 100% Kho Vật Phẩm, Shop Trái & Cửa Hàng trước khi nạp HAOTOOL!
    updateBanner("HAOTOOL • Đã vào game, đang khởi động lại Auto...")
    task.wait(2.8)
    pcall(function()
        local pg = plr:FindFirstChildOfClass("PlayerGui")
        local minG = pg and pg:FindFirstChild("Main (minimal)")
        local minC = minG and minG:FindFirstChild("ChooseTeam")
        if minC and minC:IsA("GuiObject") and minC.Visible then minC.Visible = false end
        if minG and minG:IsA("ScreenGui") and minG.Enabled and pg:FindFirstChild("Main") then minG.Enabled = false end
        local mainG = pg and pg:FindFirstChild("Main")
        local mainC = mainG and mainG:FindFirstChild("ChooseTeam")
        if mainC and mainC:IsA("GuiObject") and mainC.Visible then mainC.Visible = false end
        local cam = workspace.CurrentCamera
        local ch = plr.Character
        local hm = ch and ch:FindFirstChildOfClass("Humanoid")
        if cam and hm and cam.CameraType == Enum.CameraType.Scriptable then
            cam.CameraSubject = hm
            cam.CameraType = Enum.CameraType.Custom
        end
    end)
    destroyBanner()
    if env.HAOTOOL_RUNNING or env.HAOTOOL_BOOTSTRAPPING then
        env.HAOTOOL_TELEPORT_BOOTING = nil
        return
    end

    env.HAOTOOL_TELEPORT_STATE = validResume and savedState or nil
    env.HAOTOOL_SERVER_HOP_CACHE = validResume and {
        JobId = tostring(game.JobId or ""),
        State = savedState,
        ConsumedAt = os.clock(),
    } or nil
    env.HAOTOOL_INV_QUIET_UNTIL = os.clock() + 5.0
    env.HAOTOOL_PREBOOT_SETTLED = true
    env.HAOTOOL_TELEPORT_BOOTING = nil

    local okRead, source = pcall(readfile, "HaoToolHub/autoload.lua")
    if not okRead or type(source) ~= "string" or #source < 100 then
        warn("[HAOTOOL] Không đọc được autoload.lua: " .. tostring(source))
        return
    end
    local runner, compileError = loadstring(source)
    if runner then
        local ok, runError = pcall(runner)
        if not ok then
            env.HAOTOOL_RUN_TOKEN = {}
            env.HAOTOOL_RUNNING = nil
            env.HAOTOOL_LAST_FATAL_ERROR = tostring(runError)
            warn("[HAOTOOL] Auto reload lỗi: " .. tostring(runError))
        else
            env.HAOTOOL_LAST_FATAL_ERROR = nil
        end
    else
        env.HAOTOOL_RUN_TOKEN = {}
        env.HAOTOOL_RUNNING = nil
        env.HAOTOOL_LAST_FATAL_ERROR = tostring(compileError)
        warn("[HAOTOOL] Không biên dịch được auto reload: " .. tostring(compileError))
    end
end)
    ]==]

    local queued = pcall(queueTeleport, queuedLoader)
    RuntimeEnv.HAOTOOL_TELEPORT_QUEUED = queued
    return queued
end

RuntimeEnv.HAOTOOL_PREPARE_TELEPORT = function(forceRequeue, allowSameJob)
    saveTeleportState(true, allowSameJob == true)
    return setupTeleportReload(forceRequeue == true, true)
end

teleportReloadReady = setupTeleportReload(false, false)
saveTeleportState(false)
pcall(function()
    trackConnection(Player.OnTeleport:Connect(function(tpState)
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        if tpState == Enum.TeleportState.Started
            or tpState == Enum.TeleportState.InProgress
            or tpState == Enum.TeleportState.WaitingForServer then
            if (RuntimeEnv.HAOTOOL_EMERGENCY_STOP_UNTIL or 0) > os.clock() then
                saveTeleportState(false)
            else
                saveTeleportState(true, false)
                ensureAutoloadScriptOnDisk(true)
            end
        elseif tpState == Enum.TeleportState.Failed then
            setupTeleportReload(true, true)
        end
    end))
end)
end)()

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        -- Chỉ ghi file khi cấu hình thay đổi thật (đã tách SavedAtUnix khỏi chữ ký so sánh -> giảm 99.8% I/O trên MuMu!)
        task.wait(_G.MultiAccMode and 8.0 or 5.0)
        saveTeleportState()
    end
end)

