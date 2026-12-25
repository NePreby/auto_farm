-- Chạy từ thư mục gốc bằng Lua 5.4: lua tests/christmas_clock.lua
-- Chỉ kiểm tra hiển thị. Không khởi chạy các vòng lặp hoặc kết nối Roblox.
Vector3 = { new = function() return {} end }
RuntimeEnv, EventModule, WorldSea = {}, {}, 3
task = { spawn = function() end }
Player = { FindFirstChildOfClass = function() end }
safeCommF = function() return false end

local startTime = 1798174800 -- 25/12/2026 05:00 UTC
local endTime = startTime + 46 * 3600
local now, localTime = startTime, endTime
workspace = {
    FindFirstChild = function() end,
    GetChildren = function() return {} end,
    GetServerTimeNow = function() return now end,
}
ReplicatedStorage = { FindFirstChild = workspace.FindFirstChild, GetChildren = workspace.GetChildren }
os.time = function() return localTime end
dofile("src/modules/10_events.lua")

local function contains(text, expected)
    assert(text and text:find(expected, 1, true), tostring(text) .. " | expected " .. expected)
end

local function check(at, expected, inSummary)
    now = at
    local line = EventModule.GetChristmasStatus(false):match("^[^\n]+")
    contains(line, expected)
    local scan = EventModule.GetChristmasScanLine()
    if inSummary then
        assert(scan == line, "Hai bảng báo giờ quà khác nhau")
        contains(EventModule.GetSummary(), line)
    else
        assert(scan == nil and not EventModule.GetSummary():find("quà", 1, true))
    end
    return line
end

-- Giả lập đang đợi dữ liệu túi đồ. Bảng vẫn phải chạy và không gửi thêm yêu cầu.
local pending = 0
task.spawn = function() pending = pending + 1 end
check(startTime - 7200, "25/12/2026", false)
check(startTime - 0.1, "00:01", false)
check(startTime, "60:00", true)
contains(EventModule.Scan(false), "60:00")
assert(not EventModule.GetWorldSummary():find("Quà Noel", 1, true))
assert(not EventModule.GetWorldSummary():find("Lượt tiếp theo", 1, true))
check(startTime + 20, "59:40", true)
assert(not EventModule.GetSummary():find("60:00", 1, true), "Đếm ngược bị lưu từ lần quét trước")
contains(check(startTime + 299.9, "55:01", true), "Đến giờ")
assert(not check(startTime + 300, "55:00", true):find("Đến giờ", 1, true))
check(startTime + 3599.9, "00:01", true)
check(startTime + 3600, "60:00", true)
check(startTime + 19 * 3600, "60:00", true) -- qua nửa đêm UTC
check(endTime - 3601, "00:01", true)
check(endTime - 3600, "cuối", true)
assert(not check(endTime - 1, "cuối", true):find("00:01", 1, true))
check(endTime, "đã kết thúc", false)
check(1798891220, "đã kết thúc", false) -- 02/01/2027 12:00:20 UTC
assert(pending == 1)

workspace.GetServerTimeNow = function() error("offline") end
localTime = startTime + 600
check(nil, "50:00", true)
localTime = nil
check(nil, "Chưa xác định", false)

AutoChristmasEvent = true
contains(EventModule.GetChristmasStatus(false), "Đã bật Auto Noel")
AutoFarmCandy = true
contains(EventModule.GetChristmasStatus(false), "Đã bật Auto Noel")
AutoChristmasEvent, AutoFarmCandy = false, false
contains(EventModule.GetChristmasStatus(false), "đang tắt")

-- Đồng hồ chạy mỗi giây, nhưng phần hiển thị chỉ tìm North Pole mỗi 5 giây.
local elapsed, searches = 100000, 0
os.clock = function() return elapsed end
workspace.FindFirstChild = function(_, name)
    if name == "Map" then searches = searches + 1 end
end
for i = 0, 59 do
    elapsed, localTime = 100000 + i, startTime + 600 + i
    contains(EventModule.GetChristmasStatus(false), string.format("%02d:%02d",
        math.floor((3000 - i) / 60), (3000 - i) % 60))
end
assert(searches == 12, "Tần suất đọc bản đồ không đúng")
assert(pending == 1, "Đã tạo thêm yêu cầu khi chưa nhận được dữ liệu túi đồ")
print("Christmas countdown and status OK")
