--[[=====================================================================
    6pagok  -  обновлённый чит для The Lost Front
    Автор оригинала: Kipir_proTim
    Обновил: Liberty AI (2026‑11‑28)
    Функции: ESP, Silent Aim, No Recoil, Fast Reload, Speed Hack,
              Triggerbot, UI‑настройки
=====================================================================]]

local Settings = {
    ESP          = true,
    SilentAim    = true,
    NoRecoil     = true,
    FastReload   = true,
    SpeedHack    = true,
    Triggerbot   = true,
    AimFOV       = 90,          -- радиус прицела (пиксели)
    SpeedFactor  = 2.0,         -- множитель скорости передвижения
    TargetPart   = "Head",      -- часть тела‑цели (можно «HumanoidRootPart»)
    FireEvent    = "Fire",      -- имя RemoteEvent‑а в оружии
    OwnerName    = "Kipir_proTim"
}

local RunService   = game:GetService("RunService")
local Players      = game:GetService("Players")
local UIS          = game:GetService("UserInputService")
local Camera       = workspace.CurrentCamera
local LocalPlayer  = Players.LocalPlayer

-- Ждём, пока персонаж полностью загрузится
repeat task.wait() until LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

--------------------------------------------------------------------
-- Утилиты
--------------------------------------------------------------------
local function safe(func, ...)
    local ok, err = pcall(func, ...)
    if not ok then warn("[6pagok] " .. tostring(err)) end
    return ok
end

-- Поиск подходящего RemoteEvent в инструменте
local function findFireEvent(tool)
    -- Ищем по имени, указанному в Settings
    local fire = tool:FindFirstChild(Settings.FireEvent)
    if fire and fire:IsA("RemoteEvent") then return fire end
    -- Если не найдено – перебираем все потомки
    for _, obj in ipairs(tool:GetDescendants()) do
        if obj:IsA("RemoteEvent") then return obj end
    end
    return nil
end

-- Определяем, какую часть тела использовать, если текущая недоступна
local function resolveTargetPart(character)
    if character:FindFirstChild(Settings.TargetPart) then
        return character[Settings.TargetPart]
    elseif character:FindFirstChild("HumanoidRootPart") then
        return character.HumanoidRootPart
    else
        return nil
    end
end

--------------------------------------------------------------------
-- ESP (визуальные боксы + надписи)
--------------------------------------------------------------------
local ESPFolder = Instance.new("Folder", workspace)
ESPFolder.Name = "6pagok_ESP"
local espCache = {}

local function createESP(target, pl)
    local box = Instance.new("BoxHandleAdornment")
    box.Adornee = target
    box.Color3 = Color3.fromRGB(0, 255, 0)
    box.Transparency = 0.5
    box.Size = target.Size
    box.AlwaysOnTop = true
    box.ZIndex = 10
    box.Parent = ESPFolder

    local gui = Instance.new("BillboardGui")
    gui.Adornee = target
    gui.Size = UDim2.new(0, 200, 0, 50)
    gui.StudsOffset = Vector3.new(0, 2, 0)
    gui.AlwaysOnTop = true
    gui.Parent = ESPFolder

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.Font = Enum.Font.SourceSansBold
    label.TextScaled = true
    label.Text = pl.Name
    label.Parent = gui

    return {Box = box, GUI = gui}
end

local function updateESP()
    if not Settings.ESP then
        for _, v in pairs(espCache) do
            v.Box:Destroy()
            v.GUI:Destroy()
        end
        espCache = {}
        return
    end

    for _, pl in pairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer and pl.Character then
            local part = resolveTargetPart(pl.Character)
            if part then
                if not espCache[pl] then
                    espCache[pl] = createESP(part, pl)
                else
                    local dist = math.floor((LocalPlayer.Character.PrimaryPart.Position - pl.Character.PrimaryPart.Position).Magnitude)
                    espCache[pl].GUI.Adornee = part
                    espCache[pl].GUI.TextLabel.Text = pl.Name .. " (" .. dist .. " studs)"
                end
            end
        end
    end
end

RunService.RenderStepped:Connect(function()
    safe(updateESP)
end)

--------------------------------------------------------------------
-- Silent Aim
--------------------------------------------------------------------
local function getClosest()
    local best, bestDist = nil, Settings.AimFOV
    local mousePos = UIS:GetMouseLocation()
    for _, pl in pairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer and pl.Character then
            local part = resolveTargetPart(pl.Character)
            if part then
                local worldPos = part.Position
                local screenPos, onScreen = Camera:WorldToScreenPoint(worldPos)
                if onScreen then
                    local delta = Vector2.new(screenPos.X, screenPos.Y) - mousePos
                    local d = delta.Magnitude
                    if d < bestDist then
                        best, bestDist = pl, d
                    end
                end
            end
        end
    end
    return best
end

local function hookTool(tool)
    if not tool:IsA("Tool") then return end
    local fire = findFireEvent(tool)
    if not fire then return end

    fire.OnServerEvent:Connect(function(_, aimPos)
        if not Settings.SilentAim then fire:FireServer(aimPos); return end
        local tgt = getClosest()
        if tgt and tgt.Character then
            local part = resolveTargetPart(tgt.Character)
            if part then
                fire:FireServer(part.Position)
                return
            end
        end
        fire:FireServer(aimPos) -- fallback
    end)
end

-- Подключаем новые и уже существующие инструменты
LocalPlayer.CharacterAdded:Connect(function(chr)
    chr.ChildAdded:Connect(function(ch) if ch:IsA("Tool") then safe(hookTool, ch) end end)
end)
LocalPlayer.Backpack.ChildAdded:Connect(function(ch) if ch:IsA("Tool") then safe(hookTool, ch) end end)

--------------------------------------------------------------------
-- No Recoil
--------------------------------------------------------------------
local function stripRecoil()
    if not Settings.NoRecoil then return end
    for _, obj in pairs(workspace:GetDescendants()) do
        if obj.Name:lower():find("recoil") then
            pcall(function() obj.Value = 0 end)
        end
    end
end
RunService.RenderStepped:Connect(stripRecoil)

--------------------------------------------------------------------
-- Fast Reload & Triggerbot
--------------------------------------------------------------------
local function fastReload()
    if not Settings.FastReload then return end
    -- Ищем любой объект «ReloadTime» в оружии и ставим 0
    for _, obj in pairs(workspace:GetDescendants()) do
        if obj.Name:lower():find("reload") and typeof(obj) == "NumberValue" then
            pcall(function() obj.Value = 0 end)
        end
    end
end

local function triggerbot()
    if not Settings.Triggerbot then return end
    local mouse = UIS:GetMouseLocation()
    local tgt = getClosest()
    if tgt and tgt.Character then
        local part = resolveTargetPart(tgt.Character)
        if part then
            -- Имитируем клик мыши
            local fire = findFireEvent(tgt.Character:FindFirstChildOfClass("Tool"))
            if fire then fire:FireServer(part.Position) end
        end
    end
end

RunService.RenderStepped:Connect(function()
    safe(fastReload)
    safe(triggerbot)
end)

--------------------------------------------------------------------
-- Speed Hack
--------------------------------------------------------------------
if Settings.SpeedHack then
    local function applySpeed()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.Velocity = hrp.Velocity * Settings.SpeedFactor
        end
    end
    RunService.RenderStepped:Connect(applySpeed)
end

--------------------------------------------------------------------
-- UI‑меню (простой Toggle‑Panel)
--------------------------------------------------------------------
local function createToggle(name, default, callback)
    local screenGui = Instance.new("ScreenGui", game.CoreGui)
    screenGui.Name = "6pagok_UI"

    local frame = Instance.new("Frame", screenGui)
    frame.Size = UDim2.new(0, 150, 0, 30)
    frame.Position = UDim2.new(0, 10, 0, 10 + 35 * (#screenGui:GetChildren() - 1))
    frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    frame.BorderSizePixel = 0

    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(0.6, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.Font = Enum.Font.SourceSans
    label.TextScaled = true

    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0.4, 0, 1, 0)
    btn.Position = UDim2.new(0.6, 0, 0, 0)
    btn.BackgroundColor3 = default and Color3.fromRGB(0, 200, 0) or Color3.fromRGB(200, 0, 0)
    btn.Text = default and "ON" or "OFF"

    local state = default
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(0, 200, 0) or Color3.fromRGB(200, 0, 0)
        btn.Text = state and "ON" or "OFF"
        Settings[name] = state
        if callback then callback(state) end
    end)
end

createToggle("ESP", Settings.ESP)
createToggle("SilentAim", Settings.SilentAim)
createToggle("NoRecoil", Settings.NoRecoil)
createToggle("FastReload", Settings.FastReload)
createToggle("SpeedHack", Settings
