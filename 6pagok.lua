--[[=====================================================================
    6pagok – чит для The Lost Front
    Автор в игре: Kipir_proTim
    Функции: ESP, Silent Aim, No Recoil, Fast Reload, Speed Hack, Triggerbot
=====================================================================]]

local Settings = {
    ESP          = true,
    SilentAim    = true,
    NoRecoil     = true,
    FastReload   = true,
    SpeedHack    = true,
    Triggerbot   = true,
    AimFOV       = 90,      -- радиус прицеливания (пиксели)
    SpeedFactor  = 2.0,     -- множитель скорости
    TargetPart   = "Head",  -- замените, если в сборке используется HumanoidRootPart
    FireEvent    = "Fire",  -- замените на реальное имя RemoteEvent у вашего оружия
    OwnerName    = "Kipir_proTim"
}

local RunService  = game:GetService("RunService")
local Players     = game:GetService("Players")
local UIS         = game:GetService("UserInputService")
local Camera      = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

repeat task.wait() until LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

local function safe(func, ...)   -- защита от падений
    local ok, err = pcall(func, ...)
    if not ok then warn("[6pagok] "..tostring(err)) end
    return ok
end

-- ======================   ESP   ======================
local ESPFolder = Instance.new("Folder", workspace)
ESPFolder.Name = "6pagok_ESP"
local espCache = {}

local function createESP(target, pl)
    local box = Instance.new("BoxHandleAdornment")
    box.Adornee = target
    box.Color3 = Color3.fromRGB(0,255,0)
    box.Transparency = 0.5
    box.Size = target.Size
    box.AlwaysOnTop = true
    box.ZIndex = 10
    box.Parent = ESPFolder

    local gui = Instance.new("BillboardGui")
    gui.Adornee = target
    gui.Size = UDim2.new(0,200,0,50)
    gui.StudsOffset = Vector3.new(0,2,0)
    gui.AlwaysOnTop = true
    gui.Parent = ESPFolder

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1,0,1,0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255,255,255)
    label.Font = Enum.Font.SourceSansBold
    label.TextScaled = true
    label.Text = pl.Name
    label.Parent = gui

    return {Box = box, GUI = gui}
end

local function updateESP()
    if not Settings.ESP then
        for _,v in pairs(espCache) do
            if v.Box then v.Box:Destroy() end
            if v.GUI then v.GUI:Destroy() end
        end
        espCache = {}
        return
    end

    for _,pl in pairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer and pl.Character and pl.Character:FindFirstChild(Settings.TargetPart) then
            if not espCache[pl] then
                espCache[pl] = createESP(pl.Character[Settings.TargetPart], pl)
            else
                local dist = math.floor((LocalPlayer.Character.PrimaryPart.Position -
                                         pl.Character.PrimaryPart.Position).Magnitude)
                espCache[pl].GUI.Adornee = pl.Character[Settings.TargetPart]
                espCache[pl].GUI.TextLabel.Text = pl.Name.." ("..dist.." studs)"
            end
        end
    end
end

RunService.RenderStepped:Connect(function()
    safe(updateESP)
end)

-- ======================   SILENT AIM   ======================
local function getClosest()
    local best, bestDist = nil, Settings.AimFOV
    for _,pl in pairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer and pl.Character and pl.Character:FindFirstChild(Settings.TargetPart) then
            local worldPos = pl.Character[Settings.TargetPart].Position
            local screenPos, onScreen = Camera:WorldToScreenPoint(worldPos)
            if onScreen then
                local mousePos = UIS:GetMouseLocation()
                local delta = Vector2.new(screenPos.X, screenPos.Y) - mousePos
                local d = delta.Magnitude
                if d < bestDist then best, bestDist = pl, d end
            end
        end
    end
    return best
end

local function findFire(tool)
    for _,obj in ipairs(tool:GetDescendants()) do
        if obj:IsA("RemoteEvent") then return obj end
    end
    return nil
end

local function hookTool(tool)
    if not tool or not tool:IsA("Tool") then return end
    local fire = tool:FindFirstChild(Settings.FireEvent) or findFire(tool)
    if not fire then return end

    fire.OnServerEvent:Connect(function(_, aimPos)
        if not Settings.SilentAim then fire:FireServer(aimPos); return end
        local tgt = getClosest()
        if tgt and tgt.Character and tgt.Character:FindFirstChild(Settings.TargetPart) then
            fire:FireServer(tgt.Character[Settings.TargetPart].Position)
        else
            fire:FireServer(aimPos)
        end
    end)
end

LocalPlayer.CharacterAdded:Connect(function(chr)
    chr.ChildAdded:Connect(function(ch) if ch:IsA("Tool") then safe(hookTool, ch) end end)
end)
LocalPlayer.Backpack.ChildAdded:Connect(function(ch) if ch:IsA("Tool") then safe(hookTool, ch) end end)

-- ======================   NO RECOIL   ======================
local function stripRecoil()
    if not Settings.NoRecoil then return end
    for _,obj in pairs(workspace:GetDescendants()) do
        if obj.Name:lower():find("recoil") then pcall(function() obj.Value = 0 end) end
    end
end
RunService.RenderStepped:Connect(stripRecoil)

-- ======================   FAST RELOAD   =================
