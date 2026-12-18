-- Run from the repository root after building the bundled stories into build/.
local Sequence = dofile("IslandStories/Scripts/sequence.lua")
local index = "build/IslandStories/stories.tsv"
local path = os.tmpname()
local function restart()
    return Sequence.new(Sequence.load(index), path, print)
end
local function yes() return true end
local function arrive(run)
    run:map("LV_World_2")
    run:map("LV_WuMinDao_P")
end
local run = restart()
run:map("LV_WuMinDao_P")
assert(not run:select(20023, yes)) -- first act requires Yan
assert(not run:select(20015, function(id) return id ~= 19706 end))
local first = assert(run:select(20015, yes))
assert(first.act.name == "烤鱼")
assert(run:finish(first))
assert(not run:finish(first))
assert(not run:select(20024, yes))
run = restart()
run:map("LV_WuMinDao_P")
assert(not run:select(20024, yes)) -- reload isn't a new trip
arrive(run)
local second = assert(run:select(20024, yes))
run:reset()
assert(not run:finish(second)) -- late notification after loading
for _, entry in ipairs({
    {20023,"拾花"}, {20024,"甜汤"},
    {20006,"胭脂"}, {20006,"过山"}, {20006,"问路"},
    {20011,"拜师"}, {20011,"拳意"}, {20011,"家书"}, {20011,"太祖长拳"}
}) do
    arrive(run)
    local play = assert(run:select(entry[1], yes))
    assert(play.act.name == entry[2])
    assert(run:finish(play))
end
run = restart()
arrive(run)
for _, actor in ipairs({20023,20024,20015,20006,20011}) do
    assert(not run:select(actor, yes))
end
os.remove(path)
