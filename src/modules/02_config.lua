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
setDefault("EventNotifier", true)
setDefault("AutoFarmObs", false)
setDefault("AutoFarmBone", false)
setDefault("AutoRandomBone", false)
setDefault("AutoSummonBossItems", false)
setDefault("AutoUnlockMeleeItems", false)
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
setDefault("FruitESP", false)
setDefault("AutoGachaFruit", false)

-- ESP
setDefault("ESPPlayer", false)
setDefault("ESPMob", false)
setDefault("ESPBoss", false)
setDefault("ESPChest", false)
setDefault("ESPFlower", false)
setDefault("ESPIsland", false)
setDefault("ESPDistance", 2000)
setDefault("ESPPlayerColor", Color3.fromRGB(0, 170, 255))
setDefault("ESPMobColor", Color3.fromRGB(255, 85, 85))
setDefault("ESPBossColor", Color3.fromRGB(255, 170, 0))
setDefault("ESPFruitColor", Color3.fromRGB(170, 0, 255))
setDefault("ESPChestColor", Color3.fromRGB(255, 255, 0))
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
setDefault("AutoCyborgRace", false)
setDefault("CyborgFistInserted", false)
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
setDefault("LowServerMaxPlayers", 5)
setDefault("AutoRedeemExpCodes", false)
setDefault("AutoRedeemResetCodes", false)
setDefault("AutoChooseTeam", false)
setDefault("PreferredTeam", "Pirates")
setDefault("AutoHopAdmin", true)
setDefault("AutoAntiCrash", true)
setDefault("AutoReconnect", true)
setDefault("AutoFPSBoost", false)
setDefault("AutoClearVFX", true)
setDefault("HideDamageCounter", false)
setDefault("Disable3DRender", false)
setDefault("TargetFPSCap", 60)
setDefault("AutoUpdateFromGit", false)
setDefault("HAOTOOL_GIT_URL", "https://raw.githubusercontent.com/NePreby/auto_farm/main/main.lua")

-- Teleport
setDefault("SelectedIsland", "")
setDefault("SelectedNPC", "")
setDefault("SelectedBossTP", "")
end)()
-- ====== GIỮ TRẠNG THÁI KHI CHUYỂN SERVER ======
local teleportState = RuntimeEnv.HAOTOOL_TELEPORT_STATE
RuntimeEnv.HAOTOOL_TELEPORT_STATE = nil

if type(teleportState) == "table" then
    local hadMigrated = teleportState.TeamDefaultMigrated == true
    for key, value in pairs(teleportState) do
        _G[key] = value
    end
    if not hadMigrated then
        _G.AutoChooseTeam = false
    end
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
    "AutoMirageIsland", "AutoMirageChest", "AutoKitsuneIsland", "AutoPrehistoricIsland", "AutoFrozenDimension", "AutoFactory",
    "AutoPirateRaid", "AutoCakePrince", "AutoEliteHunter", "AutoEventBoss", "AutoDarkbeard", "AutoFistOfDarkness", "FistHuntMethod", "AutoSummonDarkbeardWithFist", "AutoCursedCaptain", "AutoMagnetEvent", "AutoAwakenedBoss", "AutoHolidayEvent", "EventNotifier",
    "AutoFarmObs", "AutoFarmBone", "AutoRandomBone", "AutoSummonBossItems", "AutoUnlockMeleeItems", "AutoFarmFragment", "AutoFarmChest",
    "SelectWeapon", "FarmMethod", "SelectedMob",
    "BringMob", "BringRadius", "FarmHeight", "FarmDistance",
    "HoldFarmPosition", "FreezeTarget", "AttackDelay", "BackgroundAttack", "NoAttackAnimation", "HitboxSize",
    "SafetyMode", "AutoSkill", "SkillCooldown",
    "AutoRaid", "AutoRaidFarm", "AutoAwakening", "AutoLawRaid", "RaidChip", "UseCheapFruitForRaid", "RaidMaxFruitPrice",
    "AutoHaki", "AutoKen", "AutoObsV2", "AutoDodgeBoss", "AutoDodge", "AutoSaberQuest", "AutoElectricV1Quest", "AutoFightingStyleQuest", "SelectedFightingStyleAuto", "AutoFSHopBoss", "AutoSwordQuest", "SelectedSwordAuto", "AutoSwordHopBoss", "AutoSecret3000", "AutoSecret3000DoNow", "AutoSecret3000ByMap", "AutoSecret3000Patrol", "AutoSecret3000Hop", "Secret3000Strategy", "SelectedSecretIsland", "Secret3000ESP", "AutoSea2Quest", "AutoSea3Quest", "SelectedFightingStyleShop",
    "AutoRaceV2", "AutoRaceV3", "AutoCyborgRace", "CyborgFistInserted", "AutoMirageGear", "AutoRaceTrial", "AutoRaceV3Skill",
    "AutoFruitFinder", "AutoCollectFruit", "AutoStoreFruit", "FruitESP", "AutoGachaFruit",
    "ESPPlayer", "ESPMob", "ESPBoss", "ESPChest", "ESPFlower",
    "ESPIsland", "ESPDistance", "ESPTeamCheck",
    "WalkSpeedHack", "WalkSpeedVal", "JumpPowerHack", "JumpPowerVal",
    "InfiniteJump", "InfiniteEnergy", "AntiAFK",
    "AutoStats", "StatToUpgrade", "ServerHopNoFruit", "LowServerMaxPlayers",
    "AutoRedeemExpCodes", "AutoRedeemResetCodes",
    "AutoChooseTeam", "PreferredTeam",
    "AutoHopAdmin", "AutoAntiCrash", "AutoReconnect", "AutoFPSBoost", "AutoClearVFX", "HideDamageCounter", "Disable3DRender", "TargetFPSCap", "AutoUpdateFromGit", "HAOTOOL_GIT_URL",
    "SelectedIsland", "SelectedNPC", "SelectedBossTP",
}

local TELEPORT_FOLDER = "HaoToolHub"
local lastTeleportStateJson = ""

local function collectTeleportState()
    local state = {}
    for _, key in ipairs(TELEPORT_STATE_KEYS) do
        local value = _G[key]
        local valueType = type(value)
        if valueType == "boolean" or valueType == "number" or valueType == "string" then
            state[key] = value
        end
    end
    state.TeamDefaultMigrated = true
    return state
end

local function ensureTeleportFolder()
    pcall(function()
        if makefolder and (not isfolder or not isfolder(TELEPORT_FOLDER)) then
            makefolder(TELEPORT_FOLDER)
        end
    end)
end

function saveTeleportState()
    if type(writefile) ~= "function" then return false end
    ensureTeleportFolder()

    local ok, encoded = pcall(function()
        return game:GetService("HttpService"):JSONEncode(collectTeleportState())
    end)
    if not ok or encoded == lastTeleportStateJson then return ok end

    local saved = pcall(function()
        writefile(TELEPORT_STATE_FILE, encoded)
    end)
    if saved then lastTeleportStateJson = encoded end
    return saved
end

local function setupTeleportReload()
    local queueTeleport = queue_on_teleport or queueonteleport
        or (syn and syn.queue_on_teleport)
    if type(queueTeleport) ~= "function" or type(readfile) ~= "function"
        or RuntimeEnv.HAOTOOL_SOURCE_SAVED ~= true then
        return false
    end
    if RuntimeEnv.HAOTOOL_TELEPORT_QUEUED then return true end

    local queuedLoader = [==[
local env = getgenv and getgenv() or _G
env.HAOTOOL_RUNNING = nil
env.HAOTOOL_TOGGLE_MENU = nil
env.HAOTOOL_TELEPORT_QUEUED = nil
env.HAOTOOL_SOURCE_SAVED = true
pcall(function()
    env.HAOTOOL_TELEPORT_STATE = game:GetService("HttpService"):JSONDecode(
        readfile("HaoToolHub/session.json")
    )
end)
local source = readfile("HaoToolHub/autoload.lua")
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
    ]==]

    local queued = pcall(queueTeleport, queuedLoader)
    RuntimeEnv.HAOTOOL_TELEPORT_QUEUED = queued
    return queued
end

teleportReloadReady = setupTeleportReload()
saveTeleportState()
pcall(function()
    trackConnection(Player.OnTeleport:Connect(function()
        if RuntimeEnv.HAOTOOL_RUN_TOKEN ~= CurrentRunToken then return end
        saveTeleportState()
    end))
end)
end)()

task.spawn(function()
    while RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken do
        -- Lưu định kỳ mỗi 2.0s thay vì 0.25s để giảm 8 lần tải JSONEncode & rác RAM GC (Player.OnTeleport vẫn lưu tức thì)
        task.wait(2.0)
        saveTeleportState()
    end
end)

