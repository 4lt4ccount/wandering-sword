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

local controller, world, stable, waiting, loadPending, hidden
local function reveal()
    local old = hidden
    hidden = nil
    if old and valid(old.root) then old.root:SetRenderOpacity(old.opacity) end
end
local function cancel()
    run:reset()
    waiting, stable = nil, 0
    pcall(reveal)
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

-- Read the scene actor's idle line without modifying UE-owned arrays or FText.
-- Neither a matching speaker alone nor an arbitrary one-page quest qualifies.
local function idleLine(vm, actor)
    if not valid(vm) or vm.CurrentNPCId ~= actor or #vm.Contents ~= 1 or #vm.Options ~= 0 then return end
    local row = vm.Contents[1]
    local text = row.Text:ToString()
    if text == "" then return end
    for _, npc in ipairs(FindAllOf("BP_SceneNPC_C") or {}) do
        if valid(npc) and npc.NPCId == actor and not npc.bHidden and valid(npc.NPCComponent) then
            local groups = npc.NPCComponent.DefaultTalkText
            for i=1,#groups do
                local rows = groups[i].Dlgs
                if #rows == 1 and row.NPCId == rows[1].NPCId and text == rows[1].Text:ToString() then
                    return text
                end
            end
        end
    end
end

local function onText(context)
    if not run.pending or run.active or hidden or world ~= "LV_WuMinDao_P" then return end
    local label = context:get()
    if not valid(label) or not label:GetFullName():match("BPMV_DialogModuleView.*%.TXT_Cont$") then return end
    local pc = FindFirstOf("JHPlayerController")
    if not valid(pc) or pc:GetFullName() ~= controller then return end
    local h = pc:K2_GetPawn()
    if not valid(h) or not h:IsA("/Script/JH.SceneHero") or not h:HasInteractedNPC() then return end
    local actor = h:GetInteractedNPCId()
    local vm = FindFirstOf("DialogModuleVM")
    local text = idleLine(vm, actor)
    if not text then return end
    local team = FindFirstOf("TeamManager")
    local view = FindFirstOf("BPMV_DialogModuleView_C")
    if not valid(team) or not valid(view) then return end
    local panel = view.WidgetTree.RootWidget
    if not valid(panel) then return end
    local opacity = panel.RenderOpacity
    if type(opacity) ~= "number" then return end
    local play = run:select(actor, function(n) return team:IsInTeam(n) end)
    if not play then return end
    hidden = {root=panel, opacity=opacity, actor=actor, text=text, ticks=0}
    panel:SetRenderOpacity(0)
    log("selected " .. actor .. " / " .. play.act.name)
end

for _,kind in ipairs({"TextBlock", "RichTextBlock"}) do
    RegisterHook("/Script/UMG." .. kind .. ":SetText", function(context)
        local success, why = pcall(onText, context)
        if not success then cancel(); log("conversation ignored: " .. tostring(why)) end
    end)
end

local function dismissIdle()
    local view = FindFirstOf("BPMV_DialogModuleView_C")
    local vm = FindFirstOf("DialogModuleVM")
    local item = hidden
    item.ticks = item.ticks + 1
    if item.ticks > 10 or not valid(view) or not valid(vm) then
        cancel()
        log("idle replacement timed out")
    elseif not view:IsVisible() then
        reveal()
        stable = 0
    elseif vm.CurrentNPCId ~= item.actor or #vm.Contents ~= 1 or #vm.Options ~= 0
        or vm.Contents[1].Text:ToString() ~= item.text then
        cancel()
    elseif not item.sent then
        item.sent = true
        vm:NotifyGotoNextDialog()
    end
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
    local ui = FindFirstOf("JHNeoUISubsystem")
    local seen = valid(ui) and (not ui:IsInDefaultStatus() or ui:ShouldDisableInput()
        or pc:GetControllerMode() ~= 0 or pc:IsMoveInputIgnored())
    waiting = {name=task:GetFullName(), image=image, next=index, idle=0, seen=seen}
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
        pcall(reveal)
        pcall(picture.clear)
        if loadPending then run:reset() end
        loadPending = false
        run:map(level)
        log("map=" .. level .. " eligible=" .. tostring(run.pending))
    end
    if hidden then return dismissIdle() end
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
    if not run.active then return end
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
    if stable < 2 then return end
    stable = 0
    start(pc, run.active)
end

log("ready, stories=" .. #run.stories)
local pending, failed = false, false
LoopAsync(100, function()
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
