-- lua tests/festive_only.lua — giao dịch giả lập, không kết nối Roblox.
RuntimeEnv, FruitStorage, EventModule, WorldSea = {}, {}, {}, 1
Vector3 = {new = function() return {} end}
workspace = {FindFirstChild = function() end}
Player = {FindFirstChildOfClass = function() end}
task = {spawn = function() end, wait = function() end}
getPlayerData = function() return nil end
stopFarmMovement = function() end
notify = function() end

-- Chỉ nạp phần định nghĩa Gacha, giữ nguyên kiểm tra chế độ và khóa giao dịch.
local file = assert(io.open("src/modules/07_systems.lua", "r"))
local block = file:read("*a"):match("(;%(function%(%)%s+local GACHA_COOLDOWN_SECONDS.-\nend%)%(%))")
file:close()
assert(load(assert(block)))()
FruitStorage.GetZiolesFallbackCFrame = nil
FruitStorage.FindZiolesCFrame = function() return {} end
dofile("src/modules/10_events.lua")

AutoGachaFruit, ChristmasAutoGacha = true, true
assert(FruitStorage.RollGacha(false) == false)
assert(FruitStorage.RollGacha(true) == false)
assert(not pcall(FruitStorage.WithGachaLock, function() error("failed") end))
assert(FruitStorage.WithGachaLock(function() return true end))

local count, calls, item, clicked, opened, after
safeCommF = function(name)
    assert(name == "getInventory")
    if count == nil then return false end
    return true, {{Name = item, Count = count}}
end
FruitStorage.RollFestiveWinterGacha = function()
    calls = calls + 1
    assert(EventModule.RollWinterGachaIfReady() == false, "Không cho quay chồng")
    count = after
    return clicked, "Trái mới từ nguồn khác", opened
end
local function check(balance, remaining, expected, attempts, name, didClick, sawWheel)
    count, after, calls, item = balance, remaining, 0, name or "Candy"
    clicked, opened = didClick ~= false, sawWheel ~= false
    EventModule.ResetWinterGachaTimer()
    assert(EventModule.RollWinterGachaIfReady() == expected)
    assert(calls == attempts)
    assert(FruitStorage.GetNextGachaWait() == 0, "Lượt Festive không khởi động đồng hồ 2 giờ")
    assert(not EventModule.GetChristmasStatus(false):find("Random 2h", 1, true))
end
check(500, 500, false, 1) -- Nhận trái nhưng không mất Kẹo
check(500, 499, false, 1)
check(500, 0, false, 1)
check(500, nil, false, 1)
check(500, 250, false, 1, "Candy", false, true)
check(500, 250, false, 1, "Candy", true, false)
check(500, 250, true, 1)
check(250, 0, true, 1, "Christmas Candy")
check(nil, nil, false, 0)
check(249, 0, false, 0)
check(999, 749, false, 0, "Candy Cane")
check(250, 0, false, 0, "CandyPrice")
ChristmasAutoGacha = false
check(500, 250, false, 0)
print("Festive-only mode and candy accounting OK")
