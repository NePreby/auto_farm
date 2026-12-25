-- lua tests/noel_tab.lua — chạy phần tạo tab và giao diện Noel với Fluent giả lập.
local function read(path)
    local f = assert(io.open(path, "r"))
    local text = f:read("*a"):gsub("\r", "")
    f:close()
    return text
end

local function section(source, first, after)
    local start = assert(source:find(first, 1, true), first)
    return source:sub(start, assert(source:find(after, start, true), after) - 1)
end

local function signal()
    local listeners = {}
    return {
        Connect = function(_, fn) table.insert(listeners, fn) end,
        fire = function() for _, fn in ipairs(listeners) do fn() end end,
    }
end

local changed, visibility = signal(), signal()
local tabs, controls, buttons, queue = {}, {}, {}, {}
local now, reads, writes = 0, 0, 0
local function schedule(delay, fn, arg)
    local timer = { at = now + delay, fn = fn, arg = arg }
    queue[timer] = true
    return timer
end
local function advance(seconds)
    local deadline = now + seconds
    while true do
        local nextTimer
        for timer in pairs(queue) do
            if timer.at <= deadline and (not nextTimer or timer.at < nextTimer.at) then
                nextTimer = timer
            end
        end
        if not nextTimer then break end
        queue[nextTimer] = nil
        now = nextTimer.at
        nextTimer.fn(nextTimer.arg)
    end
    now = deadline
end
task = {
    defer = function(fn, arg) return schedule(0, fn, arg) end,
    delay = schedule,
    cancel = function(timer) assert(queue[timer]) queue[timer] = nil end,
}
CurrentRunToken = {}
RuntimeEnv = { HAOTOOL_RUN_TOKEN = CurrentRunToken, HAOTOOL_MENU_VISIBLE = true }
trackConnection = function() end
runFeature = function(_, fn) fn() end
Window = {
    Root = { Visible = true, GetPropertyChangedSignal = function() return visibility end },
    TabDisplay = { GetPropertyChangedSignal = function() return changed end },
}
function Window:AddTab(config)
    local tab = { Name = config.Title, Selected = false }
    table.insert(tabs, tab)
    function tab:AddSection()
        return {
            AddParagraph = function()
                return {SetDesc = function() writes = writes + 1 end}
            end,
            AddToggle = function(_, id, props)
                assert(not controls[id])
                controls[id] = props
            end,
            AddButton = function(_, props) table.insert(buttons, props.Title) end,
        }
    end
    return tab
end
local function selectTab(index)
    for i, tab in ipairs(tabs) do tab.Selected = i == index end
    changed.fire()
end

EventModule = {
    GetChristmasStatus = function()
        reads = reads + 1
        return "Nội dung không đổi"
    end,
}
AutoFarmCandy, ChristmasAutoGacha = true, true
local ui = read("src/modules/12_ui.lua")
local init = section(ui, "local expectedTabCount =", "local currentBossNames =")
local noel = section(ui, 'runFeature("Giao diện Sự kiện Noel"', "RunService.Heartbeat:Wait()")
local source = read("src/modules/11b_ui_status.lua") .. "\n" .. init .. noel
local bind = assert(load(source .. "\nreturn bindStatus"))()
assert(#tabs == 15 and RuntimeEnv.HAOTOOL_TAB_COUNT == #tabs)
assert(tabs[5].Name == "Boss & Sự kiện" and tabs[6].Name == "Sự kiện Noel")
assert(controls.AutoFarmCandyToggle.Default and controls.ChristmasAutoGachaToggle.Default)
assert(#buttons == 2)
local count = 0
for id in pairs(controls) do
    count = count + 1
    local key = id:gsub("Toggle$", "")
    assert(ui:find(id .. ' = "' .. key .. '"', 1, true), "Thiếu cấu hình " .. id)
    local _, occurrences = ui:gsub('AddToggle%("' .. id .. '"', "")
    assert(occurrences == 1)
end
assert(count == 8)
local _, spinButtons = ui:gsub("EventModule%.RollWinterGachaNow%(%)", "")
assert(spinButtons == 1)

selectTab(5)
advance(60)
assert(reads == 0)
selectTab(6)
advance(59.9)
assert(reads == 60 and writes == 1)
selectTab(5)
advance(60)
assert(reads == 60 and not next(queue))
for _ = 1, 20 do selectTab(6) selectTab(5) end
selectTab(6)
advance(0)
assert(reads == 61)
Window.Root.Visible = false
visibility.fire()
advance(60)
assert(reads == 61 and not next(queue))
Window.Root.Visible = true
visibility.fire()
advance(0)
assert(reads == 62)

-- Nếu người dùng đổi tab giữa lúc chờ dữ liệu, kết quả cũ không được ghi ra.
bind(tabs[6], {SetDesc = function() error("Ghi vào tab đã ẩn") end}, 1, function()
    selectTab(5)
    return "Dữ liệu cũ"
end)
advance(0)
assert(not next(queue))
selectTab(6)
RuntimeEnv.HAOTOOL_RUN_TOKEN = {}
advance(10)
assert(reads == 62 and not next(queue))
print("15 tabs, 8 Noel toggles, 2 buttons. Noel reads/min: active 60, hidden 0. Visibility and cleanup OK")
