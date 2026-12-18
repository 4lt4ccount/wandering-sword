-- Pure Lua. Authored content never goes through load() or require().
local sequence = {}

function sequence.load(path)
    local stories, seen, story, act = {}, {}
    local first = true
    for line in io.lines(path) do
        if first then
            assert(line == "island-v2", "rebuild stories with the conversation trigger tool")
            first = false
        else
            local tag, value = line:match("^([^\t]+)\t(.+)$")
            assert(value, "bad record")
            if tag == "story" then
                assert(not seen[value], "duplicate story")
                seen[value] = true
                story = {key=value, acts={}, names={}}
                stories[#stories+1], act = story, nil
            elseif tag == "act" then
                local name, ids, actors = value:match("^([^\t]+)\t([%d,]*)\t([%d,]+)$")
                assert(name and not story.names[name], "invalid act")
                story.names[name] = true
                act = {name=name, team={}, speakers={}, pages={}}
                for id in ids:gmatch("%d+") do act.team[#act.team+1] = tonumber(id) end
                for id in actors:gmatch("%d+") do act.speakers[tonumber(id)] = true end
                assert(next(act.speakers), "missing conversation target")
                story.acts[#story.acts+1] = act
            else
                assert(tag and tag:match("^%d+$") and act, "invalid page")
                local npc = tonumber(tag)
                if npc == 0 then
                    assert(value:match("^%x+%.%a+$"), "invalid picture filename")
                elseif not act.parent and npc ~= 2 then
                    act.parent = npc
                end
                act.pages[#act.pages+1] = {id=npc, text=value}
            end
        end
    end
    assert(#stories > 0, "empty index")
    for _, s in ipairs(stories) do
        assert(#s.acts > 0, "missing acts")
        for _, a in ipairs(s.acts) do assert(#a.pages > 0, "empty act") end
    end
    return stories
end

-- Append-only log. Never truncate existing progress or follow a changed prefix.
function sequence.new(stories, path, log)
    local self = {stories=stories, path=path, log=log, read={}, blocked={}}
    local file, message, errno = io.open(path, "r")
    if file then
        for line in file:lines() do
            local key, name = line:match("^([^\t]+)\t([^\t]+)$")
            assert(key, "invalid progress record")
            local list = self.read[key] or {}
            list[#list+1] = name
            self.read[key] = list
        end
        file:close()
    elseif errno ~= 2 then
        error(message)
    end
    self.fresh = not next(self.read)
    for _, story in ipairs(stories) do
        local key = story.key
        self.read[key] = self.read[key] or {}
        for i, name in ipairs(self.read[key]) do
            if not story.acts[i] or name ~= story.acts[i].name then
                self.blocked[key] = true
                log("changed act order, paused: " .. key)
                break
            end
        end
    end
    return setmetatable(self, {__index=sequence})
end

function sequence:reset()
    self.atSea, self.pending, self.active = false, false, nil
end

function sequence:map(name)
    local arrived = (self.atSea or self.fresh) and name == "LV_WuMinDao_P"
    self:reset()
    self.pending = arrived
    self.atSea = name == "LV_World_2"
end

function sequence:select(actor, member)
    if not self.pending then return end
    local best
    for _, story in ipairs(self.stories) do
        local key = story.key
        local n = #self.read[key]
        local act = story.acts[n+1]
        if act and act.speakers[actor] and not self.blocked[key] then
            local ok = true
            for _, id in ipairs(act.team) do
                if not member(id) then ok = false; break end
            end
            if ok and (not best or (n > 0 and not best.started)) then
                best = {key=key, act=act, started=n>0, index=1}
            end
        end
    end
    if best then
        self.pending, self.fresh = false, false
        self.active = best
    end
    return best
end

function sequence:finish(play)
    if not play or self.active ~= play then return false end
    self.active = nil
    local file, err = io.open(self.path, "a")
    if file then
        local ok, why = file:write(play.key, "\t", play.act.name, "\n")
        local closed, msg = file:close()
        if ok and closed then
            table.insert(self.read[play.key], play.act.name)
            self.log("completed: " .. play.key .. " / " .. play.act.name)
            return true
        end
        err = why or msg
    end
    self.blocked[play.key] = true
    self.log("progress write failed: " .. tostring(err))
    return false
end

return sequence
