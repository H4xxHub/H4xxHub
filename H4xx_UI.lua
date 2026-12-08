--[[
    H4xx UI  |  Clean · Dark · Minimal
]]

local Players     = game:GetService("Players")
local UIS         = game:GetService("UserInputService")
local TS          = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

if getgenv and getgenv().H4XX_UI then pcall(function() getgenv().H4XX_UI:Unload() end) end

local Library = {
    Flags = {}, Setters = {}, Pinnable = {}, Pins = {},
    ShowShortcuts = true, Listening = false,
    _conns = {}, _themed = {}, _updaters = {}, _keybinds = {},
}

local T = {
    Bg      = Color3.fromRGB(10, 10, 14),
    Panel   = Color3.fromRGB(16, 16, 22),
    Element = Color3.fromRGB(22, 22, 30),
    Stroke  = Color3.fromRGB(38, 38, 54),
    Accent  = Color3.fromRGB(80, 220, 180),
    Text    = Color3.fromRGB(230, 230, 240),
    Sub     = Color3.fromRGB(100, 100, 130),
}
Library.DefaultTheme = {}
Library.Theme = {}
for k, v in pairs(T) do Library.DefaultTheme[k] = v; Library.Theme[k] = v end

local MONO = Enum.Font.Code
local BOLD = Enum.Font.GothamBold
local Y, XY = Enum.AutomaticSize.Y, Enum.AutomaticSize.XY
local WHITE = Color3.new(1,1,1)

local function new(cls, props)
    local o = Instance.new(cls)
    local p
    for k, v in pairs(props or {}) do
        if k == "Parent" then p = v else o[k] = v end
    end
    o.Parent = p
    return o
end

local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(Library._conns, c)
    return c
end

local function safe(f, ...)
    if not f then return end
    task.spawn(function(...) pcall(f, ...) end, ...)
end

local function th(obj, prop, key)
    obj[prop] = Library.Theme[key]
    table.insert(Library._themed, {obj, prop, key})
    return obj
end

local function addUpdater(f) table.insert(Library._updaters, f) end

function Library:SetTheme(key, color)
    self.Theme[key] = color
    for i = #self._themed, 1, -1 do
        local t = self._themed[i]
        if not t[1]:IsDescendantOf(game) then table.remove(self._themed, i)
        elseif t[3] == key then t[1][t[2]] = color end
    end
    for _, f in ipairs(self._updaters) do pcall(f) end
end

local function corner(p, r)
    return new("UICorner", {CornerRadius = UDim.new(0, r or 6), Parent = p})
end

local function stroke(p, col, th2)
    local s = new("UIStroke", {Thickness = th2 or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = p})
    if type(col) == "string" then th(s, "Color", col)
    else s.Color = col end
    return s
end

local function label(parent, props)
    local key = props.ColorKey or "Text"
    props.ColorKey = nil
    props.BackgroundTransparency = 1
    props.Font = props.Font or MONO
    props.TextSize = props.TextSize or 13
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    props.Parent = parent
    local l = new("TextLabel", props)
    th(l, "TextColor3", key)
    return l
end

local function isPress(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
    return i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch
end

local function draggable(handle, target)
    local drag, start, origin
    connect(handle.InputBegan, function(i)
        if isPress(i) then drag = true; start = i.Position; origin = target.Position end
    end)
    connect(UIS.InputChanged, function(i)
        if drag and isMove(i) then
            local d = i.Position - start
            target.Position = UDim2.new(
                origin.X.Scale, origin.X.Offset + d.X,
                origin.Y.Scale, origin.Y.Offset + d.Y
            )
        end
    end)
    connect(UIS.InputEnded, function(i) if isPress(i) then drag = false end end)
end

local function getParent()
    local ok, h = pcall(function() return gethui and gethui() end)
    if ok and h then return h end
    ok, h = pcall(function() return game:GetService("CoreGui") end)
    if ok and h then return h end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function makeRow(parent, h, name)
    local r = new("TextButton", {
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, h), Parent = parent
    })
    th(r, "BackgroundColor3", "Element"); corner(r, 6); stroke(r, "Stroke", 1)
    r.MouseEnter:Connect(function()
        TS:Create(r, TweenInfo.new(.1), {BackgroundColor3 = Library.Theme.Element:Lerp(Library.Theme.Stroke, .5)}):Play()
    end)
    r.MouseLeave:Connect(function()
        TS:Create(r, TweenInfo.new(.1), {BackgroundColor3 = Library.Theme.Element}):Play()
    end)
    if name then
        label(r, {Text = name, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.6, 0, 1, 0), TextSize = 13})
    end
    return r
end

local function nextOrder(sec) sec._n = (sec._n or 0) + 1; return sec._n end

local function pinnable(id, row, data)
    Library.Pinnable[id] = data
    row.MouseButton2Click:Connect(function() Library:TogglePin(id) end)
end

------------------------------------------------------------------ notify
function Library:Notify(msg, dur)
    if not self.NotifyHolder then return end
    local w = new("Frame", {BackgroundTransparency = 1, ClipsDescendants = true,
        Size = UDim2.new(1, 0, 0, 36), Parent = self.NotifyHolder})
    local n = new("Frame", {Size = UDim2.new(1, -4, 1, -4), Position = UDim2.new(1, 16, 0, 2), Parent = w})
    th(n, "BackgroundColor3", "Panel"); corner(n, 6); stroke(n, "Accent", 1)
    label(n, {Text = tostring(msg), Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -20, 1, 0), TextSize = 12, ColorKey = "Text"})
    TS:Create(n, TweenInfo.new(.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {Position = UDim2.new(0, 2, 0, 2)}):Play()
    task.delay(dur or 2.5, function()
        if not n.Parent then return end
        local t = TS:Create(n, TweenInfo.new(.2), {Position = UDim2.new(1, 16, 0, 2)})
        t.Completed:Connect(function() w:Destroy() end)
        t:Play()
    end)
end

------------------------------------------------------------------ pins
function Library:RefreshPins()
    local p = self.PinPanel; if not p then return end
    for _, c in ipairs(p:GetChildren()) do if c:GetAttribute("pin") then c:Destroy() end end
    for i = #self.Pins, 1, -1 do
        if not self.Pinnable[self.Pins[i]] then table.remove(self.Pins, i) end
    end
    for i, id in ipairs(self.Pins) do
        local it = self.Pinnable[id]
        local on = it.Type == "toggle" and it.Get()
        local b = new("TextButton", {Text = it.Name, Size = UDim2.new(1, 0, 0, 28),
            Font = MONO, TextSize = 12, AutoButtonColor = false, LayoutOrder = i + 1, Parent = p})
        b:SetAttribute("pin", true); corner(b, 6)
        b.BackgroundColor3 = on and self.Theme.Accent or self.Theme.Element
        b.TextColor3 = on and Color3.new(0,0,0) or self.Theme.Text
        b.MouseButton1Click:Connect(function() it.Fire() end)
        b.MouseButton2Click:Connect(function() Library:Unpin(id) end)
    end
    p.Visible = (#self.Pins > 0) and self.ShowShortcuts
end

function Library:Pin(id)
    if self.Pinnable[id] and not table.find(self.Pins, id) then
        table.insert(self.Pins, id); self:RefreshPins()
        self:Notify("pinned: " .. self.Pinnable[id].Name)
    end
end
function Library:Unpin(id)
    local i = table.find(self.Pins, id)
    if i then table.remove(self.Pins, i); self:RefreshPins() end
end
function Library:TogglePin(id)
    if table.find(self.Pins, id) then self:Unpin(id) else self:Pin(id) end
end

------------------------------------------------------------------ unload
function Library:Unload()
    for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
    if self.Gui then self.Gui:Destroy() end
    if self.KeyGui then self.KeyGui:Destroy() end
    if self._keyResult then self._keyResult(false) end
    if getgenv then getgenv().H4XX_UI = nil end
end

------------------------------------------------------------------ config
local function fsOK()
    return typeof(writefile)=="function" and typeof(readfile)=="function"
        and typeof(isfolder)=="function" and typeof(makefolder)=="function"
        and typeof(listfiles)=="function" and typeof(isfile)=="function"
end
local function ser(v)
    if typeof(v)=="Color3" then
        return {__color={math.floor(v.R*255+.5),math.floor(v.G*255+.5),math.floor(v.B*255+.5)}}
    end
    return v
end
local function deser(v)
    if type(v)=="table" and v.__color then return Color3.fromRGB(table.unpack(v.__color)) end
    return v
end

function Library:_dir()
    local f = self.Window.Folder
    if not isfolder(f) then makefolder(f) end
    if not isfolder(f.."/configs") then makefolder(f.."/configs") end
    return f.."/configs"
end
function Library:ListConfigs()
    if not fsOK() then return {} end
    local out={}
    for _, p in ipairs(listfiles(self:_dir())) do
        local n=p:match("([^/\\]+)%.json$"); if n then table.insert(out,n) end
    end
    return out
end
function Library:SaveConfig(name)
    if not fsOK() then return false,"no fs" end
    name=tostring(name or ""):gsub("[^%w_%- ]","")
    if name=="" then return false,"empty name" end
    local data={flags={},pins=self.Pins}
    for k,v in pairs(self.Flags) do data.flags[k]=ser(v) end
    writefile(self:_dir().."/"..name..".json", HttpService:JSONEncode(data))
    return true,name
end
function Library:LoadConfig(name)
    if not fsOK() then return false,"no fs" end
    local path=self:_dir().."/"..tostring(name)..".json"
    if not isfile(path) then return false,"not found" end
    local ok,data=pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if not ok then return false,"corrupted" end
    for k,v in pairs(data.flags or {}) do
        local set=self.Setters[k]; if set then pcall(set,deser(v)) end
    end
    self.Pins={}
    for _,id in ipairs(data.pins or {}) do table.insert(self.Pins,id) end
    self:RefreshPins()
    return true,name
end
function Library:DeleteConfig(name)
    if fsOK() and typeof(delfile)=="function" then
        local path=self:_dir().."/"..tostring(name)..".json"
        if isfile(path) then delfile(path); return true end
    end
    return false
end
function Library:SetAutoload(name)
    if not fsOK() then return false end
    writefile(self.Window.Folder.."/autoload.txt",tostring(name)); return true
end
function Library:LoadAutoload()
    if not fsOK() then return end
    local p=self.Window.Folder.."/autoload.txt"
    if isfile(p) then
        local n=readfile(p)
        local ok=self:LoadConfig(n)
        if ok then self:Notify("autoload: "..n) end
    end
end

------------------------------------------------------------------ section elements
local Section = {}
Section.__index = Section

function Section:AddLabel(str)
    local r = makeRow(self.Frame, 32, str); r.LayoutOrder = nextOrder(self)
    local l = r:FindFirstChildWhichIsA("TextLabel")
    if l then l.Size = UDim2.new(1,-24,1,0) end
    local obj={}; function obj:Set(s) if l then l.Text=s end end; return obj
end

function Section:AddToggle(o)
    local r = makeRow(self.Frame, 36, o.Name); r.LayoutOrder = nextOrder(self)
    local track = new("Frame", {Size=UDim2.fromOffset(44,22), Position=UDim2.new(1,-54,.5,-11), Parent=r})
    corner(track, 11); stroke(track, "Stroke", 1)
    local knob = new("Frame", {Size=UDim2.fromOffset(16,16), Position=UDim2.fromOffset(3,3),
        BackgroundColor3=WHITE, Parent=track})
    corner(knob, 8)
    local obj={Value=false}
    local function paint(anim)
        local kp = obj.Value and UDim2.fromOffset(25,3) or UDim2.fromOffset(3,3)
        local tc = obj.Value and Library.Theme.Accent or Library.Theme.Stroke
        if anim then
            TS:Create(knob,TweenInfo.new(.15),{Position=kp}):Play()
            TS:Create(track,TweenInfo.new(.15),{BackgroundColor3=tc}):Play()
        else knob.Position=kp; track.BackgroundColor3=tc end
    end
    function obj:Set(v,silent)
        obj.Value=v and true or false
        if o.Flag then Library.Flags[o.Flag]=obj.Value end
        paint(true); Library:RefreshPins()
        if not silent then safe(o.Callback,obj.Value) end
    end
    r.MouseButton1Click:Connect(function() obj:Set(not obj.Value) end)
    addUpdater(function() paint(false) end)
    if o.Flag then Library.Setters[o.Flag]=function(v) obj:Set(v) end end
    obj.Value=o.Default or false
    if o.Flag then Library.Flags[o.Flag]=obj.Value end
    paint(false)
    if obj.Value then safe(o.Callback,true) end
    pinnable(o.Flag or o.Name, r, {Name=o.Name, Type="toggle",
        Get=function() return obj.Value end, Fire=function() obj:Set(not obj.Value) end})
    return obj
end

function Section:AddButton(o)
    local r = makeRow(self.Frame, 38, o.Name); r.LayoutOrder = nextOrder(self)
    local b = new("TextButton", {Text=o.ButtonText or "run", Size=UDim2.fromOffset(80,26),
        Position=UDim2.new(1,-90,.5,-13), Font=MONO, TextSize=12,
        TextColor3=Color3.new(0,0,0), AutoButtonColor=false, Parent=r})
    corner(b,5); th(b,"BackgroundColor3","Accent")
    local function fire() safe(o.Callback) end
    b.MouseButton1Click:Connect(fire)
    b.MouseEnter:Connect(function()
        TS:Create(b,TweenInfo.new(.1),{BackgroundColor3=Library.Theme.Accent:Lerp(WHITE,.2)}):Play()
    end)
    b.MouseLeave:Connect(function()
        TS:Create(b,TweenInfo.new(.1),{BackgroundColor3=Library.Theme.Accent}):Play()
    end)
    pinnable(o.Flag or o.Name, r, {Name=o.Name, Type="button", Fire=fire})
    return {Fire=fire}
end

function Section:AddSlider(o)
    local r = makeRow(self.Frame, 42); r.LayoutOrder = nextOrder(self)
    label(r, {Text=o.Name, Position=UDim2.fromOffset(12,0), Size=UDim2.fromOffset(100,42)})
    local box = new("TextBox", {Size=UDim2.fromOffset(54,24), Position=UDim2.new(1,-64,.5,-12),
        Font=MONO, TextSize=12, ClearTextOnFocus=false, Parent=r})
    corner(box,5); stroke(box,"Stroke",1)
    th(box,"BackgroundColor3","Bg"); th(box,"TextColor3","Text")
    local hit = new("TextButton", {Text="", BackgroundTransparency=1,
        Position=UDim2.fromOffset(118,0), Size=UDim2.new(1,-188,1,0), Parent=r})
    local bar = new("Frame", {Size=UDim2.new(1,0,0,4), Position=UDim2.new(0,0,.5,-2),
        BorderSizePixel=0, Parent=hit})
    corner(bar,2); th(bar,"BackgroundColor3","Stroke")
    local fill = new("Frame", {Size=UDim2.new(0,0,1,0), BorderSizePixel=0, Parent=bar})
    corner(fill,2); th(fill,"BackgroundColor3","Accent")
    local knob = new("Frame", {Size=UDim2.fromOffset(14,14), BackgroundColor3=WHITE, Parent=bar})
    corner(knob,7)
    local min,max,inc = o.Min or 0, o.Max or 100, o.Increment or 1
    local dec=0; local s=tostring(inc); local dot=s:find("%.")
    if dot then dec=#s-dot end
    local obj={Value=min}
    local function snap(v)
        v=math.clamp(math.floor((v-min)/inc+.5)*inc+min,min,max)
        return tonumber(string.format("%."..dec.."f",v))
    end
    local function paint()
        local a=(obj.Value-min)/(max-min)
        fill.Size=UDim2.new(a,0,1,0)
        knob.Position=UDim2.new(a,-7,.5,-7)
        box.Text=tostring(obj.Value)
    end
    function obj:Set(v,silent)
        v=snap(tonumber(v) or min)
        local changed=v~=obj.Value; obj.Value=v
        if o.Flag then Library.Flags[o.Flag]=v end
        paint()
        if changed and not silent then safe(o.Callback,v) end
    end
    local function fromX(x)
        local a=math.clamp((x-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
        obj:Set(min+(max-min)*a)
    end
    local dragging=false
    hit.InputBegan:Connect(function(i) if isPress(i) then dragging=true; fromX(i.Position.X) end end)
    connect(UIS.InputChanged, function(i) if dragging and isMove(i) then fromX(i.Position.X) end end)
    connect(UIS.InputEnded, function(i) if isPress(i) then dragging=false end end)
    box.FocusLost:Connect(function() obj:Set(box.Text) end)
    if o.Flag then Library.Setters[o.Flag]=function(v) obj:Set(v) end end
    obj.Value=snap(o.Default or min)
    if o.Flag then Library.Flags[o.Flag]=obj.Value end
    paint()
    if o.Default then safe(o.Callback,obj.Value) end
    return obj
end

function Section:AddDropdown(o)
    local r = makeRow(self.Frame, 36, o.Name); r.LayoutOrder = nextOrder(self)
    local sel = label(r, {Size=UDim2.fromOffset(140,36), Position=UDim2.new(1,-164,0,0),
        TextXAlignment=Enum.TextXAlignment.Right, ColorKey="Sub", TextSize=12,
        TextTruncate=Enum.TextTruncate.AtEnd})
    label(r, {Text="▾", Size=UDim2.fromOffset(18,36), Position=UDim2.new(1,-22,0,0),
        TextXAlignment=Enum.TextXAlignment.Center, ColorKey="Sub", TextSize=10})
    local wf = new("Frame", {Size=UDim2.new(1,0,0,0), AutomaticSize=Y,
        BackgroundTransparency=0, Visible=false,
        LayoutOrder=r.LayoutOrder, Parent=self.Frame})
    th(wf,"BackgroundColor3","Element"); corner(wf,6); stroke(wf,"Stroke",1)
    new("UIListLayout",{Padding=UDim.new(0,2),Parent=wf})
    new("UIPadding",{PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,4),
        PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,4),Parent=wf})
    local obj={Value=nil,Options={}}
    function obj:Set(v,silent)
        obj.Value=v; sel.Text=v and tostring(v) or "none"
        if o.Flag then Library.Flags[o.Flag]=v end
        if not silent then safe(o.Callback,v) end
    end
    function obj:Refresh(opts)
        obj.Options=opts or {}
        for _,c in ipairs(wf:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
        for _,opt in ipairs(obj.Options) do
            local b=new("TextButton",{Text=tostring(opt), Size=UDim2.new(1,0,0,26),
                BackgroundTransparency=1, Font=MONO, TextSize=12, AutoButtonColor=false, Parent=wf})
            th(b,"TextColor3","Text"); corner(b,5)
            b.MouseEnter:Connect(function() b.BackgroundTransparency=0; b.BackgroundColor3=Library.Theme.Stroke end)
            b.MouseLeave:Connect(function() b.BackgroundTransparency=1 end)
            b.MouseButton1Click:Connect(function() obj:Set(opt); wf.Visible=false end)
        end
    end
    r.MouseButton1Click:Connect(function() wf.Visible=not wf.Visible end)
    if o.Flag then Library.Setters[o.Flag]=function(v) obj:Set(v) end end
    obj:Refresh(o.Options); obj:Set(o.Default,true)
    if o.Default then safe(o.Callback,o.Default) end
    return obj
end

local function kname(k) if typeof(k)=="EnumItem" then return k.Name end return k or "None" end

function Section:AddKeybind(o)
    local r = makeRow(self.Frame, 36, o.Name); r.LayoutOrder = nextOrder(self)
    local btn = new("TextButton", {Size=UDim2.fromOffset(90,24), Position=UDim2.new(1,-100,.5,-12),
        Font=MONO, TextSize=11, AutoButtonColor=false, Parent=r})
    corner(btn,5); stroke(btn,"Stroke",1)
    th(btn,"BackgroundColor3","Bg"); th(btn,"TextColor3","Sub")
    local obj={Value="None"}
    function obj:Set(v,silent)
        obj.Value=kname(v); btn.Text=obj.Value
        if o.Flag then Library.Flags[o.Flag]=obj.Value end
        if not silent then safe(o.Changed,obj.Value) end
    end
    btn.MouseButton1Click:Connect(function()
        if Library.Listening then return end
        Library.Listening=true; btn.Text="..."
        local c
        c=UIS.InputBegan:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.Keyboard then
                c:Disconnect()
                task.delay(.15,function() Library.Listening=false end)
                if i.KeyCode==Enum.KeyCode.Escape then obj:Set("None") else obj:Set(i.KeyCode) end
            end
        end)
    end)
    table.insert(Library._keybinds, {obj=obj, cb=o.Callback})
    if o.Flag then Library.Setters[o.Flag]=function(v) obj:Set(v) end end
    obj:Set(o.Default,true); return obj
end

function Section:AddTextBox(o)
    local r = makeRow(self.Frame, 36, o.Name); r.LayoutOrder = nextOrder(self)
    local box = new("TextBox", {Size=UDim2.fromOffset(140,24), Position=UDim2.new(1,-150,.5,-12),
        Font=MONO, TextSize=12, ClearTextOnFocus=false,
        PlaceholderText=o.Placeholder or "", Text=o.Default or "", Parent=r})
    corner(box,5); stroke(box,"Stroke",1)
    th(box,"BackgroundColor3","Bg"); th(box,"TextColor3","Text")
    local obj={Value=box.Text}
    function obj:Set(v,silent)
        obj.Value=tostring(v or ""); box.Text=obj.Value
        if o.Flag then Library.Flags[o.Flag]=obj.Value end
        if not silent then safe(o.Callback,obj.Value) end
    end
    box.FocusLost:Connect(function() obj:Set(box.Text) end)
    if o.Flag then Library.Setters[o.Flag]=function(v) obj:Set(v) end; Library.Flags[o.Flag]=obj.Value end
    return obj
end

------------------------------------------------------------------ window
function Library:KeySystem(cfg)
    cfg = cfg or {}
    local folder = cfg.Folder or "H4xxHub"
    local canFS = typeof(writefile)=="function" and typeof(readfile)=="function" and typeof(isfile)=="function"
    local keyPath = folder.."/key.txt"
    local GOOD = Color3.fromRGB(80,220,130)
    local BAD  = Color3.fromRGB(220,80,80)

    local function validate(k)
        k=tostring(k or ""):gsub("%s","")
        if k=="" then return false end
        if cfg.Validate then
            local ok,res=pcall(cfg.Validate,k); return ok and res==true
        end
        for _,v in ipairs(cfg.Keys or {}) do if v==k then return true end end
        return false
    end

    if canFS and cfg.SaveKey~=false then
        local ok,saved=pcall(function() if isfile(keyPath) then return readfile(keyPath) end end)
        if ok and saved and validate(saved) then return true end
    end

    local parent=getParent()
    local old=parent:FindFirstChild("H4xxKey"); if old then old:Destroy() end
    local gui=new("ScreenGui",{Name="H4xxKey",ResetOnSpawn=false,IgnoreGuiInset=true,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=1000,Parent=parent})
    Library.KeyGui=gui

    local done=Instance.new("BindableEvent")
    local finished=false
    local function result(v)
        if finished then return end; finished=true; done:Fire(v)
    end
    Library._keyResult=result

    local km=new("Frame",{AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(360,240), Visible=false, Parent=gui})
    th(km,"BackgroundColor3","Bg"); corner(km,10); stroke(km,"Accent",1.5)
    local ksc=new("UIScale",{Parent=km})

    local hd=new("Frame",{Size=UDim2.new(1,0,0,48), BorderSizePixel=0, Parent=km})
    th(hd,"BackgroundColor3","Panel"); corner(hd,10)
    new("Frame",{Size=UDim2.new(1,0,0,1), Position=UDim2.new(0,0,1,-1),
        BorderSizePixel=0, Parent=hd}).BackgroundColor3=Library.Theme.Stroke
    label(hd,{Text=(cfg.Title or "H4xx")..(cfg.TitleAccent and (" "..cfg.TitleAccent) or ""),
        Font=BOLD, TextSize=16, Position=UDim2.fromOffset(16,0),
        Size=UDim2.new(1,-60,1,0), ColorKey="Text"})
    label(hd,{Text=cfg.Subtitle or "key system", Position=UDim2.fromOffset(16,26),
        Size=UDim2.new(1,-60,0,16), TextSize=11, ColorKey="Sub"})
    local closeK=new("TextButton",{Text="×", Size=UDim2.fromOffset(32,32),
        Position=UDim2.new(1,-40,.5,-16), Font=BOLD, TextSize=18,
        AutoButtonColor=false, Parent=hd})
    th(closeK,"BackgroundColor3","Panel"); th(closeK,"TextColor3","Sub"); corner(closeK,6)
    closeK.MouseEnter:Connect(function()
        TS:Create(closeK,TweenInfo.new(.1),{BackgroundColor3=BAD}):Play()
    end)
    closeK.MouseLeave:Connect(function()
        TS:Create(closeK,TweenInfo.new(.1),{BackgroundColor3=Library.Theme.Panel}):Play()
    end)
    draggable(hd,km)

    label(km,{Text="enter key to continue", Position=UDim2.fromOffset(16,60),
        Size=UDim2.new(1,-32,0,16), TextSize=11, ColorKey="Sub"})
    local bf=new("Frame",{Position=UDim2.fromOffset(16,82), Size=UDim2.new(1,-32,0,38), Parent=km})
    th(bf,"BackgroundColor3","Element"); corner(bf,6)
    local bst=stroke(bf,"Stroke",1)
    local box=new("TextBox",{BackgroundTransparency=1, Position=UDim2.fromOffset(10,0),
        Size=UDim2.new(1,-20,1,0), Font=MONO, TextSize=13,
        PlaceholderText="paste key here...", Text="", ClearTextOnFocus=false,
        TextXAlignment=Enum.TextXAlignment.Left, Parent=bf})
    th(box,"TextColor3","Text"); box.PlaceholderColor3=Library.Theme.Sub
    box.Focused:Connect(function()
        TS:Create(bst,TweenInfo.new(.15),{Color=Library.Theme.Accent}):Play()
    end)

    local status=label(km,{Text="", Position=UDim2.fromOffset(16,126),
        Size=UDim2.new(1,-32,0,16), TextSize=11, ColorKey="Sub"})
    local function setStatus(msg,col) status.Text=msg; status.TextColor3=col or Library.Theme.Sub end

    local function mkBtn(txt,pos,sz,filled)
        local b=new("TextButton",{Text=txt, Position=pos, Size=sz, Font=MONO,
            TextSize=13, AutoButtonColor=false, Parent=km})
        corner(b,6)
        if filled then
            th(b,"BackgroundColor3","Accent"); b.TextColor3=Color3.new(0,0,0)
        else
            th(b,"BackgroundColor3","Element"); th(b,"TextColor3","Text"); stroke(b,"Stroke",1)
        end
        return b
    end
    local check=mkBtn("check key", UDim2.fromOffset(16,150), UDim2.new(1,-32,0,36), true)
    local getBtn=mkBtn("get key",  UDim2.fromOffset(16,196), UDim2.new(.5,-20,0,30), false)
    local dcBtn=cfg.DiscordLink and mkBtn("discord", UDim2.new(.5,4,0,196), UDim2.new(.5,-20,0,30), false) or nil

    local function copyLink(link,msg)
        if not link or link=="" then setStatus("link not set",BAD); return end
        if typeof(setclipboard)=="function" then setclipboard(link); setStatus(msg,GOOD)
        else setStatus(link) end
    end
    getBtn.MouseButton1Click:Connect(function() copyLink(cfg.GetKeyLink,"copied key link") end)
    if dcBtn then dcBtn.MouseButton1Click:Connect(function() copyLink(cfg.DiscordLink,"copied discord link") end) end

    local function shake()
        local base=km.Position
        for _,dx in ipairs({-8,8,-5,5,-2,0}) do
            TS:Create(km,TweenInfo.new(.04),{Position=base+UDim2.fromOffset(dx,0)}):Play()
            task.wait(.04)
        end
    end

    local busy=false
    local function submit()
        if busy then return end; busy=true
        TS:Create(bst,TweenInfo.new(.15),{Color=Library.Theme.Stroke}):Play()
        setStatus("checking...")
        local key=box.Text
        if validate(key) then
            setStatus("valid ✓",GOOD)
            TS:Create(bst,TweenInfo.new(.2),{Color=GOOD}):Play()
            if canFS and cfg.SaveKey~=false then
                pcall(function()
                    if typeof(isfolder)=="function" and typeof(makefolder)=="function"
                        and not isfolder(folder) then makefolder(folder) end
                    writefile(keyPath,(key:gsub("%s","")))
                end)
            end
            task.wait(.4)
            local t=TS:Create(km,TweenInfo.new(.2,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Size=UDim2.fromOffset(360,0)})
            t.Completed:Connect(function() gui:Destroy(); result(true) end)
            t:Play()
        else
            setStatus("invalid key",BAD)
            TS:Create(bst,TweenInfo.new(.2),{Color=BAD}):Play()
            shake(); busy=false
        end
    end
    check.MouseButton1Click:Connect(submit)
    box.FocusLost:Connect(function(enter) if enter then submit() end end)
    closeK.MouseButton1Click:Connect(function()
        local t=TS:Create(km,TweenInfo.new(.2,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Size=UDim2.fromOffset(360,0)})
        t.Completed:Connect(function() gui:Destroy(); result(false) end)
        t:Play()
    end)

    km.Visible=true
    TS:Create(ksc,TweenInfo.new(.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
    ksc.Scale=0.85

    local r=done.Event:Wait(); done:Destroy(); return r
end

function Library:CreateWindow(cfg)
    cfg = cfg or {}
    local Window={Tabs={}, Folder=cfg.Folder or "H4xxHub",
        ToggleKey=cfg.ToggleKey or Enum.KeyCode.RightShift,
        Minimized=false, Hidden=false, UserScale=1}
    Library.Window=Window

    local parent=getParent()
    local old=parent:FindFirstChild("H4xxUI"); if old then old:Destroy() end
    local gui=new("ScreenGui",{Name="H4xxUI",ResetOnSpawn=false,IgnoreGuiInset=true,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=999})
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
    gui.Parent=parent
    Library.Gui=gui
    if getgenv then getgenv().H4XX_UI=Library end

    -- notifications
    local nh=new("Frame",{BackgroundTransparency=1,Size=UDim2.fromOffset(220,360),
        Position=UDim2.new(1,-230,1,-370),Parent=gui})
    new("UIListLayout",{Padding=UDim.new(0,5),VerticalAlignment=Enum.VerticalAlignment.Bottom,Parent=nh})
    Library.NotifyHolder=nh

    -- main window
    local main=new("Frame",{AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(540,320),
        Position=UDim2.fromScale(.5,.5),Visible=false,Parent=gui})
    th(main,"BackgroundColor3","Bg"); corner(main,10); stroke(main,"Accent",1)
    local msc=new("UIScale",{Parent=main})
    Window.Scale=msc

    -- header
    local hd=new("Frame",{Size=UDim2.new(1,0,0,46),BorderSizePixel=0,Parent=main})
    th(hd,"BackgroundColor3","Panel"); corner(hd,10)
    new("Frame",{Size=UDim2.new(1,0,0,1),Position=UDim2.new(0,0,1,-1),
        BorderSizePixel=0,Parent=hd}).BackgroundColor3=Library.Theme.Stroke

    local titleTxt = (cfg.Title or "H4xx")
    if cfg.TitleAccent then titleTxt = titleTxt.." "..cfg.TitleAccent end
    label(hd,{Text=titleTxt, Font=BOLD, TextSize=15,
        Position=UDim2.fromOffset(16,0), Size=UDim2.new(0.5,0,0.6,0), ColorKey="Text"})
    label(hd,{Text=cfg.Subtitle or "", Position=UDim2.fromOffset(16,26),
        Size=UDim2.new(0.5,0,0,16), TextSize=11, ColorKey="Sub"})

    local function hbtn(txt,xoff,hov)
        local b=new("TextButton",{Text=txt, Size=UDim2.fromOffset(32,32),
            Position=UDim2.new(1,xoff,.5,-16), Font=BOLD, TextSize=16,
            AutoButtonColor=false, Parent=hd})
        th(b,"BackgroundColor3","Panel"); th(b,"TextColor3","Sub"); corner(b,6)
        b.MouseEnter:Connect(function()
            TS:Create(b,TweenInfo.new(.1),{BackgroundColor3=hov or Library.Theme.Stroke}):Play()
        end)
        b.MouseLeave:Connect(function()
            TS:Create(b,TweenInfo.new(.1),{BackgroundColor3=Library.Theme.Panel}):Play()
        end)
        return b
    end
    local minBtn   = hbtn("–",-76)
    local closeBtn = hbtn("×",-40,Color3.fromRGB(180,50,50))
    draggable(hd,main)

    -- pill
    local pill=new("Frame",{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,8),
        Size=UDim2.fromOffset(0,40),AutomaticSize=Enum.AutomaticSize.X,
        Visible=false,Parent=gui})
    th(pill,"BackgroundColor3","Panel"); corner(pill,10); stroke(pill,"Accent",1)
    local psc=new("UIScale",{Parent=pill})
    new("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,6),
        VerticalAlignment=Enum.VerticalAlignment.Center,Parent=pill})
    new("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,8),Parent=pill})
    local pt=label(pill,{Text=titleTxt,Font=BOLD,TextSize=13,
        Size=UDim2.fromOffset(0,40),AutomaticSize=Enum.AutomaticSize.X,
        TextXAlignment=Enum.TextXAlignment.Left,ColorKey="Text",LayoutOrder=1})
    local arrow=new("TextButton",{Text="↑",Font=BOLD,TextSize=14,
        Size=UDim2.fromOffset(32,28),AutoButtonColor=false,LayoutOrder=2,Parent=pill})
    th(arrow,"BackgroundColor3","Element"); th(arrow,"TextColor3","Sub"); corner(arrow,6)
    arrow.MouseEnter:Connect(function()
        TS:Create(arrow,TweenInfo.new(.1),{BackgroundColor3=Library.Theme.Accent}):Play()
    end)
    arrow.MouseLeave:Connect(function()
        TS:Create(arrow,TweenInfo.new(.1),{BackgroundColor3=Library.Theme.Element}):Play()
    end)
    local grip=new("TextButton",{Text="⠿",Font=MONO,TextSize=16,
        Size=UDim2.fromOffset(24,28),AutoButtonColor=false,LayoutOrder=3,Parent=pill})
    th(grip,"BackgroundColor3","Element"); th(grip,"TextColor3","Sub"); corner(grip,6)
    draggable(grip,pill)

    local function setShown(frame,sc,target,show)
        local tok=(frame:GetAttribute("tok") or 0)+1
        frame:SetAttribute("tok",tok)
        if show then
            sc.Scale=target*0.85; frame.Visible=true
            TS:Create(sc,TweenInfo.new(.28,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=target}):Play()
        else
            if not frame.Visible then return end
            local t=TS:Create(sc,TweenInfo.new(.15,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Scale=target*0.85})
            t.Completed:Connect(function()
                if frame:GetAttribute("tok")==tok then frame.Visible=false; sc.Scale=target end
            end)
            t:Play()
        end
    end

    local function vis()
        local us=Window.UserScale
        setShown(main,msc,us,not Window.Hidden and not Window.Minimized)
        setShown(pill,psc,us,not Window.Hidden and Window.Minimized)
    end
    minBtn.MouseButton1Click:Connect(function() Window.Minimized=true; vis() end)
    arrow.MouseButton1Click:Connect(function() Window.Minimized=false; vis() end)
    closeBtn.MouseButton1Click:Connect(function() Library:Unload() end)

    connect(UIS.InputBegan,function(i,gp)
        if gp or Library.Listening or i.UserInputType~=Enum.UserInputType.Keyboard then return end
        if i.KeyCode.Name==Window.ToggleKey.Name then Window.Hidden=not Window.Hidden; vis(); return end
        for _,k in ipairs(Library._keybinds) do
            if k.cb and k.obj.Value~="None" and i.KeyCode.Name==k.obj.Value then safe(k.cb) end
        end
    end)

    -- sidebar + content
    local side=new("ScrollingFrame",{Size=UDim2.fromOffset(130,258),Position=UDim2.fromOffset(8,54),
        BackgroundTransparency=1,ScrollBarThickness=0,AutomaticCanvasSize=Y,
        CanvasSize=UDim2.new(),BorderSizePixel=0,Parent=main})
    new("UIListLayout",{Padding=UDim.new(0,4),Parent=side})
    local content=new("Frame",{Size=UDim2.fromOffset(390,258),Position=UDim2.fromOffset(144,54),
        BackgroundTransparency=1,Parent=main})

    -- pin panel
    local panel=new("Frame",{Size=UDim2.fromOffset(140,0),AutomaticSize=Y,
        Position=UDim2.new(0,16,.4,0),Visible=false,Parent=gui})
    th(panel,"BackgroundColor3","Panel"); corner(panel,8); stroke(panel,"Accent",1)
    new("UIListLayout",{Padding=UDim.new(0,3),Parent=panel})
    new("UIPadding",{PaddingTop=UDim.new(0,6),PaddingBottom=UDim.new(0,6),
        PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,6),Parent=panel})
    local ph2=label(panel,{Text="// shortcuts",Font=BOLD,TextSize=11,
        Size=UDim2.new(1,0,0,18),LayoutOrder=0,ColorKey="Sub"})
    draggable(ph2,panel)
    Library.PinPanel=panel
    addUpdater(function() Library:RefreshPins() end)

    ---------------------------------------------------------------- tabs
    function Window:AddTab(name,_icon,fallback)
        local Tab={Active=false}
        local btn=new("TextButton",{Text="",Size=UDim2.new(1,0,0,36),
            AutoButtonColor=false,Parent=side})
        corner(btn,6); stroke(btn,"Stroke",1)
        label(btn,{Text=(fallback or "")..(" "..name), Font=BOLD,
            Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-14,1,0),TextSize=13})
        local page=new("ScrollingFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
            BorderSizePixel=0,ScrollBarThickness=2,AutomaticCanvasSize=Y,
            CanvasSize=UDim2.new(),Visible=false,Parent=content})
        th(page,"ScrollBarImageColor3","Accent")
        new("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder,Parent=page})
        new("UIPadding",{PaddingRight=UDim.new(0,4),Parent=page})
        Tab.Page=page

        local function paint(instant)
            local c=Tab.Active and Library.Theme.Accent or Library.Theme.Element
            if instant==true then btn.BackgroundColor3=c
            else TS:Create(btn,TweenInfo.new(.15),{BackgroundColor3=c}):Play() end
            local tl=btn:FindFirstChildWhichIsA("TextLabel")
            if tl then
                local tc=Tab.Active and Color3.new(0,0,0) or Library.Theme.Text
                if instant==true then tl.TextColor3=tc
                else TS:Create(tl,TweenInfo.new(.15),{TextColor3=tc}):Play() end
            end
        end
        addUpdater(paint); Tab.Paint=paint
        btn.MouseEnter:Connect(function()
            if not Tab.Active then
                TS:Create(btn,TweenInfo.new(.1),{BackgroundColor3=Library.Theme.Stroke}):Play()
            end
        end)
        btn.MouseLeave:Connect(function() paint() end)
        btn.MouseButton1Click:Connect(function()
            if Tab.Active then return end
            for _,t in ipairs(Window.Tabs) do
                t.Active=(t==Tab); t.Page.Visible=t.Active; t.Paint()
            end
            page.Position=UDim2.fromOffset(0,10)
            TS:Create(page,TweenInfo.new(.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
                {Position=UDim2.fromOffset(0,0)}):Play()
        end)
        table.insert(Window.Tabs,Tab)
        if #Window.Tabs==1 then Tab.Active=true; page.Visible=true end
        paint(true)

        local order=0
        function Tab:AddSection(title)
            order+=1
            local f=new("Frame",{Size=UDim2.new(1,0,0,0),AutomaticSize=Y,
                BackgroundTransparency=1,LayoutOrder=order,Parent=page})
            new("UIListLayout",{Padding=UDim.new(0,3),SortOrder=Enum.SortOrder.LayoutOrder,Parent=f})
            local hd2=new("Frame",{Size=UDim2.new(1,0,0,28),LayoutOrder=0,Parent=f})
            th(hd2,"BackgroundColor3","Element"); corner(hd2,6)
            local bar2=new("Frame",{Size=UDim2.fromOffset(3,14),
                Position=UDim2.new(0,8,.5,-7),BorderSizePixel=0,Parent=hd2})
            corner(bar2,2); th(bar2,"BackgroundColor3","Accent")
            label(hd2,{Text="// "..title,Font=BOLD,TextSize=12,
                Position=UDim2.fromOffset(20,0),Size=UDim2.new(1,-26,1,0),ColorKey="Sub"})
            return setmetatable({Frame=f},Section)
        end
        return Tab
    end

    function Window:BuildSettings(_icon)
        local tab=Window:AddTab("Settings","⚙","⚙")
        local th2=tab:AddSection("Theme")
        for _,key in ipairs({"Accent","Bg","Panel","Element","Stroke","Text","Sub"}) do
            th2:AddButton({Name=key, ButtonText="reset", Callback=function()
                Library:SetTheme(key,Library.DefaultTheme[key])
            end})
        end
        local ui2=tab:AddSection("Interface")
        ui2:AddKeybind({Name="toggle key",Flag="MenuKey",Default=Window.ToggleKey,
            Changed=function(k) if k~="None" then Window.ToggleKey=Enum.KeyCode[k] end end})
        ui2:AddToggle({Name="show shortcuts",Flag="ShowShortcuts",Default=true,
            Callback=function(v) Library.ShowShortcuts=v; Library:RefreshPins() end})
        ui2:AddButton({Name="unload",ButtonText="unload",Callback=function() Library:Unload() end})
        local cf=tab:AddSection("Config")
        if not fsOK() then cf:AddLabel("executor doesn't support fs"); return tab end
        local cname=cf:AddTextBox({Name="name",Placeholder="config name"})
        local dd=cf:AddDropdown({Name="configs",Options=Library:ListConfigs()})
        local function refresh() dd:Refresh(Library:ListConfigs()) end
        cf:AddButton({Name="save",ButtonText="save",Callback=function()
            local ok,r=Library:SaveConfig(cname.Value~="" and cname.Value or dd.Value)
            Library:Notify(ok and "saved: "..r or tostring(r)); refresh()
        end})
        cf:AddButton({Name="load",ButtonText="load",Callback=function()
            local ok,r=Library:LoadConfig(dd.Value)
            Library:Notify(ok and "loaded: "..r or tostring(r))
        end})
        cf:AddButton({Name="delete",ButtonText="del",Callback=function()
            Library:Notify(Library:DeleteConfig(dd.Value) and "deleted" or "failed")
            dd:Set(nil,true); refresh()
        end})
        cf:AddButton({Name="autoload",ButtonText="set",Callback=function()
            if dd.Value then Library:SetAutoload(dd.Value); Library:Notify("autoload: "..dd.Value) end
        end})
        return tab
    end

    vis()
    return Window
end

return Library
