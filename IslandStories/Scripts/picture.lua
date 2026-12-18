-- Use the native narration page for input. The image must not consume clicks.
local widget
local function valid(o) return o and o:IsValid() end
local function clear()
    if valid(widget) then widget:RemoveFromParent() end
    widget = nil
end

local function show(pc, path)
    local view = FindFirstOf("BPMV_DialogModuleView_C")
    if not valid(view) then view = FindFirstOf("DialogModuleView") end
    assert(valid(view), "dialogue view not ready")
    local canvas = view.WidgetTree.RootWidget
    if not canvas:IsA("/Script/UMG.CanvasPanel") then
        canvas = view.VE_Narration:GetParent()
        while valid(canvas) and not canvas:IsA("/Script/UMG.CanvasPanel") do
            canvas = canvas:GetParent()
        end
    end
    assert(valid(canvas), "no dialogue canvas")
    local render = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
    local tex = render:ImportFileAsTexture2D(pc, path)
    assert(valid(tex), "image import failed")
    local layout = StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    local size = layout:GetViewportSize(pc)
    local scale = layout:GetViewportScale(pc)
    local w, h = tex:Blueprint_GetSizeX(), tex:Blueprint_GetSizeY()
    local f = math.min(size.X / w, size.Y / h) / scale
    widget = StaticConstructObject(StaticFindObject("/Script/UMG.Image"), view.WidgetTree)
    assert(valid(widget), "could not construct image")
    widget:SetBrushFromTexture(tex, false)
    widget:SetVisibility(3) -- HitTestInvisible
    local slot = canvas:AddChildToCanvas(widget)
    slot:SetAlignment({X=0.5,Y=0.5})
    slot:SetPosition({X=size.X/scale/2,Y=size.Y/scale/2})
    slot:SetSize({X=w*f,Y=h*f})
    slot:SetZOrder(500)
end

return {show=show, clear=clear}
