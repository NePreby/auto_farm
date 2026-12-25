-- Fluent cập nhật Selected trước khi đổi tiêu đề tab. Chỉ hẹn lần đọc tiếp
-- cho tab đang mở. Các tác vụ của trò chơi có lịch chạy riêng.
local function createTabRefresh(window)
    local jobs = {}

    local function visible(tab)
        return RuntimeEnv.HAOTOOL_RUN_TOKEN == CurrentRunToken
            and RuntimeEnv.HAOTOOL_MENU_VISIBLE == true
            and window.Root.Visible and tab.Selected
    end

    local function tick(job)
        job.timer = nil
        if not visible(job.tab) then return end
        job.busy = true
        runFeature("Cập nhật " .. job.tab.Name, job.refresh)
        job.busy = false
        if visible(job.tab) then
            local delay = type(job.interval) == "function" and job.interval() or job.interval
            job.timer = task.delay(delay, tick, job)
        end
    end

    local function sync(job)
        if not visible(job.tab) then
            if job.timer then
                task.cancel(job.timer)
                job.timer = nil
            end
        elseif not job.busy and not job.timer then
            job.timer = task.defer(tick, job)
        end
    end

    local function syncAll()
        for _, job in ipairs(jobs) do sync(job) end
    end
    trackConnection(window.TabDisplay:GetPropertyChangedSignal("Text"):Connect(syncAll))
    trackConnection(window.Root:GetPropertyChangedSignal("Visible"):Connect(syncAll))

    local function onTab(tab, interval, refresh)
        if not tab then return end
        local job = { tab = tab, interval = interval, refresh = refresh }
        table.insert(jobs, job)
        sync(job)
    end

    local function bindStatus(tab, paragraph, interval, read)
        if not paragraph or not paragraph.SetDesc then return end
        local lastText
        onTab(tab, interval, function()
            local text = read()
            -- Một số hàm đọc phải chờ phản hồi. Người dùng có thể đã đổi tab.
            if not visible(tab) or not text or text == "" then return end
            local displayed = paragraph.DescLabel and paragraph.DescLabel.Text or lastText
            if text ~= displayed then
                paragraph:SetDesc(text)
                lastText = text
            end
        end)
    end
    return onTab, bindStatus
end
