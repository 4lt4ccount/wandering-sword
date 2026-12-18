local Sequence = require("sequence")
local picture = require("picture")
local root = "ue4ss/Mods/IslandStories/"
local function log(s) print("[IslandStories] " .. tostring(s) .. "\n") end
local function valid(o) return o and o:IsValid() end
local function init()
    local profile = "default"
    local config = io.open(root .. "profile.txt", "r")
    if config then
        profile = config:read("l")
        config:close()
        assert(profile and profile:match("^[%w_-]+$"), "invalid profile name")
    end
    return Sequence.new(Sequence.load(root .. "stories.tsv"),
        root .. "read-" .. profile .. ".tsv", log)
end
local ok, run = pcall(init)
if not ok then log(run); return end

local controller, world, stable, waiting, loadPending
local function cancel()
    run:reset()
    waiting, stable = nil, 0
    pcall(picture.clear)
end
local function loading()
    loadPending = true
    cancel()
end
local function closed(context)
    if not waiting or waiting.closed then return end
    local task = context:get()
    if valid(task) and task:GetFullName() == waiting.name then
        waiting.closed = true
        pcall(picture.clear)
        log("dialogue closed")
    end
end
local function visible(context, status)
    if status:get() == false then closed(context) end
end
for name, handler in pairs({
    ["AsyncTaskOpenDlg:HandleDialogClosed"]=closed,
    ["AsyncTaskOpenDlg:HandleDialogVisibilityChanged"]=visible,
    ["SaveManager:LoadSlot"]=loading,
    ["SaveManager:LoadSaveData"]=loading
}) do
    local installed, err = pcall(RegisterHook, "/Script/JH." .. name, handler)
    if not installed then log("hook unavailable: " .. tostring(err)); return end
end

local function start(pc, play)
    local rows, image = {}, nil
    local pages = play.act.pages
    local index = play.index
    if pages[index].id == 0 then
        image = root .. pages[index].text
        rows[1] = {NPCId=2, Text=FText("　")}
        index = index+1
    else
        while pages[index] and pages[index].id ~= 0 do
            local p = pages[index]
            rows[#rows+1] = {NPCId=p.id, Text=FText(p.text)}
            index = index+1
        end
    end
    local api = StaticFindObject("/Script/JH.Default__AsyncTaskOpenDlg")
    local task = api:OpenDlgNoOptions(pc, play.act.parent or 1, rows)
    if not valid(task) then cancel(); log("dialogue rejected"); return end
    waiting = {name=task:GetFullName(), image=image, next=index, idle=0}
    log("opened " .. (image and "picture" or #rows .. " text pages"))
end

local function check()
    local pc = FindFirstOf("JHPlayerController")
    if not valid(pc) then return end
    local id = pc:GetFullName()
    local gs = StaticFindObject("/Script/Engine.Default__GameplayStatics")
    local level = gs:GetCurrentLevelName(pc, true):ToString()
    if controller ~= id or world ~= level then
        controller, world, stable, waiting = id, level, 0, nil
        pcall(picture.clear)
        if loadPending then run:reset() end
        loadPending = false
        run:map(level)
        log("map=" .. level .. " eligible=" .. tostring(run.pending))
    end
    if waiting then
        -- Some builds call the native close handler directly, bypassing Lua hooks.
        -- Only accept an observed dialogue returning to normal game input.
        local ui = FindFirstOf("JHNeoUISubsystem")
        local ready = valid(ui) and ui:IsInDefaultStatus() and not ui:ShouldDisableInput()
            and pc:GetControllerMode() == 0 and not pc:IsMoveInputIgnored()
        if not ready then
            waiting.idle = 0
            waiting.seen = true
        elseif waiting.seen then
            waiting.idle = waiting.idle + 1
            if waiting.idle >= 2 then waiting.closed = true end
        end
        if waiting.closed then
            pcall(picture.clear)
            local play = run.active
            play.index = waiting.next
            stable, waiting = 0, nil
            if play.index > #play.act.pages then run:finish(play) end
        elseif waiting.image then
            local shown, why = pcall(picture.show, pc, waiting.image)
            if not shown then
                pcall(picture.clear)
                log("picture unavailable: " .. tostring(why))
            else
                log("picture mounted")
            end
            waiting.image = nil
        end
        return
    end
    if not run.pending and not run.active then return end
    local pawn = pc:K2_GetPawn()
    local ui = FindFirstOf("JHNeoUISubsystem")
    local team = FindFirstOf("TeamManager")
    if not valid(pawn) or not pawn:GetFullName():find("BP_SceneHero_C",1,true)
        or pc:GetControllerMode() ~= 0 or pc:IsMoveInputIgnored()
        or not valid(ui) or not ui:IsInDefaultStatus() or ui:ShouldDisableInput()
        or not valid(team) then
        stable = 0
        return
    end
    stable = stable+1
    if stable < (run.active and 2 or 8) then return end
    local play = run.active or run:select(function(n) return team:IsInTeam(n) end)
    if play then start(pc, play) else log("no eligible story") end
end

log("ready, stories=" .. #run.stories)
local pending, failed = false, false
LoopAsync(250, function()
    if failed then return true end
    if pending then return end
    pending = true
    ExecuteInGameThread(function()
        local success, why = pcall(check)
        pending = false
        if not success then
            failed = true
            cancel()
            log("disabled: " .. tostring(why))
        end
    end)
end)
