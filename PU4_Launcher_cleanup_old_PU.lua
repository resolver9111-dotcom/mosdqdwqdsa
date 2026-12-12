--[[
    ПУ-4 / ПУ-2 / ПУ-1  |  executor script  v2
    * качает pu4.rbxm, звуки и текстуру дыма с твоего GitHub
    * модель сама подгоняется под размер руки (TargetLength), дула и хват находятся автоматически
    * бесконечные патроны, кассета перезаряжается сама
    * ЛКМ - выстрел | V - режим (одиночный / залп) | C - тип патрона | R - сменить кассету | T - взять/убрать
    * пушка лежит в инвентаре (хотбар), есть анимации R6: достать, хват двумя руками, отдача, смена кассеты, переключатели
    * всё клиентское: эффекты видишь только ты (FE)
]]

---------------------------------------------------------------- CONFIG
local BASE = "https://raw.githubusercontent.com/resolver9111-dotcom/mosdqdwqdsa/main/"

local CONFIG = {
    URL        = "https://github.com/resolver9111-dotcom/mosdqdwqdsa/raw/refs/heads/main/pu4.rbxm",
    URLFallback = BASE .. "pu4.rbxm",   -- запасная прямая ссылка, если первая не откроется
    FileName   = "PU4_model.rbxm",
    Preset     = "PU4",          -- "PU1" / "PU2" / "PU4"
    AutoEquip  = false,          -- false = пушка просто лежит в инвентаре, берёшь цифрой или клавишей EquipKey
    EquipKey   = Enum.KeyCode.T, -- взять/убрать пушку (если хотбар скрыт игрой)
    OwnSlot    = true,           -- свой слот над хотбаром (клик = взять/убрать), на случай если игра прячет свой инвентарь
    Animations = true,           -- анимации для R6 (на R15 пропускаются)

    -- РАЗМЕР В РУКЕ: самая длинная сторона модели в студах (не зависит от того, какого размера модель в файле)
    TargetLength = 0.90,         -- мало -> 0.65, много -> 1.1
    ModelScale   = 1,            -- доп. множитель поверх TargetLength

    -- хват: всё считается автоматически; если надо подвинуть - крути это
    GripOffset = Vector3.new(0, 0, 0),   -- сдвиг в локальных осях пистолета (студы)
    GripRot    = Vector3.new(0, 0, 0),   -- доп. поворот в градусах X, Y, Z

    -- направление дула в локальных осях Handle. nil = определить автоматически по гильзам
    MuzzleDir  = nil,
    ShowMuzzleDebug = false,

    -- цвета пулек берутся из имён деталей модели (CartridgeCupRed, ...Green, ...Blue, ...Yellow).
    -- true = игнорировать модель и красить колпачки по таблице CHAMBER
    RecolorCaps = false,      -- красные шарики на дулах при экипировке (потом выключи)

    -- стрельба
    Gravity        = 40,
    SingleCooldown = 0.22,
    SalvoCooldown  = 0.65,
    SalvoSpread    = 1.8,        -- градусы разброса при залпе
    CassetteSwapTime = 0.6,      -- сек на смену кассеты (0 = мгновенно)
    MaxLife        = 7,
    FlareBurnTime  = 7,
    ScreenFlash    = 0.06,       -- подсветка экрана при выстреле (0 = выключить)
    UseGunDirection = false,     -- true: стреляет строго по оси дула, false: в прицел

    -- дым: 1 = полный, 0.5 = легче для слабых ПК
    SmokeQuality = 1,
    SmokeFile    = "PU4_smoke.png",

    -- звуки (лежат в корне репозитория)
    SoundBase  = BASE,
    SoundShots = { "PU4_shot1.mp3", "PU4_shot2.mp3", "PU4_shot3.mp3" },
    SoundSalvo = "PU4_salvo.mp3",
    -- короткий звук интерфейса (клик по собственному слоту)
    SoundUI    = "effect_03_short_pop.mp3",
    UIVolume   = 0.35,
    UIIgnition = "effect_01_ignition.mp3",
    UIModePop  = "effect_02_burst.mp3",
    UIWhoosh   = "effect_05_whoosh.mp3",
    AmbientWind = "effect_04_wind.mp3",
    FireVolume = 1.6,
    Sounds = {                   -- запасные, если файлы не скачались
        Fire  = "rbxasset://sounds/Rocket shot.wav",
        Boom  = "rbxasset://sounds/impact_explosion_03.mp3",
        Click = "rbxasset://sounds/switch.wav",
    },
}

local PRESETS = {
    PU1 = { name = "ПУ-1", layout = { {0, 0} }, salvo = false, spacing = 0 },
    PU2 = { name = "ПУ-2", layout = { {-0.5, 0}, {0.5, 0} }, salvo = true, spacing = 0.5 },
    PU4 = { name = "ПУ-4", layout = { {-0.5, 0.5}, {0.5, 0.5}, {-0.5, -0.5}, {0.5, -0.5} }, salvo = true, spacing = 0.488 },
}
local PRESET = PRESETS[CONFIG.Preset] or PRESETS.PU4

-- цвета пулек по каморам (как у настоящего ПУ-4). Порядок: сверху вниз, слева направо - глазами стрелка.
-- Если у тебя камеры перепутаны - поменяй цвета местами.
local CHAMBER = {
    { name = "КРАСНЫЙ", color = Color3.fromRGB(235, 40, 40) },
    { name = "ЗЕЛЁНЫЙ", color = Color3.fromRGB(45, 205, 85) },
    { name = "СИНИЙ",   color = Color3.fromRGB(55, 105, 255) },
    { name = "ЖЁЛТЫЙ",  color = Color3.fromRGB(255, 200, 35) },
}

local CARTRIDGES = {
    { id = "FLARE",   name = "СИГНАЛ", color = Color3.fromRGB(255, 80, 40),   size = 0.30, speed = 150 },
    { id = "THUNDER", name = "ГРОМ",   color = Color3.fromRGB(255, 240, 205), size = 0.26, speed = 210 },
    { id = "RUBBER",  name = "РЕЗИНА", color = Color3.fromRGB(70, 70, 75),    size = 0.24, speed = 280 },
}

---------------------------------------------------------------- SERVICES
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local TweenSvc   = game:GetService("TweenService")
local Debris     = game:GetService("Debris")

local lp     = Players.LocalPlayer
local camera = workspace.CurrentCamera
local genv   = (getgenv and getgenv()) or _G

---------------------------------------------------------------- CLEANUP (повторный запуск)
if genv.PU4_CLEANUP then pcall(genv.PU4_CLEANUP) end
local conns, objs = {}, {}
local function track(c) table.insert(conns, c) return c end
local function own(o) table.insert(objs, o) return o end
genv.PU4_CLEANUP = function()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for _, o in ipairs(objs) do pcall(function() o:Destroy() end) end
    pcall(function() RunService:UnbindFromRenderStep("PU4Recoil") end)
end

local projFolder = own(Instance.new("Folder"))
projFolder.Name = "PU4_Projectiles"
projFolder.Parent = workspace

---------------------------------------------------------------- ЗАГРУЗКА ФАЙЛОВ С GITHUB
local function fetchAsset(url, file)
    local getAsset = getcustomasset or getsynasset
    if not (writefile and getAsset) then return nil end
    local ok, data = pcall(function() return game:HttpGet(url, true) end)
    if ok and type(data) == "string" and #data > 200 and not data:find("^404") then
        pcall(writefile, file, data)
    elseif not (isfile and isfile(file)) then
        return nil
    end
    local ok2, id = pcall(getAsset, file)
    return ok2 and id or nil
end

-- звуки
local shotIds, salvoId = {}, nil
for _, f in ipairs(CONFIG.SoundShots) do
    local id = fetchAsset(CONFIG.SoundBase .. f, f)
    if id then table.insert(shotIds, id) end
end
salvoId = fetchAsset(CONFIG.SoundBase .. CONFIG.SoundSalvo, CONFIG.SoundSalvo)
local uiSoundId = fetchAsset(CONFIG.SoundBase .. CONFIG.SoundUI, CONFIG.SoundUI)
local uiIgnitionId = fetchAsset(CONFIG.SoundBase .. CONFIG.UIIgnition, CONFIG.UIIgnition)
local uiModePopId = fetchAsset(CONFIG.SoundBase .. CONFIG.UIModePop, CONFIG.UIModePop)
local uiWhooshId = fetchAsset(CONFIG.SoundBase .. CONFIG.UIWhoosh, CONFIG.UIWhoosh)
local ambientWindId = fetchAsset(CONFIG.SoundBase .. CONFIG.AmbientWind, CONFIG.AmbientWind)
if #shotIds == 0 then warn("[PU4] звуки не скачались, использую встроенные") end

local function fireSoundId(salvo)
    if salvo then return salvoId or CONFIG.Sounds.Fire end
    if #shotIds > 0 then return shotIds[math.random(#shotIds)] end
    return CONFIG.Sounds.Fire
end

-- текстура дыма (анимированный flipbook 4x4)
local SMOKE_TEX = fetchAsset(BASE .. CONFIG.SmokeFile, CONFIG.SmokeFile)
local SMOKE_FLIP = SMOKE_TEX ~= nil
if not SMOKE_TEX then
    SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"
    warn("[PU4] текстура дыма не скачалась, использую стандартную")
end

-- мягкое свечение (ореол вокруг пульки, раскалённые частицы)
local GLOW_TEX = fetchAsset(BASE .. "PU4_glow.png", "PU4_glow.png") or "rbxasset://textures/particles/sparkles_main.dds"

-- иконка для слота в инвентаре
local ICON_ID = fetchAsset(BASE .. "PU4_icon.png", "PU4_icon.png")

-- модель
local function loadModel()
    local getAsset = getcustomasset or getsynasset
    if not (writefile and getAsset) then return nil end
    local got = false
    for _, url in ipairs({ CONFIG.URL, CONFIG.URLFallback }) do
        local ok, data = pcall(function() return game:HttpGet(url, true) end)
        if ok and type(data) == "string" and #data > 100 and not data:find("^404") and data:sub(1, 8) == "<roblox!" then
            pcall(writefile, CONFIG.FileName, data)
            got = true
            break
        end
    end
    if not got and not (isfile and isfile(CONFIG.FileName)) then return nil end
    local ok2, res = pcall(function() return game:GetObjects(getAsset(CONFIG.FileName)) end)
    if ok2 and res and res[1] then return res end
    return nil
end

-- запасная модель, если файл не скачался
local function fallbackModel()
    local m = Instance.new("Model")
    m.Name = "PU4_Fallback"
    local k = 0.012
    local function P(name, sx, sy, sz, x, y, z, color, shape)
        local p = Instance.new("Part")
        p.Name = name
        p.Size = Vector3.new(sx, sy, sz) * k
        p.CFrame = CFrame.new(x * k, y * k, -(z - 65) * k)
        p.Color = color
        p.Material = Enum.Material.SmoothPlastic
        if shape then p.Shape = shape end
        p.Parent = m
        return p
    end
    local black = Color3.fromRGB(24, 24, 26)
    P("Grip", 32, 78, 31, 0, 39, 15.5, black)
    P("Receiver", 40, 52, 80, 0, 94, 40, black)
    P("Guard", 8, 3, 70, 0, 30, 80, black)
    local i = 0
    for _, gx in ipairs({ -9.75, 9.75 }) do
        for _, gy in ipairs({ 85.75, 105.25 }) do
            i += 1
            local c = P("CartridgeSleeve" .. i, 56, 19.5, 19.5, gx, gy, 102, Color3.fromRGB(238, 234, 222), Enum.PartType.Cylinder)
            c.CFrame = c.CFrame * CFrame.Angles(0, math.rad(90), 0)
        end
    end
    return { m }
end

local sourceList = loadModel()
if not sourceList then
    warn("[PU4] не удалось загрузить pu4.rbxm - использую запасную модель")
    sourceList = fallbackModel()
end

---------------------------------------------------------------- СБОРКА TOOL
local function allParts(root)
    local t = {}
    if root:IsA("BasePart") then table.insert(t, root) end
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("BasePart") then table.insert(t, d) end
    end
    return t
end

local gunRig = { trig = {} }   -- подвижные детали пушки (спуск)

local function buildTool()
    gunRig.trig = {}
    -- 1. собрать всё в одну Model
    local model
    if #sourceList == 1 and sourceList[1]:IsA("Tool") then
        local tl = sourceList[1]:Clone()
        tl.Name = PRESET.name
        return tl, true
    elseif #sourceList == 1 and sourceList[1]:IsA("Model") then
        model = sourceList[1]:Clone()
    else
        model = Instance.new("Model")
        for _, o in ipairs(sourceList) do o:Clone().Parent = model end
    end
    -- если внутри одна обёртка Folder/Model - всё равно работаем с общей Model

    -- 2. масштаб под руку
    local size = model:GetExtentsSize()
    local maxDim = math.max(size.X, size.Y, size.Z)
    if maxDim > 0 then
        local factor = CONFIG.TargetLength / maxDim * CONFIG.ModelScale
        pcall(function() model:ScaleTo(model:GetScale() * factor) end)
    end

    local parts = allParts(model)
    if #parts == 0 then return nil end

    -- 3. Handle: самая большая часть
    local handle, best = nil, -1
    for _, p in ipairs(parts) do
        local v = p.Size.X * p.Size.Y * p.Size.Z
        if v > best then best, handle = v, p end
    end

    for _, p in ipairs(parts) do
        p.Anchored = false
        p.CanCollide = false
        p.CanTouch = false
        p.CanQuery = false
        p.CastShadow = false
        if p ~= handle then
            p.Massless = true
            local nm = p.Name:lower()
            if nm:find("trigger") and not nm:find("guard") then
                -- спуск крепим обычным Weld, чтобы его можно было двигать
                local w = Instance.new("Weld")
                w.Part0 = handle
                w.Part1 = p
                w.C0 = handle.CFrame:ToObjectSpace(p.CFrame)
                w.C1 = CFrame.identity
                w.Parent = p
                table.insert(gunRig.trig, { weld = w, base = w.C0 })
            else
                local w = Instance.new("WeldConstraint")
                w.Part0 = handle
                w.Part1 = p
                w.Parent = p
            end
        end
    end

    local tool = Instance.new("Tool")
    tool.Name = PRESET.name
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.ToolTip = PRESET.name
    handle.Name = "Handle"
    handle.Parent = tool
    model.Parent = tool
    return tool, false
end

---------------------------------------------------------------- АНАЛИЗ МОДЕЛИ (дула, ось, хват)
local function cornersLocal(part, handle)
    local out, hs, s = {}, handle.CFrame, part.Size / 2
    for sx = -1, 1, 2 do
        for sy = -1, 1, 2 do
            for sz = -1, 1, 2 do
                out[#out + 1] = hs:PointToObjectSpace((part.CFrame * CFrame.new(sx * s.X, sy * s.Y, sz * s.Z)).Position)
            end
        end
    end
    return out
end

local function snapAxis(v)
    local ax, ay, az = math.abs(v.X), math.abs(v.Y), math.abs(v.Z)
    if ax >= ay and ax >= az then return Vector3.new(v.X >= 0 and 1 or -1, 0, 0) end
    if ay >= az then return Vector3.new(0, v.Y >= 0 and 1 or -1, 0) end
    return Vector3.new(0, 0, v.Z >= 0 and 1 or -1)
end

local function analyze(tool, handle)
    local parts = allParts(tool)
    local sleeves, gripPart, gripVol = {}, nil, -1
    local mn, mx = Vector3.one * math.huge, Vector3.one * -math.huge
    for _, p in ipairs(parts) do
        local n = p.Name:lower()
        if n:find("cartridgesleeve") then
            table.insert(sleeves, p)
        elseif n:find("^grip") and not n:find("serr") and not n:find("heel") then
            local v = p.Size.X * p.Size.Y * p.Size.Z
            if v > gripVol then gripVol, gripPart = v, p end
        end
        for _, c in ipairs(cornersLocal(p, handle)) do
            mn = Vector3.new(math.min(mn.X, c.X), math.min(mn.Y, c.Y), math.min(mn.Z, c.Z))
            mx = Vector3.new(math.max(mx.X, c.X), math.max(mx.Y, c.Y), math.max(mx.Z, c.Z))
        end
    end
    local center = (mn + mx) / 2

    local function localPos(p) return handle.CFrame:PointToObjectSpace(p.Position) end
    local sleeveCenter
    if #sleeves > 0 then
        sleeveCenter = Vector3.zero
        for _, s in ipairs(sleeves) do sleeveCenter += localPos(s) end
        sleeveCenter /= #sleeves
    end

    -- направление дула
    local dir = CONFIG.MuzzleDir and CONFIG.MuzzleDir.Unit or nil
    if not dir and sleeves[1] then
        local s = sleeves[1]
        local sz = s.Size
        local axisW
        if sz.X >= sz.Y and sz.X >= sz.Z then axisW = s.CFrame.RightVector
        elseif sz.Y >= sz.Z then axisW = s.CFrame.UpVector
        else axisW = s.CFrame.LookVector end
        local a = handle.CFrame:VectorToObjectSpace(axisW)
        if a:Dot(sleeveCenter - center) < 0 then a = -a end
        dir = snapAxis(a)
    end
    dir = dir or Vector3.new(0, 0, -1)

    -- верх модели
    local up
    local gripCenter
    if gripPart then gripCenter = localPos(gripPart) end
    if gripCenter and sleeveCenter then
        local u = sleeveCenter - gripCenter
        u = u - dir * u:Dot(dir)
        if u.Magnitude > 1e-3 then up = snapAxis(u) end
    end
    if not up then up = (math.abs(dir.Y) > 0.9) and Vector3.zAxis or Vector3.yAxis end
    up = (up - dir * up:Dot(dir)).Unit
    local right = up:Cross(-dir)           -- ось X базиса (Z = -dir)

    -- дула
    local muzzles = {}
    local count = #PRESET.layout
    if #sleeves >= count then
        local tol = math.min(sleeves[1].Size.X, sleeves[1].Size.Y, sleeves[1].Size.Z)
        local keyed = {}
        for _, sl in ipairs(sleeves) do
            local pl = localPos(sl)
            table.insert(keyed, { part = sl, row = math.floor(pl:Dot(up) / tol + 0.5), col = pl:Dot(right) })
        end
        table.sort(keyed, function(a, b)
            if a.row ~= b.row then return a.row > b.row end
            return a.col < b.col
        end)
        sleeves = {}
        for _, k in ipairs(keyed) do table.insert(sleeves, k.part) end
        for i = 1, count do
            local s = sleeves[i]
            local frontF = -math.huge
            for _, c in ipairs(cornersLocal(s, handle)) do frontF = math.max(frontF, c:Dot(dir)) end
            local cl = localPos(s)
            local perp = cl - dir * cl:Dot(dir)
            muzzles[i] = perp + dir * (frontF + 0.01)
        end
    else
        -- запасной вариант: сетка по габаритам модели
        local maxF, minR, maxR, maxU = -math.huge, math.huge, -math.huge, -math.huge
        for _, p in ipairs(parts) do
            for _, c in ipairs(cornersLocal(p, handle)) do
                maxF = math.max(maxF, c:Dot(dir))
                minR = math.min(minR, c:Dot(right))
                maxR = math.max(maxR, c:Dot(right))
                maxU = math.max(maxU, c:Dot(up))
            end
        end
        local width = maxR - minR
        local r0 = (minR + maxR) / 2
        local u0 = maxU - width * 0.593
        local spacing = width * PRESET.spacing
        for i, g in ipairs(PRESET.layout) do
            muzzles[i] = dir * (maxF + 0.01) + right * (r0 + g[1] * spacing) + up * (u0 + g[2] * spacing)
        end
    end

    -- точка хвата (на рукоятке, чуть выше её середины)
    local hold
    if gripPart then
        local minU, maxU = math.huge, -math.huge
        for _, c in ipairs(cornersLocal(gripPart, handle)) do
            minU = math.min(minU, c:Dot(up))
            maxU = math.max(maxU, c:Dot(up))
        end
        hold = gripCenter + up * ((maxU - minU) * 0.22)
    else
        local minU, maxU, minF, maxF = math.huge, -math.huge, math.huge, -math.huge
        for _, p in ipairs(parts) do
            for _, c in ipairs(cornersLocal(p, handle)) do
                minU = math.min(minU, c:Dot(up)); maxU = math.max(maxU, c:Dot(up))
                minF = math.min(minF, c:Dot(dir)); maxF = math.max(maxF, c:Dot(dir))
            end
        end
        local perp = center - dir * center:Dot(dir) - up * center:Dot(up)
        hold = perp + up * (minU + 0.38 * (maxU - minU)) + dir * (minF + 0.30 * (maxF - minF))
    end

    -- колпачки-пульки (по каморам), чтобы красить и прятать после выстрела
    local caps = {}
    local mperp = {}
    for i, m in ipairs(muzzles) do caps[i] = {}; mperp[i] = m - dir * m:Dot(dir) end
    for _, p in ipairs(parts) do
        local n = p.Name:lower()
        local kind = (n:find("cartridgecup") and "cup") or (n:find("cartridgering") and "ring")
            or (n:find("cartridgedimple") and "dimple") or nil
        if kind and #muzzles > 0 then
            local pl = localPos(p)
            local pp = pl - dir * pl:Dot(dir)
            local bi, bd = 1, math.huge
            for i = 1, #muzzles do
                local d = (pp - mperp[i]).Magnitude
                if d < bd then bd, bi = d, i end
            end
            local ctok = (n:find("yellow") and "yellow") or (n:find("green") and "green")
                or (n:find("blue") and "blue") or (n:find("red") and "red") or nil
            table.insert(caps[bi], { part = p, kind = kind, tok = ctok })
        end
    end

    local rot = CFrame.fromMatrix(Vector3.zero, right, up, -dir)
    return {
        dir = dir, up = up, right = right, muzzles = muzzles, hold = hold, rot = rot, caps = caps,
    }
end

---------------------------------------------------------------- ЭФФЕКТЫ: ХЕЛПЕРЫ
local Q = math.max(CONFIG.SmokeQuality, 0.1)
local function cnt(n) return math.max(1, math.floor(n * Q + 0.5)) end

local function kp(t, v, e) return NumberSequenceKeypoint.new(t, v, e or 0) end
local WHITE = Color3.new(1, 1, 1)

-- lookAt без проблем, когда направление строго вверх/вниз
local function lookCF(pos, dir)
    local up = (math.abs(dir.Unit.Y) > 0.99) and Vector3.xAxis or Vector3.yAxis
    return CFrame.lookAt(pos, pos + dir, up)
end

local function newBall(pos, size, color, mat)
    local p = Instance.new("Part")
    p.Shape = Enum.PartType.Ball
    p.Size = Vector3.new(size, size, size)
    p.Material = mat or Enum.Material.Neon
    p.Color = color
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.CastShadow = false
    p.CFrame = CFrame.new(pos)
    p.Parent = projFolder
    return p
end

local function anchorAt(cf)
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.CastShadow = false
    p.Transparency = 1
    p.Size = Vector3.new(0.2, 0.2, 0.2)
    p.CFrame = cf
    p.Parent = projFolder
    return p
end

local function playSound(id, parent, vol, pitch)
    if not id or id == "" then return end
    local s = Instance.new("Sound")
    s.SoundId = id
    s.Volume = vol or 1
    s.PlaybackSpeed = pitch or 1
    s.RollOffMaxDistance = 240
    s.Parent = parent
    s:Play()
    Debris:AddItem(s, 8)
    return s
end

local ambientWindSound
local function startAmbientWind(parent)
    if not ambientWindId or ambientWindSound then return end
    ambientWindSound = Instance.new("Sound")
    ambientWindSound.Name = "PU4_AmbientWind"
    ambientWindSound.SoundId = ambientWindId
    ambientWindSound.Volume = 0.18
    ambientWindSound.Looped = true
    ambientWindSound.Parent = parent or workspace
    ambientWindSound:Play()
    own(ambientWindSound)
end
local function stopAmbientWind()
    if ambientWindSound then
        ambientWindSound:Stop()
        ambientWindSound:Destroy()
        ambientWindSound = nil
    end
end

-- реалистичный дым: анимированная текстура, растёт, закручивается, тормозит, поднимается, тает
local GRAY0, GRAY1 = Color3.fromRGB(236, 235, 232), Color3.fromRGB(128, 130, 136)
local function smoke(parent, o)
    local e = Instance.new("ParticleEmitter")
    e.Name = "PU4Smoke"
    e.Texture = SMOKE_TEX
    local life = o.life or { 1.5, 2.4 }
    if SMOKE_FLIP then
        e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
        e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
        e.FlipbookFramerate = NumberRange.new(14 / life[2], 16 / life[1])
    end
    local s0, s1 = o.s0 or 0.6, o.s1 or 3
    e.Size = NumberSequence.new({ kp(0, s0, s0 * 0.35), kp(0.3, s0 + (s1 - s0) * 0.7, s1 * 0.12), kp(1, s1, s1 * 0.18) })
    e.Transparency = NumberSequence.new({ kp(0, 1), kp(0.07, o.a0 or 0.35), kp(0.5, o.a1 or 0.62), kp(1, 1) })
    e.Color = ColorSequence.new(o.c0 or GRAY0, o.c1 or GRAY1)
    e.Lifetime = NumberRange.new(life[1], life[2])
    local sp = o.speed or { 4, 9 }
    e.Speed = NumberRange.new(sp[1], sp[2])
    e.SpreadAngle = Vector2.new(o.spread or 25, o.spread or 25)
    e.Drag = o.drag or 2
    e.Acceleration = o.accel or Vector3.new(0, 1.2, 0)
    e.Rotation = NumberRange.new(0, 360)
    e.RotSpeed = NumberRange.new(-(o.rot or 35), o.rot or 35)
    e.LightInfluence = 0.8
    e.LightEmission = 0
    e.Orientation = Enum.ParticleOrientation.FacingCamera
    e.EmissionDirection = o.dir or Enum.NormalId.Front
    e.Rate = o.rate or 0
    e.Enabled = true
    e.Parent = parent
    return e
end

local function sparks(parent, n, o)
    o = o or {}
    local e = Instance.new("ParticleEmitter")
    e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    e.Color = ColorSequence.new(o.c0 or Color3.fromRGB(255, 235, 170), o.c1 or Color3.fromRGB(255, 110, 30))
    e.Size = NumberSequence.new({ kp(0, o.size or 0.22), kp(1, 0) })
    e.Transparency = NumberSequence.new({ kp(0, 0), kp(0.7, 0.2), kp(1, 1) })
    e.Lifetime = NumberRange.new(o.l0 or 0.25, o.l1 or 0.6)
    e.Speed = NumberRange.new(o.s0 or 25, o.s1 or 65)
    e.SpreadAngle = Vector2.new(o.spread or 22, o.spread or 22)
    e.Drag = 1.5
    e.Acceleration = Vector3.new(0, -45, 0)
    e.LightEmission = 1
    e.LightInfluence = 0
    e.Rate = 0
    e.Enabled = true
    e.EmissionDirection = o.dir or Enum.NormalId.Front
    e.Parent = parent
    e:Emit(cnt(n))
    return e
end

local function fireBurst(parent, n, sizeMul, col)
    local e = Instance.new("ParticleEmitter")
    e.Texture = "rbxasset://textures/particles/fire_main.dds"
    e.Color = ColorSequence.new(Color3.fromRGB(255, 240, 190):Lerp(col, 0.25), Color3.fromRGB(255, 100, 25):Lerp(col, 0.5))
    e.Size = NumberSequence.new({ kp(0, 0.5 * sizeMul), kp(0.4, 1.5 * sizeMul), kp(1, 0.6 * sizeMul) })
    e.Transparency = NumberSequence.new({ kp(0, 0.1), kp(0.6, 0.4), kp(1, 1) })
    e.Lifetime = NumberRange.new(0.1, 0.22)
    e.Speed = NumberRange.new(14, 40)
    e.SpreadAngle = Vector2.new(14, 14)
    e.Drag = 4
    e.LightEmission = 1
    e.LightInfluence = 0
    e.Rate = 0
    e.Rotation = NumberRange.new(0, 360)
    e.EmissionDirection = Enum.NormalId.Front
    e.Enabled = true
    e.Parent = parent
    e:Emit(cnt(n))
    return e
end

local function addTrail(part, o)
    local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
    a0.Position = Vector3.new(0, o.w / 2, 0)
    a1.Position = Vector3.new(0, -o.w / 2, 0)
    a0.Parent, a1.Parent = part, part
    local t = Instance.new("Trail")
    t.Attachment0, t.Attachment1 = a0, a1
    t.Lifetime = o.life
    t.MinLength = 0.04
    t.FaceCamera = true
    t.Color = o.cs or ColorSequence.new(o.c0, o.c1 or o.c0)
    t.Transparency = NumberSequence.new({ kp(0, o.t0 or 0.2), kp(1, 1) })
    t.WidthScale = NumberSequence.new({ kp(0, 1), kp(1, o.grow or 1) })
    t.LightEmission = o.emission or 0
    t.LightInfluence = o.influence or 0
    t.Parent = part
    return t
end


-- раскалённые частицы пиротехники: яркое цветное ядро, остывают до тёмного цвета и падают вниз
local function emberEmitter(parent, col, o)
    o = o or {}
    local dark = col:Lerp(Color3.new(0, 0, 0), 0.6)
    local e = Instance.new("ParticleEmitter")
    e.Texture = GLOW_TEX
    e.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, col:Lerp(WHITE, 0.5)),
        ColorSequenceKeypoint.new(0.3, col),
        ColorSequenceKeypoint.new(1, dark),
    })
    e.Size = NumberSequence.new({ kp(0, o.size or 0.34, 0.14), kp(0.5, (o.size or 0.34) * 0.6), kp(1, 0.03) })
    e.Transparency = NumberSequence.new({ kp(0, 0), kp(0.6, 0.2), kp(1, 1) })
    e.Lifetime = NumberRange.new(o.l0 or 0.5, o.l1 or 1.1)
    e.Speed = NumberRange.new(o.s0 or 1, o.s1 or 6)
    e.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
    e.Drag = o.drag or 1.2
    e.Acceleration = o.accel or Vector3.new(0, -28, 0)
    e.LightEmission = 1
    e.LightInfluence = 0
    e.Rate = o.rate or 0
    e.EmissionDirection = o.dir or Enum.NormalId.Front
    e.Enabled = true
    e.Parent = parent
    return e
end

-- язык цветного пламени за пулькой
local function flameEmitter(parent, col, rate)
    local e = Instance.new("ParticleEmitter")
    e.Texture = "rbxasset://textures/particles/fire_main.dds"
    e.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, col:Lerp(WHITE, 0.55)),
        ColorSequenceKeypoint.new(0.35, col),
        ColorSequenceKeypoint.new(1, col:Lerp(Color3.new(0, 0, 0), 0.5)),
    })
    e.Size = NumberSequence.new({ kp(0, 0.7, 0.2), kp(0.4, 0.55), kp(1, 0.1) })
    e.Transparency = NumberSequence.new({ kp(0, 0.1), kp(0.6, 0.45), kp(1, 1) })
    e.Lifetime = NumberRange.new(0.16, 0.3)
    e.Speed = NumberRange.new(0.5, 2.5)
    e.SpreadAngle = Vector2.new(30, 30)
    e.Drag = 2
    e.Rotation = NumberRange.new(0, 360)
    e.LightEmission = 1
    e.LightInfluence = 0
    e.Rate = rate
    e.Enabled = true
    e.Parent = parent
    return e
end

-- мягкое свечение, приклеенное к пульке (даёт эффект "светящейся звезды")
local function glowEmitter(parent, col, size, rate)
    local e = Instance.new("ParticleEmitter")
    e.Texture = GLOW_TEX
    e.Color = ColorSequence.new(col)
    e.Size = NumberSequence.new(size)
    e.Transparency = NumberSequence.new({ kp(0, 0.4), kp(1, 1) })
    e.Lifetime = NumberRange.new(0.06, 0.1)
    e.Speed = NumberRange.new(0, 0)
    e.Rate = rate
    e.LockedToPart = true
    e.LightEmission = 1
    e.LightInfluence = 0
    e.Enabled = true
    e.Parent = parent
    return e
end

---------------------------------------------------------------- ВСПЫШКА НА ЭКРАНЕ (подсветка от выстрела)
local flashFx = own(Instance.new("ColorCorrectionEffect"))
flashFx.Name = "PU4_Flash"
flashFx.Brightness = 0
flashFx.Parent = game:GetService("Lighting")
local flashTween
local function screenFlash(col, power)
    if CONFIG.ScreenFlash <= 0 then return end
    flashFx.TintColor = WHITE:Lerp(col, 0.22)
    flashFx.Brightness = CONFIG.ScreenFlash * power
    if flashTween then flashTween:Cancel() end
    flashTween = TweenSvc:Create(flashFx, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Brightness = 0, TintColor = WHITE })
    flashTween:Play()
end

---------------------------------------------------------------- ВЫСТРЕЛ: ВСПЫШКА, ПОРОХОВОЙ ДЫМ
local function muzzleBlast(pos, dirW, salvo, col)
    local anchor = anchorAt(lookCF(pos, dirW))
    local hot = col:Lerp(WHITE, 0.55)

    -- вспышка: порох + цвет патрона
    local b = newBall(pos, 0.55, Color3.fromRGB(255, 228, 170):Lerp(col, 0.35))
    local lcol = Color3.fromRGB(255, 195, 120):Lerp(col, 0.45)
    local l = Instance.new("PointLight")
    l.Brightness, l.Range, l.Color, l.Shadows = 14, 26, lcol, false
    l.Parent = b
    -- отдельный источник света на невидимой детали: держится дольше вспышки
    local l2 = Instance.new("PointLight")
    l2.Brightness, l2.Range, l2.Color, l2.Shadows = 7, 30, lcol, false
    l2.Parent = anchor
    TweenSvc:Create(b, TweenInfo.new(0.09), { Transparency = 1, Size = Vector3.new(1.2, 1.2, 1.2) }):Play()
    TweenSvc:Create(l, TweenInfo.new(0.16), { Brightness = 0 }):Play()
    TweenSvc:Create(l2, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Brightness = 0 }):Play()
    Debris:AddItem(b, 1)
    screenFlash(col, salvo and 1.6 or 1)

    fireBurst(anchor, 5, 0.8, col)
    sparks(anchor, salvo and 6 or 9, { c0 = hot, c1 = col })

    -- пороховой дым вперёд: быстро летит и резко тормозит, раздувается
    smoke(anchor, { life = { 1.6, 2.8 }, speed = { 14, 28 }, spread = 16, drag = 5.5, s0 = 0.5, s1 = 3.4,
        a0 = 0.3, a1 = 0.6, accel = Vector3.new(0, 1.0, 0) }):Emit(cnt(salvo and 4 or 6))
    -- облако у дула (медленное, широкое)
    smoke(anchor, { life = { 1.8, 3.0 }, speed = { 1.5, 5 }, spread = 75, drag = 1.2, s0 = 0.4, s1 = 2.6,
        a0 = 0.4, a1 = 0.7, accel = Vector3.new(0, 0.9, 0), rot = 25 }):Emit(cnt(salvo and 3 or 4))
    Debris:AddItem(anchor, 6)
end

---------------------------------------------------------------- ПРОЕКТИЛЫ
local active, flares = {}, {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function groundPuff(pos, normal, size, count, dark)
    local a = anchorAt(lookCF(pos, normal))
    local c0 = dark and Color3.fromRGB(190, 176, 160) or GRAY0
    local c1 = dark and Color3.fromRGB(110, 102, 94) or GRAY1
    smoke(a, { life = { 1.4, 2.6 }, speed = { 6, 16 }, spread = 70, drag = 4.5, s0 = size * 0.5, s1 = size * 2.2,
        a0 = 0.35, a1 = 0.65, c0 = c0, c1 = c1, accel = Vector3.new(0, 0.7, 0) }):Emit(cnt(count))
    Debris:AddItem(a, 5)
    return a
end

local function groundGlow(pos, normal, col, radius, startT, life)
    local g = Instance.new("Part")
    g.Shape = Enum.PartType.Cylinder
    g.Material = Enum.Material.Neon
    g.Color = col
    g.Anchored, g.CanCollide, g.CanTouch, g.CanQuery, g.CastShadow = true, false, false, false, false
    g.Size = Vector3.new(0.04, radius * 2, radius * 2)
    g.Transparency = startT
    g.CFrame = lookCF(pos + normal * 0.04, normal) * CFrame.Angles(0, math.pi / 2, 0)
    g.Parent = projFolder
    TweenSvc:Create(g, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
    Debris:AddItem(g, life + 0.2)
    return g
end

local function impact(p, res)
    local pos, normal = res.Position, res.Normal
    local cart, part, col, halo = p.cart, p.part, p.col, p.halo
    local hot = col:Lerp(WHITE, 0.6)

    if cart.id == "FLARE" then
        part.CFrame = CFrame.new(pos + normal * 0.08)
        part.Size = Vector3.new(0.34, 0.34, 0.34)
        for _, d in ipairs(part:GetChildren()) do
            if d:IsA("Trail") or d:IsA("ParticleEmitter") then d.Enabled = false end
        end
        local l = part:FindFirstChildOfClass("PointLight")
        if l then l.Brightness = 4.5; l.Range = 26 end
        if halo then
            halo.CFrame = part.CFrame
            halo.Size = Vector3.new(1.4, 1.4, 1.4)
            halo.Transparency = 0.78
        end
        emberEmitter(part, col, { s0 = 6, s1 = 20, spread = 80, size = 0.36, l0 = 0.5, l1 = 1.3, dir = Enum.NormalId.Top }):Emit(cnt(46))
        glowEmitter(part, col, 7, 0):Emit(1)
        groundPuff(pos, normal, 1.6, 6, true)
        groundGlow(pos, normal, col, 3.4, 0.74, CONFIG.FlareBurnTime + 1)

        -- горящий фальшфейер: цветное пламя + столб дыма, который сносит ветром
        local wind = Vector3.new((math.random() - 0.5) * 2.2, 0, (math.random() - 0.5) * 2.2)
        local fire = Instance.new("ParticleEmitter")
        fire.Texture = "rbxasset://textures/particles/fire_main.dds"
        fire.Color = ColorSequence.new(hot, col)
        fire.Size = NumberSequence.new({ kp(0, 0.5, 0.15), kp(0.5, 0.9), kp(1, 0.1) })
        fire.Transparency = NumberSequence.new({ kp(0, 0.1), kp(0.7, 0.4), kp(1, 1) })
        fire.Lifetime = NumberRange.new(0.25, 0.5)
        fire.Speed = NumberRange.new(2, 5)
        fire.SpreadAngle = Vector2.new(12, 12)
        fire.Acceleration = Vector3.new(wind.X * 0.4, 6, wind.Z * 0.4)
        fire.Rate = 38 * Q
        fire.LightEmission = 1
        fire.LightInfluence = 0
        fire.Rotation = NumberRange.new(0, 360)
        fire.EmissionDirection = Enum.NormalId.Top
        fire.Parent = part
        local col2 = smoke(part, { life = { 4, 6.5 }, speed = { 2, 4 }, spread = 14, drag = 0.9, s0 = 0.9, s1 = 8,
            a0 = 0.35, a1 = 0.6, accel = Vector3.new(wind.X, 2.4, wind.Z), rot = 18, rate = 11 * Q,
            c0 = GRAY0:Lerp(col, 0.22), c1 = GRAY1:Lerp(col, 0.12), dir = Enum.NormalId.Top })
        local embers = emberEmitter(part, col, { rate = 14 * Q, s0 = 2, s1 = 7, spread = 40, dir = Enum.NormalId.Top, accel = Vector3.new(wind.X, -6, wind.Z) })
        glowEmitter(part, col, 3.2, 20)
        table.insert(flares, { light = l, base = 4.5, seed = math.random() * 100 })
        playSound(CONFIG.Sounds.Click, part, 0.5, 1.5)
        task.delay(CONFIG.FlareBurnTime, function()
            if not part.Parent then return end
            fire.Enabled = false
            embers.Enabled = false
            TweenSvc:Create(col2, TweenInfo.new(2.5), { Rate = 0 }):Play()
            if l then TweenSvc:Create(l, TweenInfo.new(0.8), { Brightness = 0 }):Play() end
            TweenSvc:Create(part, TweenInfo.new(0.8), { Transparency = 1 }):Play()
            if halo then TweenSvc:Create(halo, TweenInfo.new(0.8), { Transparency = 1 }):Play() end
        end)
        Debris:AddItem(part, CONFIG.FlareBurnTime + 8)
        if halo then Debris:AddItem(halo, CONFIG.FlareBurnTime + 2) end

    elseif cart.id == "THUNDER" then
        if halo then halo:Destroy() end
        part.CFrame = CFrame.new(pos + normal * 0.2)
        part.Size = Vector3.new(0.7, 0.7, 0.7)
        part.Color = hot
        for _, d in ipairs(part:GetChildren()) do
            if d:IsA("Trail") or d:IsA("ParticleEmitter") then d.Enabled = false end
        end
        local l = part:FindFirstChildOfClass("PointLight")
        if l then l.Brightness = 14; l.Range = 44 end
        TweenSvc:Create(part, TweenInfo.new(0.2), { Size = Vector3.new(10, 10, 10), Transparency = 1 }):Play()
        if l then TweenSvc:Create(l, TweenInfo.new(0.4), { Brightness = 0 }):Play() end

        -- ударная волна
        local ring = Instance.new("Part")
        ring.Shape = Enum.PartType.Cylinder
        ring.Material = Enum.Material.Neon
        ring.Color = hot
        ring.Anchored, ring.CanCollide, ring.CanTouch, ring.CanQuery, ring.CastShadow = true, false, false, false, false
        ring.Size = Vector3.new(0.08, 1, 1)
        ring.Transparency = 0.35
        ring.CFrame = lookCF(pos + normal * 0.1, normal) * CFrame.Angles(0, math.pi / 2, 0)
        ring.Parent = projFolder
        TweenSvc:Create(ring, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Size = Vector3.new(0.08, 20, 20), Transparency = 1 }):Play()
        Debris:AddItem(ring, 1)
        groundGlow(pos, normal, col, 7, 0.45, 0.6)

        emberEmitter(part, col, { s0 = 30, s1 = 90, spread = 180, size = 0.34, l0 = 0.4, l1 = 1.0, dir = Enum.NormalId.Top }):Emit(cnt(60))
        -- огромное облако порохового дыма
        smoke(part, { life = { 2.4, 4.2 }, speed = { 14, 38 }, spread = 85, drag = 5, s0 = 1.6, s1 = 11,
            a0 = 0.3, a1 = 0.6, accel = Vector3.new(0, 1.3, 0), rot = 28, dir = Enum.NormalId.Top,
            c0 = GRAY0:Lerp(col, 0.1) }):Emit(cnt(20))
        groundPuff(pos, normal, 3, 12, true)
        playSound(CONFIG.Sounds.Boom, part, 1.8, 1.2)
        Debris:AddItem(part, 7)

    else -- RUBBER
        part.CFrame = CFrame.new(pos)
        part.Transparency = 1
        for _, d in ipairs(part:GetChildren()) do
            if d:IsA("Trail") or d:IsA("ParticleEmitter") then d.Enabled = false end
        end
        sparks(part, 7, { spread = 70, c0 = hot, c1 = col, dir = Enum.NormalId.Top })
        groundPuff(pos, normal, 1.1, 5, true)
        groundGlow(pos, normal, col, 1.3, 0.5, 0.6)
        playSound(CONFIG.Sounds.Click, part, 0.5, 0.8)
        Debris:AddItem(part, 5)
    end
end

local function spawnProjectile(pos, dir, cart, col)
    local isRubber = cart.id == "RUBBER"
    local hot = col:Lerp(WHITE, 0.6)
    local part = newBall(pos, cart.size, col, isRubber and Enum.Material.SmoothPlastic or Enum.Material.Neon)
    local halo   -- ореол теперь делает мягкое свечение (glowEmitter), отдельная деталь не нужна

    if not isRubber then
        local l = Instance.new("PointLight")
        l.Color = col
        l.Brightness = 4
        l.Range = 18
        l.Shadows = false
        l.Parent = part
    end

    if cart.id == "FLARE" then
        local dark = col:Lerp(Color3.new(0, 0, 0), 0.55)
        -- настоящая сигнальная звезда: насыщенный цвет, короткий хвост пламени, раскалённая сердцевина
        addTrail(part, { life = 0.32, w = cart.size * 1.6, t0 = 0, emission = 1, grow = 0.08,
            cs = ColorSequence.new({ ColorSequenceKeypoint.new(0, hot), ColorSequenceKeypoint.new(0.3, col),
                ColorSequenceKeypoint.new(1, dark) }) })
        addTrail(part, { life = 0.12, w = cart.size * 0.7, c0 = WHITE, c1 = hot, t0 = 0, emission = 1, grow = 0.15 })
        -- лёгкий цветной дымок позади
        addTrail(part, { life = 1.3, w = 0.3, c0 = GRAY0:Lerp(col, 0.3), c1 = GRAY1:Lerp(col, 0.2),
            t0 = 0.55, grow = 6, influence = 0.6 })
        glowEmitter(part, col, 2.6, 40)                      -- свечение вокруг
        glowEmitter(part, hot, 0.9, 40)                      -- горячее ядро
        flameEmitter(part, col, 90 * Q)                      -- язык пламени
        emberEmitter(part, col, { rate = 150 * Q })          -- сыплющиеся цветные частицы
        smoke(part, { life = { 1.0, 1.8 }, speed = { 0.3, 1.2 }, spread = 180, drag = 1.6, s0 = 0.4, s1 = 2.0,
            a0 = 0.6, a1 = 0.8, accel = Vector3.new(0, 0.9, 0), rot = 40, rate = 55 * Q,
            c0 = GRAY0:Lerp(col, 0.3), c1 = GRAY1:Lerp(col, 0.18) })
    elseif cart.id == "THUNDER" then
        addTrail(part, { life = 0.2, w = cart.size * 1.2, c0 = hot, c1 = col, t0 = 0.05, emission = 1, grow = 0.1 })
        addTrail(part, { life = 0.7, w = 0.2, c0 = GRAY0, c1 = GRAY1, t0 = 0.6, grow = 4, influence = 0.6 })
        glowEmitter(part, hot, 2.0, 40)
        emberEmitter(part, col, { rate = 70 * Q, size = 0.26 })
    else
        addTrail(part, { life = 0.35, w = 0.1, c0 = GRAY0:Lerp(col, 0.2), c1 = GRAY1, t0 = 0.75, grow = 3, influence = 0.6 })
    end

    table.insert(active, { bounces = 0, part = part, halo = halo, col = col, pos = pos, vel = dir * cart.speed, t = 0, cart = cart })
end

-- отскок и катание: звезда бьётся о поверхность, катится и догорает; резина рикошетит
local function bounceFx(p, res, speed)
    local a = anchorAt(lookCF(res.Position, res.Normal))
    emberEmitter(a, p.col, { s0 = 4, s1 = 13, spread = 60, size = 0.26, l0 = 0.3, l1 = 0.8,
        dir = Enum.NormalId.Front }):Emit(cnt(math.clamp(speed / 6, 3, 14)))
    smoke(a, { life = { 0.8, 1.6 }, speed = { 1, 4 }, spread = 70, drag = 3, s0 = 0.3, s1 = 1.3,
        a0 = 0.5, a1 = 0.75, accel = Vector3.new(0, 0.8, 0) }):Emit(cnt(2))
    playSound(CONFIG.Sounds.Click, a, math.clamp(speed / 90, 0.08, 0.55), 0.8 + math.random() * 0.4)
    Debris:AddItem(a, 3)
end

local function bounce(p, res)
    local n = res.Normal
    local v = p.vel
    local vn = v:Dot(n)
    local speed = v.Magnitude
    local rubber = p.cart.id == "RUBBER"
    local tang = v - n * vn
    local nv = tang * (rubber and 0.78 or 0.62) - n * vn * (rubber and 0.55 or 0.3)
    p.bounces += 1
    p.lastN = n
    p.pos = res.Position + n * (p.part.Size.X * 0.5 + 0.03)
    p.part.CFrame = CFrame.new(p.pos)
    p.vel = nv
    if speed > 8 then bounceFx(p, res, speed) end
    if nv.Magnitude < 4 then return true end
    -- на ровной поверхности переходит в качение
    if n.Y > 0.5 and math.abs(nv:Dot(n)) < 5 then
        p.contact = n
        p.vel = nv - n * nv:Dot(n)
        if p.vel.Magnitude < 1.5 then return true end
    end
    return false
end

local function stepContact(p, dt, gmul)
    local n = p.contact
    local r = p.part.Size.X * 0.5
    local g = Vector3.new(0, -CONFIG.Gravity * gmul, 0)
    p.vel += (g - n * g:Dot(n)) * dt                 -- скатывается по наклону
    p.vel *= math.max(1 - 2.6 * dt, 0)                -- трение качения
    p.vel -= n * p.vel:Dot(n)
    local move = p.vel * dt
    if move.Magnitude > 1e-4 then                      -- стена впереди: отскакивает
        local wall = workspace:Raycast(p.pos, move.Unit * (move.Magnitude + r), rayParams)
        if wall and math.abs(wall.Normal:Dot(n)) < 0.6 then
            p.vel = p.vel - wall.Normal * p.vel:Dot(wall.Normal) * 1.6
            move = p.vel * dt
        end
    end
    local nxt = p.pos + move
    local res = workspace:Raycast(nxt + n * 0.5, -n * (r + 1.0), rayParams)
    if res and res.Normal.Y > 0.3 then
        p.pos = res.Position + res.Normal * (r + 0.01)
        p.lastN = res.Normal
        p.contact = res.Normal
    else
        p.pos = nxt
        p.contact = nil                                -- скатилась с края - снова летит
    end
    p.part.CFrame = CFrame.new(p.pos)
    return p.contact ~= nil and p.vel.Magnitude < 1.4
end

track(RunService.Heartbeat:Connect(function(dt)
    for i = #active, 1, -1 do
        local p = active[i]
        p.t += dt
        local gmul = (p.cart.id == "RUBBER") and 0.4 or 1
        local finished = false
        if p.contact then
            if stepContact(p, dt, gmul) or p.t > CONFIG.MaxLife + 10 then finished = true end
            if finished then
                table.remove(active, i)
                local n = p.lastN or Vector3.yAxis
                impact(p, { Position = p.pos - n * (p.part.Size.X * 0.5), Normal = n })
            end
        else
            p.vel += Vector3.new(0, -CONFIG.Gravity * gmul * dt, 0)
            local step = p.vel * dt
            local res = workspace:Raycast(p.pos, step, rayParams)
            if res then
                if p.cart.id == "THUNDER" or p.bounces >= 4 or bounce(p, res) then
                    table.remove(active, i)
                    impact(p, res)
                end
            elseif p.t > CONFIG.MaxLife or not p.part.Parent then
                table.remove(active, i)
                p.part:Destroy()
                if p.halo then p.halo:Destroy() end
            else
                p.pos += step
                p.part.CFrame = CFrame.new(p.pos)
                if p.halo then p.halo.CFrame = CFrame.new(p.pos) end
            end
        end
    end
    -- мерцание горящих фальшфейеров
    local now = os.clock()
    for i = #flares, 1, -1 do
        local f = flares[i]
        if f.light and f.light.Parent then
            f.light.Brightness = f.base * (0.7 + 0.6 * (math.noise(now * 9, f.seed) + 0.5))
        else
            table.remove(flares, i)
        end
    end
end))

---------------------------------------------------------------- ПРИЦЕЛ / ОТДАЧА
local function aimPoint()
    local loc = UIS:GetMouseLocation()
    local ray = camera:ViewportPointToRay(loc.X, loc.Y)
    local r = workspace:Raycast(ray.Origin, ray.Direction * 1000, rayParams)
    return r and r.Position or (ray.Origin + ray.Direction * 1000)
end

local kick = 0
RunService:BindToRenderStep("PU4Recoil", Enum.RenderPriority.Camera.Value + 1, function(dt)
    if kick > 0.01 then
        camera.CFrame = camera.CFrame * CFrame.Angles(math.rad(kick), 0, 0)
        kick *= (1 - math.min(dt * 11, 1))
    end
end)

---------------------------------------------------------------- HUD
local function pickFont(name, fallback)
    local ok, f = pcall(function() return Enum.Font[name] end)
    return (ok and f) or fallback
end
local FONT_TITLE = pickFont("Oswald", Enum.Font.GothamBold)
local FONT_TEXT  = pickFont("RobotoCondensed", Enum.Font.SourceSansSemibold)

local gui = own(Instance.new("ScreenGui"))
gui.Name = "PU4_HUD"
gui.ResetOnSpawn = false
gui.Enabled = false
pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end

local HUD_POS = UDim2.new(1, -28, 1, -28)
local root = Instance.new("CanvasGroup")
root.AnchorPoint = Vector2.new(1, 1)
root.Position = HUD_POS
root.Size = UDim2.fromOffset(318, 100)
root.BackgroundTransparency = 1
root.GroupTransparency = 1
root.Parent = gui

-- пластина с гильзами: повторяет вид спереди (белые гильзы, цветные пульки)
local plate = Instance.new("Frame")
plate.Size = UDim2.fromOffset(96, 96)
plate.Position = UDim2.fromOffset(0, 2)
plate.BackgroundColor3 = Color3.fromRGB(20, 21, 24)
plate.BackgroundTransparency = 0.1
plate.BorderSizePixel = 0
plate.Parent = root
Instance.new("UICorner", plate).CornerRadius = UDim.new(0, 12)
local plateStroke = Instance.new("UIStroke", plate)
plateStroke.Color = Color3.new(1, 1, 1)
plateStroke.Transparency = 0.86
plateStroke.Thickness = 1

local tubes = {}
for i, g in ipairs(PRESET.layout) do
    local outer = Instance.new("Frame")
    outer.Size = UDim2.fromOffset(36, 36)
    outer.Position = UDim2.fromOffset(8 + (g[1] + 0.5) * 44, 8 + (0.5 - g[2]) * 44)
    outer.BackgroundColor3 = Color3.fromRGB(236, 232, 220)
    outer.BorderSizePixel = 0
    outer.Parent = plate
    Instance.new("UICorner", outer).CornerRadius = UDim.new(1, 0)
    local os_ = Instance.new("UIStroke", outer)
    os_.Color = Color3.new(0, 0, 0)
    os_.Transparency = 0.72
    os_.Thickness = 1

    local inner = Instance.new("Frame")
    inner.Size = UDim2.fromOffset(24, 24)
    inner.Position = UDim2.fromOffset(6, 6)
    inner.BackgroundColor3 = (CHAMBER[i] or CHAMBER[1]).color
    inner.BorderSizePixel = 0
    inner.Parent = outer
    Instance.new("UICorner", inner).CornerRadius = UDim.new(1, 0)
    local shine = Instance.new("Frame")
    shine.Size = UDim2.fromOffset(7, 6)
    shine.Position = UDim2.fromOffset(4, 3)
    shine.BackgroundColor3 = Color3.new(1, 1, 1)
    shine.BackgroundTransparency = 0.62
    shine.BorderSizePixel = 0
    shine.Parent = inner
    Instance.new("UICorner", shine).CornerRadius = UDim.new(1, 0)
    tubes[i] = { outer = outer, inner = inner }
end

local function label(text, y, h, size, color, font)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Position = UDim2.fromOffset(114, y)
    t.Size = UDim2.fromOffset(204, h)
    t.Font = font
    t.TextSize = size
    t.TextColor3 = color
    t.Text = text
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = root
    return t
end

local titleLbl = label(PRESET.name, 0, 36, 32, Color3.new(1, 1, 1), FONT_TITLE)
local modeLbl  = label("", 38, 20, 18, Color3.fromRGB(240, 240, 242), FONT_TEXT)
local cartLbl  = label("", 58, 18, 15, Color3.fromRGB(150, 153, 160), FONT_TEXT)
local hintLbl  = label("", 80, 16, 13, Color3.fromRGB(112, 115, 122), FONT_TEXT)
hintLbl.RichText = true
hintLbl.Text = (PRESET.salvo and '<font color="#D6D8DC">V</font> режим    ' or '')
    .. '<font color="#D6D8DC">C</font> патрон    <font color="#D6D8DC">R</font> кассета'

local barBack = Instance.new("Frame")
barBack.Position = UDim2.fromOffset(114, 97)
barBack.Size = UDim2.fromOffset(196, 3)
barBack.BackgroundColor3 = Color3.new(1, 1, 1)
barBack.BackgroundTransparency = 0.88
barBack.BorderSizePixel = 0
barBack.Visible = false
barBack.Parent = root
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = Color3.new(1, 1, 1)
barFill.BorderSizePixel = 0
barFill.Parent = barBack


---------------------------------------------------------------- СВОЙ СЛОТ В ИНВЕНТАРЕ (если игра прячет стандартный хотбар)
local toggleEquipFn
local slotGui = own(Instance.new("ScreenGui"))
slotGui.Name = "PU4_Slot"
slotGui.ResetOnSpawn = false
slotGui.DisplayOrder = 10
pcall(function() slotGui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not slotGui.Parent then slotGui.Parent = lp:WaitForChild("PlayerGui") end

local slot = Instance.new("TextButton")
slot.Name = "Slot"
slot.AutoButtonColor = false
slot.Text = ""
slot.AnchorPoint = Vector2.new(0.5, 1)
slot.Position = UDim2.new(0.5, 0, 1, -78)
slot.Size = UDim2.fromOffset(60, 60)
slot.BackgroundColor3 = Color3.fromRGB(20, 21, 24)
slot.BackgroundTransparency = 0.25
slot.BorderSizePixel = 0
slot.Visible = CONFIG.OwnSlot
slot.Parent = slotGui
Instance.new("UICorner", slot).CornerRadius = UDim.new(0, 10)
local slotStroke = Instance.new("UIStroke", slot)
slotStroke.Color = Color3.new(1, 1, 1)
slotStroke.Transparency = 0.7
slotStroke.Thickness = 1.5
if ICON_ID then
    local img = Instance.new("ImageLabel")
    img.BackgroundTransparency = 1
    img.Size = UDim2.fromScale(0.86, 0.86)
    img.Position = UDim2.fromScale(0.07, 0.07)
    img.Image = ICON_ID
    img.Parent = slot
else
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Size = UDim2.fromScale(1, 1)
    t.Text = PRESET.name
    t.TextColor3 = Color3.new(1, 1, 1)
    t.TextSize = 16
    t.Font = Enum.Font.GothamBold
    t.Parent = slot
end
local slotKey = Instance.new("TextLabel")
slotKey.BackgroundTransparency = 1
slotKey.Position = UDim2.fromOffset(5, 2)
slotKey.Size = UDim2.fromOffset(20, 14)
slotKey.Text = CONFIG.EquipKey.Name
slotKey.TextColor3 = Color3.fromRGB(200, 202, 208)
slotKey.TextSize = 12
slotKey.Font = Enum.Font.GothamMedium
slotKey.TextXAlignment = Enum.TextXAlignment.Left
slotKey.Parent = slot
slot.MouseButton1Click:Connect(function()
    if toggleEquipFn then
        toggleEquipFn()
        -- Звуки используются только на элементах управления интерфейса.
        if uiSoundId then playSound(uiSoundId, slot, CONFIG.UIVolume, 1) end
    end
end)

local function slotSet(equippedNow)
    TweenSvc:Create(slotStroke, TweenInfo.new(0.15), {
        Transparency = equippedNow and 0 or 0.7, Thickness = equippedNow and 3 or 1.5 }):Play()
    TweenSvc:Create(slot, TweenInfo.new(0.15), { BackgroundTransparency = equippedNow and 0.05 or 0.25 }):Play()
end

---------------------------------------------------------------- АНИМАЦИИ (R6, процедурные)
local function lerpN(a, b, t) return a + (b - a) * t end
local function easeIO(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function keyf(u, keys)
    if u <= keys[1][1] then return keys[1][2] end
    for i = 2, #keys do
        local a, b = keys[i - 1], keys[i]
        if u <= b[1] then
            return a[2] + (b[2] - a[2]) * easeIO((u - a[1]) / (b[1] - a[1]))
        end
    end
    return keys[#keys][2]
end

-- смещения в градусах поверх базовой стойки (rp/ry/rr - правая рука, lp/ly/lr - левая; lp>0 = выше, ly>0 = ближе к центру)
local ACTIONS = {
    -- смена кассеты: ствол вверх, левая рука снимает кассету и вставляет новую
    reload = function(u)
        return {
            rp = keyf(u, { {0, 0}, {0.16, 24}, {0.84, 24}, {1, 0} }),
            rr = keyf(u, { {0, 0}, {0.16, -14}, {0.84, -14}, {1, 0} }),
            lp = keyf(u, { {0, 0}, {0.16, 0}, {0.38, -30}, {0.58, -30}, {0.76, 5}, {0.9, 0}, {1, 0} }),
            ly = keyf(u, { {0, 0}, {0.16, 0}, {0.38, -26}, {0.58, -26}, {0.76, 3}, {0.9, 0}, {1, 0} }),
            tx = keyf(u, { {0, 0}, {0.2, 3}, {0.8, 3}, {1, 0} }),
        }
    end,
    -- переключатель режима: щелчок большим пальцем, кисть чуть поворачивается
    mode = function(u)
        return {
            rr = keyf(u, { {0, 0}, {0.3, -16}, {0.65, -16}, {1, 0} }),
            rp = keyf(u, { {0, 0}, {0.3, 5}, {1, 0} }),
            lp = keyf(u, { {0, 0}, {0.25, -6}, {0.5, 0}, {1, 0} }),
            ly = keyf(u, { {0, 0}, {0.25, 7}, {0.5, 0}, {1, 0} }),
        }
    end,
    -- смена типа патрона: поднёс к глазам, повернул, вернул
    type = function(u)
        return {
            rp = keyf(u, { {0, 0}, {0.3, 16}, {0.7, 16}, {1, 0} }),
            rr = keyf(u, { {0, 0}, {0.3, 0}, {0.55, -24}, {0.8, 0}, {1, 0} }),
            lp = keyf(u, { {0, 0}, {0.3, 12}, {0.7, 12}, {1, 0} }),
        }
    end,
    -- осечка / пустая кассета: короткий "щелчок"
    click = function(u)
        return {
            rp = keyf(u, { {0, 0}, {0.2, -4}, {1, 0} }),
            lp = keyf(u, { {0, 0}, {0.2, -3}, {1, 0} }),
        }
    end,
}

local Anim = {
    enabled = false, motors = nil, hum = nil,
    w = 0, wTarget = 0, draw = 0, aim = 0, aimUntil = 0,
    kx = 0, kv = 0, tx = 0, tv = 0,
    action = nil, actionT0 = 0, actionDur = 1,
    lastSet = {},
}

function Anim.attach(char, hum)
    Anim.enabled, Anim.motors, Anim.hum, Anim.lastSet = false, nil, hum, {}
    Anim.w, Anim.wTarget, Anim.draw, Anim.aim, Anim.kx, Anim.kv, Anim.tx, Anim.tv = 0, 0, 0, 0, 0, 0, 0, 0
    if not CONFIG.Animations then return end
    if hum.RigType ~= Enum.HumanoidRigType.R6 then
        warn("[PU4] анимации сделаны под R6, а у тебя R15 - пропускаю")
        return
    end
    local torso = char:FindFirstChild("Torso")
    local root = char:FindFirstChild("HumanoidRootPart")
    local rs = torso and torso:FindFirstChild("Right Shoulder")
    local ls = torso and torso:FindFirstChild("Left Shoulder")
    if not (rs and ls) then
        warn("[PU4] не нашёл плечи (Right Shoulder / Left Shoulder) - анимации выключены")
        return
    end
    Anim.motors = { rs = rs, ls = ls, root = root and root:FindFirstChild("RootJoint") }
    Anim.enabled = true
    print("[PU4] анимации R6 включены")
end

function Anim.setEquipped(on)
    Anim.wTarget = on and 1 or 0
    if on then Anim.draw = 1 end          -- пушка достаётся снизу
end

function Anim.play(name, dur)
    if not Anim.enabled or not ACTIONS[name] then return end
    Anim.action, Anim.actionT0, Anim.actionDur = name, os.clock(), math.max(dur, 0.1)
end

function Anim.fire(salvo)
    if not Anim.enabled then return end
    Anim.kx += salvo and 15 or 7          -- отдача: рука подпрыгивает и возвращается пружиной
    Anim.tx += salvo and 5 or 2
    Anim.aimUntil = os.clock() + 2.4      -- после выстрела пушка поднята к прицелу
end

local function animPose(now, dt)
    local A = Anim
    A.aim += ((now < A.aimUntil and 1 or 0) - A.aim) * math.min(dt * 7, 1)
    A.draw += (0 - A.draw) * math.min(dt * 6, 1)
    A.kv += (-220 * A.kx - 18 * A.kv) * dt
    A.kx += A.kv * dt
    A.tv += (-120 * A.tx - 14 * A.tv) * dt
    A.tx += A.tv * dt

    -- база: низкая стойка -> прицеливание, обе руки держат пушку
    local rp, ry, rr = lerpN(62, 88, A.aim), lerpN(28, 33, A.aim), 0
    local lp, ly, lr = lerpN(62, 88, A.aim), lerpN(46, 50, A.aim), 0

    -- дыхание, шаг, прыжок
    local moving = A.hum.MoveDirection.Magnitude > 0.1
    local sp = moving and (A.hum.WalkSpeed / 16) or 0
    local sway = math.sin(now * 1.6) * 0.6 + math.sin(now * 9 * math.max(sp, 0.01)) * 1.2 * sp
    rp += sway; lp += sway
    if A.hum:GetState() == Enum.HumanoidStateType.Freefall then rp += 5; lp += 5 end

    -- отдача
    rp += A.kx; lp += A.kx * 0.85

    -- одноразовые действия
    local tx = 0
    if A.action then
        local u = (now - A.actionT0) / A.actionDur
        if u >= 1 then
            A.action = nil
        else
            local o = ACTIONS[A.action](u)
            rp += o.rp or 0; ry += o.ry or 0; rr += o.rr or 0
            lp += o.lp or 0; ly += o.ly or 0; lr += o.lr or 0
            tx += o.tx or 0
        end
    end

    -- достаём пушку снизу
    rp -= 40 * A.draw; lp -= 40 * A.draw
    return rp, ry, rr, lp, ly, lr, tx + A.tx
end

-- Stepped = после аниматора, до физики: только тут наши позы не затираются родной анимацией инструмента
track(RunService.Stepped:Connect(function(_, dt)
    local A = Anim
    if not A.enabled or not A.motors then return end
    A.w += (A.wTarget - A.w) * math.min(dt * (A.wTarget > A.w and 9 or 13), 1)
    if A.wTarget == 0 and A.w < 0.004 then
        A.w = 0
        A.lastSet = {}
        return
    end
    local rp, ry, rr, lp, ly, lr, tilt = animPose(os.clock(), dt)

    local function apply(motor, pose)
        if not motor then return end
        -- если аниматор ничего не записал в этом кадре - база пустая (иначе накапливалась бы наша же поза)
        local base = (motor.Transform ~= A.lastSet[motor]) and motor.Transform or CFrame.identity
        local out = base:Lerp(pose, A.w)
        motor.Transform = out
        A.lastSet[motor] = out
    end
    local m = A.motors
    apply(m.rs, CFrame.Angles(math.rad(rr), math.rad(ry), math.rad(rp)))
    apply(m.ls, CFrame.Angles(math.rad(lr), math.rad(-ly), math.rad(-lp)))
    if m.root then
        apply(m.root, CFrame.Angles(math.rad(-tilt * 0.3), 0, 0))   -- корпус откидывается назад на отдаче
    end
end))

---------------------------------------------------------------- СОСТОЯНИЕ / ЛОГИКА
local loaded = {}
for i = 1, #PRESET.layout do loaded[i] = true end
local salvoMode = PRESET.salvo
local cartIdx = 1
local swapping = false
local lastShot = 0
local equipped = false
local curTool, curHandle, info
local lingering = {}
local glows = {}
local gunLight
local gripUserRot = CFrame.identity
local gun = { x = 0, v = 0, trig = 0, trigTarget = 0, dirty = false }

-- свет от выстрела на самой пушке и руке
local function gunFlash(col)
    if not gunLight then return end
    gunLight.Color = col:Lerp(WHITE, 0.25)
    gunLight.Brightness = 3.5
    TweenSvc:Create(gunLight, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
end

local EMPTY_COLOR = Color3.fromRGB(38, 39, 43)
local TI_FAST = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

toggleEquipFn = function()
    local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    if not (hum and curTool) then return end
    if equipped then hum:UnequipTools() else hum:EquipTool(curTool) end
end

local function refreshHUD()
    if not swapping then
        modeLbl.Text = (PRESET.salvo and salvoMode) and "ЗАЛП" or "ОДИНОЧНЫЙ"
    end
    cartLbl.Text = "ПАТРОН   " .. CARTRIDGES[cartIdx].name
    for i, t in ipairs(tubes) do
        local target = loaded[i] and (CHAMBER[i] or CHAMBER[1]).color or EMPTY_COLOR
        TweenSvc:Create(t.inner, TI_FAST, { BackgroundColor3 = target }):Play()
    end
end

local function hudFlash(i)
    if tubes[i] then tubes[i].inner.BackgroundColor3 = Color3.new(1, 1, 1) end
end

local function hudShow(on)
    if on then
        gui.Enabled = true
        root.Position = HUD_POS + UDim2.fromOffset(0, 18)
        TweenSvc:Create(root, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { GroupTransparency = 0, Position = HUD_POS }):Play()
    else
        TweenSvc:Create(root, TweenInfo.new(0.18), { GroupTransparency = 1 }):Play()
        task.delay(0.2, function() if not equipped then gui.Enabled = false end end)
    end
end

-- пульки: красим колпачки в цвета каморы, прячем после выстрела
local function paintCaps()
    if not info or not info.caps then return end
    for i, list in ipairs(info.caps) do
        local base = (CHAMBER[i] or CHAMBER[1]).color
        for _, c in ipairs(list) do
            local p = c.part
            for _, ch in ipairs(p:GetChildren()) do
                if ch:IsA("SurfaceAppearance") then ch:Destroy() end
            end
            if p:IsA("MeshPart") then pcall(function() p.TextureID = "" end) end
            p.Material = Enum.Material.SmoothPlastic
            if c.kind == "ring" then p.Color = base:Lerp(WHITE, 0.2)
            elseif c.kind == "dimple" then p.Color = base:Lerp(Color3.new(0, 0, 0), 0.4)
            else p.Color = base end
        end
    end
end

local TOKEN_COLORS = {
    red    = { "КРАСНЫЙ", Color3.fromRGB(235, 40, 40) },
    green  = { "ЗЕЛЁНЫЙ", Color3.fromRGB(45, 205, 85) },
    blue   = { "СИНИЙ",   Color3.fromRGB(55, 105, 255) },
    yellow = { "ЖЁЛТЫЙ",  Color3.fromRGB(255, 200, 35) },
}

-- цвета камер берём из модели: что на колпачке, то и летит
local function syncChamberColors()
    if not info or not info.caps then return end
    for i, list in ipairs(info.caps) do
        for _, c in ipairs(list) do
            local t = c.tok and TOKEN_COLORS[c.tok]
            if c.kind == "cup" and t then
                CHAMBER[i] = { name = t[1], color = t[2] }
                break
            end
        end
    end
end

local function setCaps(i, visible)
    if not info or not info.caps or not info.caps[i] then return end
    for _, c in ipairs(info.caps[i]) do c.part.Transparency = visible and 0 or 1 end
end

local function swapCassette()
    if swapping then return end
    swapping = true
    playSound(CONFIG.Sounds.Click, curHandle or workspace, 0.9, 0.7)
    modeLbl.Text = "СМЕНА КАССЕТЫ"
    barBack.Visible = true
    barFill.Size = UDim2.fromScale(0, 1)
    local dur = math.max(CONFIG.CassetteSwapTime, 0.05)
    Anim.play("reload", dur + 0.06 * #loaded + 0.45)
    TweenSvc:Create(barFill, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
    task.wait(dur)
    for i = 1, #loaded do                       -- патроны встают по одному
        loaded[i] = true
        setCaps(i, true)
        refreshHUD()
        task.wait(0.06)
    end
    barBack.Visible = false
    swapping = false
    playSound(CONFIG.Sounds.Click, curHandle or workspace, 0.9, 1.2)
    refreshHUD()
end

local function anyLoaded()
    for i = 1, #loaded do if loaded[i] then return true end end
    return false
end

-- тонкий дымок, который ещё несколько секунд вьётся из ствола после выстрела
local function lingerSmoke(i)
    local e = lingering[i]
    if not e then return end
    e.Rate = 26 * Q
    TweenSvc:Create(e, TweenInfo.new(3.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rate = 0 }):Play()
end

local function fireChamber(i, spread, salvo)
    local cart = CARTRIDGES[cartIdx]
    local col = (CHAMBER[i] or CHAMBER[1]).color
    local cf = curHandle.CFrame
    local pos = cf:PointToWorldSpace(info.muzzles[i])
    local gunDir = cf:VectorToWorldSpace(info.dir)
    local dir
    if CONFIG.UseGunDirection then
        dir = gunDir
    else
        local d = aimPoint() - pos
        dir = (d.Magnitude < 2) and camera.CFrame.LookVector or d.Unit
    end
    if spread and spread > 0 then
        local s = math.rad(spread)
        local rc = lookCF(Vector3.zero, dir)
        dir = (rc * CFrame.Angles((math.random() - 0.5) * 2 * s, (math.random() - 0.5) * 2 * s, 0)).LookVector
    end
    spawnProjectile(pos, dir, cart, col)
    muzzleBlast(pos, gunDir, salvo, col)
    lingerSmoke(i)
    loaded[i] = false
    setCaps(i, false)       -- пулька улетела: колпачок в стволе пропадает
    hudFlash(i)
    local gl = glows[i]     -- гильза вспыхивает цветом пульки
    if gl then gl.Color = ColorSequence.new(col:Lerp(WHITE, 0.2)); gl:Emit(1) end
    gunFlash(col)
end

local function shoot()
    if not equipped or swapping then return end
    if not anyLoaded() then task.spawn(swapCassette) return end
    local now = os.clock()
    local salvo = PRESET.salvo and salvoMode
    local cd = salvo and CONFIG.SalvoCooldown or CONFIG.SingleCooldown
    if now - lastShot < cd then return end
    lastShot = now

    if salvo then
        for i = 1, #loaded do
            if loaded[i] then fireChamber(i, CONFIG.SalvoSpread, true) end
        end
        playSound(fireSoundId(true), curHandle, CONFIG.FireVolume, 1.0)
        kick += 2.4
    else
        for i = 1, #loaded do
            if loaded[i] then fireChamber(i, 0, false) break end
        end
        playSound(fireSoundId(false), curHandle, CONFIG.FireVolume, 0.97 + math.random() * 0.06)
        kick += 1.1
    end
    Anim.fire(salvo)
    gun.x += salvo and 1.6 or 1             -- пушка отскакивает в руке
    gun.trigTarget = 1                      -- спуск нажимается
    gun.dirty = true
    task.delay(salvo and 0.14 or 0.08, function() gun.trigTarget = 0 end)
    refreshHUD()
    if not anyLoaded() then task.delay(0.25, function() if equipped then swapCassette() end end) end
end

---------------------------------------------------------------- НАСТРОЙКА ПЕРСОНАЖА
local function setupCharacter(char)
    rayParams.FilterDescendantsInstances = { char, projFolder }
    local hum = char:WaitForChild("Humanoid")
    local backpack = lp:WaitForChild("Backpack")

    -- Удаляем предыдущие копии ПУ перед созданием новой, чтобы они не копились.
    local oldNames = { ["ПУ-4"] = true, ["PU4"] = true, ["PU-4"] = true }
    local function removeOldPU(container)
        if not container then return end
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") and oldNames[item.Name] then
                pcall(function() item:Destroy() end)
            end
        end
    end
    removeOldPU(backpack)
    removeOldPU(char)

    local tool = buildTool()
    if not tool then warn("[PU4] в модели нет деталей") return end
    local handle = tool:FindFirstChild("Handle")
    if not handle then warn("[PU4] у модели нет Handle") return end
    curTool, curHandle = tool, handle
    own(tool) -- повторный запуск скрипта также удалит созданный Tool

    Anim.attach(char, hum)
    if ICON_ID then tool.TextureId = ICON_ID end
    pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true) end)

    info = analyze(tool, handle)
    if CONFIG.RecolorCaps then paintCaps() else syncChamberColors() end
    gripUserRot = CFrame.Angles(math.rad(CONFIG.GripRot.X), math.rad(CONFIG.GripRot.Y), math.rad(CONFIG.GripRot.Z))
    tool.Grip = CFrame.new(info.hold + CONFIG.GripOffset) * info.rot * gripUserRot
    gun.x, gun.v, gun.trig, gun.trigTarget, gun.dirty = 0, 0, 0, 0, false

    -- дымок из каждого ствола (прикреплён к модели)
    lingering, glows = {}, {}
    gunLight = Instance.new("PointLight")
    gunLight.Range, gunLight.Brightness, gunLight.Shadows = 9, 0, false
    gunLight.Parent = handle
    for i, mpos in ipairs(info.muzzles) do
        local att = Instance.new("Attachment")
        att.CFrame = CFrame.lookAt(mpos, mpos + info.dir, info.up)
        att.Parent = handle
        glows[i] = glowEmitter(att, WHITE, 1.7, 0)
        glows[i].Lifetime = NumberRange.new(0.1, 0.15)
        lingering[i] = smoke(att, { life = { 1.6, 2.6 }, speed = { 1.2, 3.2 }, spread = 14, drag = 1.2, s0 = 0.18, s1 = 1.3,
            a0 = 0.55, a1 = 0.8, accel = Vector3.new(0, 1.1, 0), rot = 20, rate = 0 })
    end
    for i = 1, #loaded do loaded[i] = true; setCaps(i, true) end

    track(tool.Equipped:Connect(function()
        equipped = true
        slotSet(true)
        Anim.setEquipped(true)
        if uiWhooshId then playSound(uiWhooshId, gui, 0.22, 1) end
        -- Фоновый ветер отключён: при экипировке не запускается.
        hudShow(true)
        refreshHUD()
        if CONFIG.ShowMuzzleDebug then
            for _, m in ipairs(info.muzzles) do
                local b = newBall(handle.CFrame:PointToWorldSpace(m), 0.08, Color3.fromRGB(255, 0, 0))
                Debris:AddItem(b, 2.5)
            end
        end
    end))
    track(tool.Unequipped:Connect(function()
        equipped = false
        slotSet(false)
        Anim.setEquipped(false)
        stopAmbientWind()
        hudShow(false)
    end))
    track(tool.Activated:Connect(function()
        local ok, err = xpcall(shoot, debug.traceback)
        if not ok then warn("[PU4] ошибка выстрела: " .. tostring(err)) end
    end))

    tool.Parent = backpack
    task.delay(1, function()
        if tool.Parent == backpack then
            print("[PU4] пушка лежит в рюкзаке (хотбар). Если её нет в инвентаре игры - жми T или слот над хотбаром")
        else
            warn("[PU4] игра убрала пушку из рюкзака, возвращаю")
            tool.Parent = backpack
        end
    end)
    if CONFIG.AutoEquip then
        task.wait(0.15)
        hum:EquipTool(tool)
    end
end

track(UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == CONFIG.EquipKey and curTool then
        toggleEquipFn()
        return
    end
    if not equipped then return end
    if input.KeyCode == Enum.KeyCode.V and PRESET.salvo then
        salvoMode = not salvoMode
        Anim.play("mode", 0.35)
        if uiModePopId then playSound(uiModePopId, gui, CONFIG.UIVolume, 1) end
        refreshHUD()
    elseif input.KeyCode == Enum.KeyCode.C then
        cartIdx = cartIdx % #CARTRIDGES + 1
        Anim.play("type", 0.55)
        if uiIgnitionId then playSound(uiIgnitionId, gui, CONFIG.UIVolume, 1) end
        refreshHUD()
    elseif input.KeyCode == Enum.KeyCode.R then
        task.spawn(swapCassette)
    end
end))



-- движение самой пушки: отскок в руке (пружина) и ход спуска
local TRIG_TRAVEL = 0.05
track(RunService.RenderStepped:Connect(function(dt)
    if not (curTool and info and curHandle) then return end
    gun.v += (-260 * gun.x - 22 * gun.v) * dt
    gun.x += gun.v * dt
    gun.trig += (gun.trigTarget - gun.trig) * math.min(dt * 30, 1)
    local S = CONFIG.TargetLength * CONFIG.ModelScale
    if equipped and (math.abs(gun.x) > 1e-4 or gun.dirty) then
        local k = gun.x
        curTool.Grip = CFrame.new(info.hold + CONFIG.GripOffset + info.dir * (k * 0.11 * S))
            * CFrame.fromAxisAngle(info.right, -math.rad(k * 5)) * info.rot * gripUserRot
        gun.dirty = math.abs(gun.x) > 1e-4
    end
    for _, t in ipairs(gunRig.trig) do
        if t.weld.Parent then
            t.weld.C0 = CFrame.new(-info.dir * (gun.trig * TRIG_TRAVEL * S)) * t.base
        end
    end
end))

-- если игра вычистила рюкзак - возвращаем пушку в инвентарь
local guardT = 0
track(RunService.Heartbeat:Connect(function(dt)
    guardT += dt
    if guardT < 0.75 then return end
    guardT = 0
    local char = lp.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (curTool and hum and hum.Health > 0) then return end
    local bp = lp:FindFirstChildOfClass("Backpack")
    if bp and curTool.Parent ~= bp and curTool.Parent ~= char then
        curTool.Parent = bp
    end
end))

track(lp.CharacterAdded:Connect(function(char) task.spawn(setupCharacter, char) end))
if lp.Character then task.spawn(setupCharacter, lp.Character) end

print(("[PU4] %s в инвентаре | цифра/T - взять, ЛКМ - огонь, V - режим, C - патрон, R - кассета"):format(PRESET.name))
