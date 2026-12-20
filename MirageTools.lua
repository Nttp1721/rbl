-- ============================================================
-- MirageTools v3 — Night engine + BananaCat RaceV4
-- ============================================================

repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer
repeat task.wait() until game.Players.LocalPlayer:FindFirstChild("DataLoaded")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Workspace = game:GetService("Workspace")

local Library
local okLoad, errLoad = pcall(function()
    Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Nttp1721/rbl/refs/heads/main/meizulibrary1.lua"))()
end)
if not okLoad or not Library then
    warn("[MirageTools] Failed to load meizulibrary1:", errLoad)
    return
end

local function notify(title, text)
    pcall(function()
        Library:Notify{Title = title, Content = text, Duration = 5}
    end)
end

-- ========== CONSTANTS ==========
local SEA1_ID = 2753915549
local SEA1_BACKUP = 85211729168715
local SEA2_ID = 4442272183
local SEA2_BACKUP = 79091703265657
local SEA3_ID = 7449423635
local SEA3_BACKUP = 100117331123089

local CommF_ = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_")

local SEA3_FAR_CF = CFrame.new(-118834.515625, 0, -78.9505844116211) * CFrame.new(0, 0, 99999999)
local BOAT_DEALER_CF = CFrame.new(-16204.0810546875, 9.0863618850708, 479.2259521484375)

local LEVER_ORIG_CF = CFrame.new(
    28576.4688, 14935.9512, 75.469101,
    -1, -4.22219593E-8, 1.13133396E-8,
    0, -0.258819044, -0.965925813,
    4.37113883E-8, -0.965925813, 0.258819044
)
local LEVER_TOLERANCE = 0.2
local TEMPLE_ENTRANCE_CF = CFrame.new(28282.5703125, 14896.8505859375, 105.1042709350586)
local RACEV4_TELEPORT_CF = CFrame.new(3032.780029296875, 2280.85107421875, -7325.47802734375)

local V4_ABILITIES = {
    "Last Resort", "Agility", "Water Body",
    "Heavenly Blood", "Energy Core", "Heightened Senses",
}

-- ========== HELPERS ==========
local function getHRP()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
end

local function isAlive()
    local char = LocalPlayer.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function getCurrentSea()
    local ok, sea = pcall(function()
        local Realm = require(ReplicatedStorage:WaitForChild("Util"):WaitForChild("Realm"))
        return Realm.safeGetCurrentSeaAsync()
    end)
    if ok and sea then return sea end
    local pid = game.PlaceId
    if pid == SEA1_ID or pid == SEA1_BACKUP then return "Sea1" end
    if pid == SEA2_ID or pid == SEA2_BACKUP then return "Sea2" end
    if pid == SEA3_ID or pid == SEA3_BACKUP then return "Sea3" end
    return "Unknown"
end

local function travelToSea(sea)
    local remote
    if sea == "Sea1" then remote = "TravelMain"
    elseif sea == "Sea2" then remote = "TravelDressrosa"
    elseif sea == "Sea3" then remote = "TravelZou"
    else return false end
    return pcall(function() CommF_:InvokeServer(remote) end)
end

local function CheckClockTime()
    local k = Lighting.ClockTime
    return (k >= 18 or k < 5) and "Night" or "Day"
end

-- ========== __MirageCustomTween — night movement engine ==========
local function createMoveController()
    local genv = getgenv()
    local current = nil
    local Move

    local STATES = {
        Enum.HumanoidStateType.Freefall,
        Enum.HumanoidStateType.FallingDown,
        Enum.HumanoidStateType.Ragdoll,
        Enum.HumanoidStateType.Swimming,
        Enum.HumanoidStateType.Seated,
        Enum.HumanoidStateType.Jumping,
    }

    local function isNum(v) return type(v) == "number" and v == v and math.abs(v) < math.huge end
    local function isVec(v) return typeof(v) == "Vector3" and isNum(v.X) and isNum(v.Y) and isNum(v.Z) and isNum(v.Magnitude) end

    local function resolveTarget(t)
        local kind = typeof(t)
        if kind == "CFrame" then return t.Position, false, nil end
        if kind == "Vector3" then return t, false, nil end
        if kind == "Instance" then
            if t == LocalPlayer then return nil, false, "Move Failed: Self Target" end
            if LocalPlayer.Character then
                if t == LocalPlayer.Character or t:IsDescendantOf(LocalPlayer.Character) then
                    return nil, false, "Move Failed: Self Target"
                end
            end
            local char
            if t:IsA("Player") then
                if t.Parent ~= Players then return nil, true, "Move Paused: Target Unavailable" end
                char = t.Character
                if not char then return nil, true, "Move Paused: Target Character Unavailable" end
            else
                char = t
            end
            if char:IsDescendantOf(Workspace) then
                if char:IsA("BasePart") then
                    local model = char:FindFirstAncestorOfClass("Model")
                    local hum = model and model:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health <= 0 then return nil, true, "Move Paused: Target Dead" end
                    return char.Position, hum ~= nil, nil
                end
                if char:IsA("Model") then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    if hum then
                        if hum.Health <= 0 then return nil, true, "Move Paused: Target Dead" end
                        if hrp and hrp:IsA("BasePart") then return hrp.Position, true, nil end
                        return nil, true, "Move Paused: Target Root Unavailable"
                    end
                    if char:FindFirstChildWhichIsA("BasePart", true) then
                        return char:GetPivot().Position, false, nil
                    end
                    return nil, false, "Move Paused: Target Empty"
                end
                return nil, false, "Move Failed: Invalid Target"
            end
            return nil, false, "Move Paused: Target Unavailable"
        end
        return nil, false, "Move Failed: Invalid Target"
    end

    local function cleanup(state)
        local err = nil
        local function safe(fn, ...)
            local args = table.pack(...)
            if not pcall(fn, table.unpack(args, 1, args.n)) then
                err = "Move Cleanup Failed: Restore Error"
            end
        end
        for _, c in state.cs do safe(c.Disconnect, c) end
        table.clear(state.cs)
        for _, k in { "ao", "lv", "at" } do
            local v = state[k]
            if v then safe(v.Destroy, v); state[k] = nil end
        end
        for part, orig in state.pc do
            safe(function() if not part.CanCollide then part.CanCollide = orig end end)
        end
        table.clear(state.pc)
        local h = state.h
        if h then
            safe(function() if not h.AutoRotate then h.AutoRotate = state.ar end end)
            safe(function() if not h.PlatformStand then h.PlatformStand = state.pl end end)
            for k, v in state.hs do
                safe(function() if not h:GetStateEnabled(k) then h:SetStateEnabled(k, v) end end)
            end
        end
        table.clear(state.hs)
        state.c = nil; state.h = nil; state.r = nil; state.q = nil
        return err == nil, err
    end

    local function stop(state, reason, errMsg)
        if state.on then
            state.on = false
            if state.cn then state.cn:Disconnect(); state.cn = nil end
            local ok, err = cleanup(state)
            local st = ok and (reason or "Error") or "Error"
            err = err or errMsg
            state.st = st
            state.er = err
            if genv.__MirageMove == state.hd then genv.__MirageMove = nil end
            return ok, state.er
        end
        return state.st ~= "Error", state.er
    end

    local function noclipPart(state, part)
        if part:IsA("BasePart") and part:IsDescendantOf(state.c) then
            if state.pc[part] == nil then state.pc[part] = part.CanCollide end
            part.CanCollide = false
        end
    end

    local function setupController(state, char, hum, hrp)
        state.c = char; state.h = hum; state.r = hrp
        state.ar = hum.AutoRotate
        state.pl = hum.PlatformStand
        for _, st in STATES do
            state.hs[st] = hum:GetStateEnabled(st)
            hum:SetStateEnabled(st, false)
        end
        hum.AutoRotate = false
        hum.PlatformStand = false
        hum:Move(Vector3.zero, false)
        hum:ChangeState(Enum.HumanoidStateType.Running)
        local look = hrp.CFrame.LookVector * Vector3.new(1, 0, 1)
        state.f = (isVec(look) and look.Magnitude > 0.001) and look.Unit or Vector3.new(0, 0, -1)
        state.at = Instance.new("Attachment")
        state.at.Name = "MirageMove_Attachment"
        state.at.Parent = hrp
        state.lv = Instance.new("LinearVelocity")
        state.lv.Name = "MirageMove_LinearVelocity"
        state.lv.Attachment0 = state.at
        state.lv.RelativeTo = Enum.ActuatorRelativeTo.World
        state.lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        state.lv.ForceLimitsEnabled = false
        state.lv.VectorVelocity = Vector3.zero
        state.lv.Parent = hrp
        state.ao = Instance.new("AlignOrientation")
        state.ao.Name = "MirageMove_AlignOrientation"
        state.ao.Attachment0 = state.at
        state.ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
        state.ao.RigidityEnabled = true
        state.ao.CFrame = CFrame.lookAt(Vector3.zero, state.f)
        state.ao.Parent = hrp
        state.cs[#state.cs + 1] = char.DescendantAdded:Connect(function(d)
            if state.on and state.c == char then
                pcall(noclipPart, state, d)
            end
        end)
        for _, p in char:QueryDescendants("BasePart") do
            noclipPart(state, p)
        end
    end

    local function step(state, dt)
        if not state.on then return end
        if genv.__MirageMove ~= state.hd then stop(state, "Replaced"); return end
        if not isNum(dt) then return end
        if dt <= 0 then return end
        dt = math.min(dt, 0.1)

        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        if hum and hum.SeatPart then
            if os.clock() - (state.sailBeat or 0) > 0.5 and os.clock() - (state.us or 0) > 0.5 then
                state.us = os.clock()
                local weld = hum.SeatPart:FindFirstChild("SeatWeld")
                hum.Sit = false
                if weld then weld:Destroy() end
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
                if hrp then hrp.CFrame = hrp.CFrame + Vector3.new(0, 8, 0) end
            end
        end

        local valid = char and char:IsDescendantOf(Workspace) and hum and hum.Health > 0
            and hrp and hrp:IsA("BasePart") and not hrp.Anchored and not hum.SeatPart

        if (valid and state.c ~= char) or state.h ~= hum or state.r ~= hrp then
            local ok, err = cleanup(state)
            if not ok then stop(state, "Error", err); return end
            if not valid then
                state.st = "WaitingForCharacter"
                state.er = "Move Paused: Character Unavailable"
                return
            end
            setupController(state, char, hum, hrp)
            state.lc = nil
        end

        if not state.at or state.at.Parent ~= hrp or not state.lv or state.lv.Parent ~= hrp
            or not state.ao or state.ao.Parent ~= hrp then
            stop(state, "Error", "Move Failed: Controller Removed"); return
        end

        for part, orig in state.pc do
            if part:IsDescendantOf(char) then
                part.CanCollide = false
            else
                if not part.CanCollide then part.CanCollide = orig end
                state.pc[part] = nil
            end
        end

        hum.AutoRotate = false
        hum.PlatformStand = false
        for _, st in STATES do
            if hum:GetStateEnabled(st) then hum:SetStateEnabled(st, false) end
        end
        if hum:GetState() ~= Enum.HumanoidStateType.Running then
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
        hum:Move(Vector3.zero, false)

        local tPos, _, err = resolveTarget(state.t)
        if tPos and not isVec(tPos) then stop(state, "Error", "Move Failed: Invalid Position"); return end
        if not isVec(hrp.Position) then stop(state, "Error", "Move Failed: Invalid Character Position"); return end

        local dest
        if tPos then
            local h = state.ht ~= nil and state.ht or (hum and 25) or 25
            dest = tPos + Vector3.new(0, h, 0)
            if not isVec(dest) then stop(state, "Error", "Move Failed: Invalid Offset"); return end
            state.q = state.q and state.sm > 0 and state.q:Lerp(dest, 1 - math.exp(-dt / state.sm)) or dest
            dest = state.q
            state.er = nil
        else
            dest = hrp.Position
            state.q = nil
            state.st = "WaitingForTarget"
            state.er = err
        end

        if state.lc and isVec(state.lc) then
            if (hrp.Position - state.lc).Magnitude > 25 then
                if state.rb then
                    if (hrp.Position - state.rb).Magnitude > 50 then
                        state.rb = hrp.Position
                        state.rbn = 1
                    else
                        state.rbn = state.rbn + 1
                        if state.rbn > 3 then state.slow = true end
                    end
                else
                    state.rb = hrp.Position
                    state.rbn = 1
                end
            end
        end

        local speed = (state.slow and math.min(state.sp, 180)) or state.sp
        local delta = dest - hrp.Position
        local dist = delta.Magnitude
        if not isNum(dist) then stop(state, "Error", "Move Failed: Invalid Distance"); return end

        local stepDist = speed * dt
        local newPos = (dist <= stepDist) and dest or (hrp.Position + delta * (stepDist / dist))
        local flat = delta * Vector3.new(1, 0, 1)
        if flat.Magnitude > 1 then state.f = flat.Unit end

        local rotCF = CFrame.lookAt(Vector3.zero, state.f, Vector3.new(0, 1, 0))
        local newCF = rotCF + newPos

        state.lv.VectorVelocity = Vector3.zero
        state.ao.CFrame = rotCF.Rotation
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        hrp.CFrame = newCF
        state.lc = newPos

        if state.q then
            state.st = (dist <= stepDist + 0.001) and "Arrived" or "Moving"
        end
    end

    Move = function(t, opts)
        if t == nil then
            if current and current.on then return stop(current, "Stopped") end
            return true
        end
        if opts ~= nil and type(opts) ~= "table" then return nil, "Move Failed: Invalid Options" end
        opts = opts or {}
        local sp = opts.Speed == nil and 200 or opts.Speed
        local height = opts.Height
        local sm = opts.SmoothTime == nil and 0.075 or opts.SmoothTime
        if not isNum(sp) or sp <= 0 then return nil, "Move Failed: Invalid Speed" end
        if height ~= nil and (not isNum(height) or not isVec(Vector3.new(0, height, 0))) then
            return nil, "Move Failed: Invalid Height"
        end
        if not isNum(sm) or sm < 0 then return nil, "Move Failed: Invalid Smooth Time" end

        local kind = typeof(t)
        if kind ~= "Vector3" and kind ~= "CFrame" and kind ~= "Instance" then
            return nil, "Move Failed: Invalid Target"
        end
        if kind == "Instance" and not (t:IsA("Player") or t:IsA("Model") or t:IsA("BasePart")) then
            return nil, "Move Failed: Invalid Target"
        end

        local ok, tPos, _, err = pcall(resolveTarget, t)
        if not ok then return nil, "Move Failed: Target Read Error" end
        if err == "Move Failed: Self Target" then return nil, err end
        if tPos then
            if not isVec(tPos) or not isVec(tPos + Vector3.new(0, height or 0, 0)) then
                return nil, "Move Failed: Invalid Position"
            end
        end
        if not RunService:IsClient() then return nil, "Move Failed: Client Required" end

        if current and current.on and genv.__MirageMove == current.hd then
            if current.t == t then
                if current.ht ~= height then current.q = nil end
            else
                current.q = nil
            end
            if current.st == "Arrived" then current.rb = nil; current.rbn = nil; current.slow = nil end
            current.t = t; current.sp = sp; current.ht = height; current.sm = sm
            return current.hd
        end

        if genv.__MirageMove ~= nil then
            local prev = genv.__MirageMove
            if type(prev) ~= "table" or type(prev.Stop) ~= "function" then
                return nil, "Move Failed: Controller Slot Occupied"
            end
            local ok2, ok3 = pcall(prev.Stop, prev)
            if not ok2 or not ok3 then return nil, "Move Failed: Previous Controller Cleanup" end
        end

        local state = {
            on = true, t = t, sp = sp, ht = height, sm = sm,
            cs = {}, pc = {}, hs = {}, st = "Starting", er = nil,
        }
        state.hd = table.freeze({
            Stop = function() return stop(state, "Stopped") end,
            GetState = function() return state.st, state.er end,
        })
        current = state
        genv.__MirageMove = state.hd
        if pcall(function()
            state.cn = RunService.PreSimulation:Connect(function(dt)
                if not pcall(step, state, dt) then
                    stop(state, "Error", "Move Failed: Frame Update Error")
                end
            end)
        end) then
            return state.hd
        end
        stop(state, "Error", "Move Failed: Frame Connection Error")
        return nil, state.er
    end

    return Move
end

local Move = createMoveController()

local function toTarget(targetCFrame, isClose)
    if typeof(targetCFrame) ~= "CFrame" then return end
    local speed = isClose and 200 or 325
    local smooth = isClose and 0.05 or 0.075
    return Move(targetCFrame, { Speed = speed, Height = 0, SmoothTime = smooth })
end

-- ========== DetectNpc ==========
local function DetectNpc(npcName)
    local hrp = getHRP()
    if not hrp then return nil end
    local folders = { Workspace:FindFirstChild("NPCs"), ReplicatedStorage:FindFirstChild("NPCs") }
    local nearest, nearestDist = nil, math.huge
    for _, folder in ipairs(folders) do
        if folder then
            for _, npc in ipairs(folder:GetChildren()) do
                if npc.Name == npcName and npc:FindFirstChild("HumanoidRootPart") then
                    local d = (npc.HumanoidRootPart.Position - hrp.Position).Magnitude
                    if d < nearestDist then nearestDist = d; nearest = npc end
                end
            end
        end
    end
    if not nearest then
        pcall(function()
            local NPCManager = require(ReplicatedStorage:WaitForChild("NPCManager"))
            local npcs = NPCManager.getNPCsByName(npcName)
            if npcs and npcs[1] then nearest = npcs[1]._modelState._instance end
        end)
    end
    return nearest
end

-- ========== INVENTORY CHECK ==========
local function hasItemInBackpack(itemName)
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if item.Name == itemName then return true end
        end
    end
    local char = LocalPlayer.Character
    if char then
        for _, item in ipairs(char:GetChildren()) do
            if item.Name == itemName then return true end
        end
    end
    return false
end

local function hasItemViaCommF(itemName)
    local ok, inv = pcall(function()
        return CommF_:InvokeServer("GetInventory")
    end)
    if not ok or type(inv) ~= "table" then return nil end
    for _, item in ipairs(inv) do
        if type(item) == "table" and item.Name == itemName then
            local count = item.Count or item.Amount or 1
            return (tonumber(count) or 0) > 0
        end
    end
    return false
end

local function hasItemViaReplication(keyword)
    local ok, found = pcall(function()
        local IRS = require(ReplicatedStorage:WaitForChild("ItemReplicationService"))
        local IC = require(ReplicatedStorage:WaitForChild("ItemConfig"))
        local items = IRS:GetItems(IRS.KEYS.QUANTITY)
        for _, item in ipairs(items) do
            local ok2, cfg = pcall(function() return IC.match(item.ItemId):unwrap() end)
            if ok2 and cfg then
                local storageKey = cfg.Index and cfg.Index.StorageKey
                if storageKey and storageKey:lower():find(keyword:lower()) then
                    if (item.Value or 0) > 0 then return true end
                end
            end
        end
        return false
    end)
    return ok and found or nil
end

local function CheckItemInventory(itemName)
    if hasItemInBackpack(itemName) then return true end
    local c1 = hasItemViaCommF(itemName)
    if c1 == true then return true end
    local kw = itemName:lower():gsub(" ", "")
    local c2 = hasItemViaReplication(kw)
    if c2 == true then return true end
    return false
end

local function hasMirrorFractal() return CheckItemInventory("Mirror Fractal") end
local function hasValkyrieHelm() return CheckItemInventory("Valkyrie Helm") end

-- ========== CheckAbility — 6 Ability V4 ==========
local function CheckAbility()
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if table.find(V4_ABILITIES, item.Name) then return true end
        end
    end
    local char = LocalPlayer.Character
    if char then
        for _, item in ipairs(char:GetChildren()) do
            if table.find(V4_ABILITIES, item.Name) then return true end
        end
    end
    return false
end

-- ========== Race V4 status ==========
local RaceStatusCache, RaceStatusCacheAt = nil, 0

local function CheckAcientOneStatus()
    if RaceStatusCache and tick() - RaceStatusCacheAt < 1 then
        return RaceStatusCache
    end
    local result = "Unknown"
    local char = LocalPlayer.Character
    if not char then
        result = "No Character"
    elseif not char:FindFirstChild("RaceTransformed") then
        result = "You have yet to achieve greatness"
    else
        local ok, r, m = pcall(function()
            return CommF_:InvokeServer("UpgradeRace", "Check")
        end)
        if not ok then
            result = "Check Error"
        elseif r == 1 or r == 3 then
            result = "Required Train More"
        elseif r == 2 or r == 4 or r == 7 then
            result = "Can Buy Gear With " .. tostring(m) .. " Fragments"
        elseif r == 5 then
            result = "You Are Done Your Race."
        elseif r == 6 then
            result = "Upgrades completed: " .. tostring(m - 2) .. "/3, Need Trains More"
        elseif r == 8 then
            result = "Remaining " .. tostring(10 - m) .. " training sessions."
        elseif r == 0 then
            result = "Ready For Trial"
        end
    end
    RaceStatusCache = result
    RaceStatusCacheAt = tick()
    return result
end

local function ResetRaceStatus()
    RaceStatusCache = nil
    RaceStatusCacheAt = 0
end

-- ========== Temple of Time / Lever ==========
local function GetTempleOfTime()
    local map = Workspace:FindFirstChild("Map")
    if not map then return nil end
    return map:FindFirstChild("Temple of Time")
end

local function RaceV4Step()
    if not hasValkyrieHelm() or not hasMirrorFractal() then
        return false, "missing_items"
    end

    local ok, hasDoor = pcall(function()
        return CommF_:InvokeServer("CheckTempleDoor")
    end)
    if not ok then return false, "check_door_error" end

    if not hasDoor then
        local ok2, progress = pcall(function()
            return CommF_:InvokeServer("RaceV4Progress", "Check")
        end)
        if not ok2 then return false, "check_progress_error" end
        if progress == 1 then
            pcall(function() CommF_:InvokeServer("RaceV4Progress", "Begin") end)
            return true, "began"
        elseif progress == 2 then
            toTarget(RACEV4_TELEPORT_CF)
            return true, "teleporting"
        elseif progress == 3 then
            pcall(function() CommF_:InvokeServer("RaceV4Progress", "Continue") end)
            return true, "continued"
        end
        return false, "unknown_progress"
    end

    local temple = GetTempleOfTime()
    if not temple then
        toTarget(TEMPLE_ENTRANCE_CF)
        return true, "to_temple"
    end

    local leverObj = temple:FindFirstChild("Lever")
    if not leverObj then return false, "no_lever" end

    local leverPart = leverObj:FindFirstChild("Lever")
    if not leverPart or not leverPart:IsA("BasePart") then return false, "no_lever_part" end

    local z = leverPart.CFrame.Z
    if math.abs(z - LEVER_ORIG_CF.Z) <= LEVER_TOLERANCE then
        return true, "already_pulled"
    end

    local handle = leverObj:FindFirstChild("Part")
    if not handle or not handle:IsA("BasePart") then return false, "no_handle" end

    local hrp = getHRP()
    if not hrp then return false, "no_character" end

    if (hrp.Position - handle.Position).Magnitude > 10 then
        toTarget(handle.CFrame)
        return true, "to_lever"
    end

    local promptParent = leverObj:FindFirstChild("Prompt")
    local prompt = promptParent and promptParent:FindFirstChildOfClass("ProximityPrompt")
    if not prompt then return false, "no_prompt" end
    if not fireproximityprompt then return false, "no_fireproximityprompt" end

    pcall(function() fireproximityprompt(prompt, 1) end)
    return true, "fired_prompt"
end

local function PullLeverV4()
    if not hasValkyrieHelm() or not hasMirrorFractal() then
        notify("Mirage Tools", "Thiếu Valkyrie Helm hoặc Mirror Fractal")
        return false
    end

    local ok, hasDoor = pcall(function()
        return CommF_:InvokeServer("CheckTempleDoor")
    end)
    if not ok then return false end

    if not hasDoor then
        local ok2, progress = pcall(function()
            return CommF_:InvokeServer("RaceV4Progress", "Check")
        end)
        if not ok2 then return false end
        if progress == 1 then
            CommF_:InvokeServer("RaceV4Progress", "Begin")
            return true
        elseif progress == 2 then
            toTarget(RACEV4_TELEPORT_CF)
            return true
        elseif progress == 3 then
            CommF_:InvokeServer("RaceV4Progress", "Continue")
            return true
        end
        return false
    end

    local temple = GetTempleOfTime()
    if not temple then
        toTarget(TEMPLE_ENTRANCE_CF)
        return true
    end

    local leverObj = temple:FindFirstChild("Lever")
    if not leverObj then return false end
    local leverPart = leverObj:FindFirstChild("Lever")
    if not leverPart or not leverPart:IsA("BasePart") then return false end

    local z = leverPart.CFrame.Z
    if math.abs(z - LEVER_ORIG_CF.Z) <= LEVER_TOLERANCE then
        notify("Mirage Tools", "Done Pull Lever")
        return true
    end

    local handle = leverObj:FindFirstChild("Part")
    if not handle or not handle:IsA("BasePart") then return false end
    local hrp = getHRP()
    if not hrp then return false end

    if (hrp.Position - handle.Position).Magnitude > 10 then
        toTarget(handle.CFrame)
        return true
    end

    local promptParent = leverObj:FindFirstChild("Prompt")
    local prompt = promptParent and promptParent:FindFirstChildOfClass("ProximityPrompt")
    if prompt and fireproximityprompt then
        pcall(function() fireproximityprompt(prompt, 1) end)
        return true
    end
    return false
end

-- ========== Mirage Island ==========
local function getMysticIsland()
    local map = Workspace:FindFirstChild("Map")
    return map and map:FindFirstChild("MysticIsland")
end

local function getMirageLocation()
    local wo = Workspace:FindFirstChild("_WorldOrigin")
    local locs = wo and wo:FindFirstChild("Locations")
    return locs and locs:FindFirstChild("Mirage Island")
end

local function getBlueGear()
    local mystic = getMysticIsland()
    if not mystic then return nil end
    for _, v in ipairs(mystic:GetChildren()) do
        if v:IsA("MeshPart") and v.MeshId == "rbxassetid://10153114969" then
            return v
        end
    end
    return nil
end

local function getHighestPoint()
    local mystic = getMysticIsland()
    if not mystic then return nil end
    for _, v in ipairs(mystic:GetDescendants()) do
        if v:IsA("MeshPart") and v.MeshId == "rbxassetid://6745037796" then
            return v
        end
    end
    return nil
end

-- ========== CollectBlueGear — banana logic ==========
local collectBusy = false
local function CollectBlueGear()
    if collectBusy then return end
    collectBusy = true
    task.spawn(function()
        pcall(function()
            if not getHighestPoint() then
                local dealer = DetectNpc("Advanced Fruit Dealer")
                if dealer and dealer:FindFirstChild("HumanoidRootPart") then
                    toTarget(dealer.HumanoidRootPart.CFrame)
                    task.wait(2)
                end
            end

            local gear = getBlueGear()
            if gear and not gear.CanCollide and gear.Transparency ~= 1 then
                local hrp = getHRP()
                if hrp and hrp:FindFirstChild("Agility") then
                    hrp.Agility:Destroy()
                end
                toTarget(gear.CFrame)
                task.wait(2)
            elseif gear and gear.Transparency == 1 then
                local high = getHighestPoint()
                local hrp = getHRP()
                if high and hrp then
                    local targetCF = high.CFrame * CFrame.new(0, 211.88, 0)
                    if (targetCF.Position - hrp.Position).Magnitude > 10 then
                        toTarget(targetCF)
                        task.wait(3)
                    else
                        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
                        LocalPlayer.CameraMode = Enum.CameraMode.Classic
                        local startT = tick()
                        repeat
                            task.wait()
                            pcall(function()
                                local cam = Workspace.CurrentCamera
                                cam.CFrame = CFrame.new(
                                    cam.CFrame.Position,
                                    Lighting:GetMoonDirection() + cam.CFrame.Position
                                )
                            end)
                        until tick() - startT >= 3

                        VirtualInputManager:SendKeyEvent(true, "T", false, game)
                        task.wait(0.5)
                        VirtualInputManager:SendKeyEvent(false, "T", false, game)

                        if not CheckAbility() and hrp and not hrp:FindFirstChild("Agility") then
                            pcall(function()
                                local fx = ReplicatedStorage.FX.Agility:Clone()
                                fx.Parent = hrp
                                fx.Enabled = false
                            end)
                        end
                        task.wait(1.5)
                    end
                end
            end
        end)
        collectBusy = false
    end)
end

-- ========== BOAT ==========
local function checkBoat()
    local playerName = LocalPlayer.Name
    local boats = Workspace:FindFirstChild("Boats")
    if not boats then return nil end
    for _, b in ipairs(boats:GetChildren()) do
        if b:IsA("Model") and b:FindFirstChild("Owner") and tostring(b.Owner.Value) == playerName then
            if b:FindFirstChild("Humanoid") and b.Humanoid.Value > 0 then
                return b
            end
        end
    end
    return nil
end

local function noclipBoat(boat)
    if not boat then return end
    for _, v in ipairs(boat:GetDescendants()) do
        if v:IsA("BasePart") and v.CanCollide then
            v.CanCollide = false
        end
    end
end

local function clearSeaRocks()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") then
            local n = obj.Name:lower()
            if n:find("rock") or n:find("boulder") or n:find("obstacle") then
                pcall(function() obj:Destroy() end)
            end
        end
    end
end

local sailingActive = false
local sailingBoat = nil
local sailingTarget = nil

local function sailTo(targetCFrame, speed)
    speed = speed or 350
    local boat = checkBoat()
    if not boat then return false end
    local seat = boat:FindFirstChild("VehicleSeat")
    if not seat then return false end

    sailingBoat = boat
    sailingTarget = targetCFrame
    sailingActive = true
    noclipBoat(boat)

    if not seat:FindFirstChild("MirageSail_Att") then
        local att = Instance.new("Attachment")
        att.Name = "MirageSail_Att"
        att.Parent = seat
        local lv = Instance.new("LinearVelocity")
        lv.Name = "MirageSail_LV"
        lv.Attachment0 = att
        lv.RelativeTo = Enum.ActuatorRelativeTo.World
        lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        lv.ForceLimitsEnabled = false
        lv.VectorVelocity = Vector3.zero
        lv.Parent = seat
        local ao = Instance.new("AlignOrientation")
        ao.Name = "MirageSail_AO"
        ao.Attachment0 = att
        ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
        ao.RigidityEnabled = true
        ao.Parent = seat
    end

    if sailingBoat._sailConn then sailingBoat._sailConn:Disconnect() end
    local lv = seat:FindFirstChild("MirageSail_LV")
    local ao = seat:FindFirstChild("MirageSail_AO")
    if not lv or not ao then return false end

    sailingBoat._sailConn = RunService.PreSimulation:Connect(function(dt)
        if not sailingActive or not sailingBoat or not sailingTarget then return end
        if not sailingBoat.Parent or not seat.Parent then
            sailingActive = false
            if sailingBoat._sailConn then sailingBoat._sailConn:Disconnect() end
            return
        end
        local pos = seat.Position
        local delta = sailingTarget.Position - pos
        local dist = delta.Magnitude
        if dist < 50 then
            sailingActive = false
            if sailingBoat._sailConn then sailingBoat._sailConn:Disconnect() end
            lv.VectorVelocity = Vector3.zero
            return
        end
        local flat = Vector3.new(delta.X, 0, delta.Z)
        local dir = flat.Magnitude > 1 and flat.Unit or Vector3.new(0, 0, -1)
        local step = speed * dt
        local targetPos = dist <= step and sailingTarget.Position or (pos + delta * (step / dist))
        local rotCF = CFrame.lookAt(Vector3.zero, dir, Vector3.new(0, 1, 0))
        seat.AssemblyLinearVelocity = Vector3.zero
        seat.AssemblyAngularVelocity = Vector3.zero
        seat.CFrame = rotCF + targetPos
    end)
    return true
end

local function stopSail()
    sailingActive = false
    if sailingBoat and sailingBoat._sailConn then
        pcall(function() sailingBoat._sailConn:Disconnect() end)
        sailingBoat._sailConn = nil
    end
    if sailingBoat then
        local seat = sailingBoat:FindFirstChild("VehicleSeat")
        if seat then
            local lv = seat:FindFirstChild("MirageSail_LV")
            if lv then lv.VectorVelocity = Vector3.zero end
        end
    end
    sailingBoat = nil
    sailingTarget = nil
end

-- ========== UI ==========
local Window = Library:CreateWindow {
    Title = "Mirage Island Tools",
    SubTitle = "Night engine + BananaCat RaceV4",
    Theme = "Dark",
    Size = UDim2.fromOffset(530, 420),
    ToggleKeybind = Enum.KeyCode.RightControl,
}

local Tab = Window:CreateTab("Mirage", "", 1)

local currentAction = "Idle"
local function setStatus(text) currentAction = text end

local liveStatus = Tab:CreateParagraph { Title = "Live Status", Content = currentAction }

Tab:CreateSection("Mirage Island Tools")

Tab:CreateButton {
    Title = "Lụm Bánh Răng (Blue Gear)",
    Description = "Banana logic: check gear state → lụm hoặc ngắm trăng+T",
    Callback = function()
        if not isAlive() then notify("Mirage Tools", "Player dead"); return end
        setStatus("CollectBlueGear")
        CollectBlueGear()
    end,
}

Tab:CreateButton {
    Title = "Tele Đến Fruit Dealer",
    Description = "Bay đến Advanced Fruit Dealer",
    Callback = function()
        if not isAlive() then notify("Mirage Tools", "Player dead"); return end
        local npc = DetectNpc("Advanced Fruit Dealer")
        if not npc or not npc:FindFirstChild("HumanoidRootPart") then
            notify("Mirage Tools", "Không tìm thấy Fruit Dealer"); return
        end
        setStatus("Tele Fruit Dealer")
        toTarget(npc.HumanoidRootPart.CFrame * CFrame.new(0, 0, 5))
    end,
}

Tab:CreateButton {
    Title = "Tele Đến Mirage Island",
    Description = "Bay đến Mirage Island (nếu đã spawn)",
    Callback = function()
        if not isAlive() then notify("Mirage Tools", "Player dead"); return end
        local mirageLoc = getMirageLocation()
        if not mirageLoc then
            notify("Mirage Tools", "Mirage Island chưa spawn"); return
        end
        setStatus("Tele Mirage")
        toTarget(mirageLoc.CFrame)
    end,
}

Tab:CreateButton {
    Title = "Tele Temple of Time",
    Description = "Bay tới Temple of Time prompt",
    Callback = function()
        if not isAlive() then notify("Mirage Tools", "Player dead"); return end
        local temple = GetTempleOfTime()
        local prompt = temple and temple:FindFirstChild("Prompt")
        if prompt and prompt:IsA("BasePart") then
            setStatus("Tele Temple Prompt")
            toTarget(prompt.CFrame)
        else
            setStatus("Tele Temple Entrance")
            toTarget(TEMPLE_ENTRANCE_CF)
        end
    end,
}

Tab:CreateButton {
    Title = "Pull Lever V4",
    Description = "Gạt cần trong Temple of Time (RaceV4 quest)",
    Callback = function()
        if not isAlive() then notify("Mirage Tools", "Player dead"); return end
        setStatus("PullLeverV4")
        local ok = PullLeverV4()
        if not ok then
            notify("Mirage Tools", "Pull Lever fail - check items/state")
        end
    end,
}

local autoFindRunning = false
Tab:CreateToggle {
    Title = "Tự Động Tìm Mirage Island",
    Description = "Sea3 → check items → RaceV4 → pull lever → sail tìm Mirage",
    Default = false,
    Callback = function(state)
        autoFindRunning = state
        if not state then
            setStatus("Auto Find stopped")
            stopSail()
            return
        end
        notify("Mirage Tools", "Auto Find started")
        task.spawn(function()
            local function abort(msg)
                setStatus(msg)
                notify("Mirage Tools", msg)
                autoFindRunning = false
                stopSail()
            end

            while autoFindRunning do
                pcall(function()
                    if not isAlive() then task.wait(1) return end

                    local sea = getCurrentSea()
                    if sea ~= "Sea3" then
                        setStatus("Chuyển Sea3 (hiện: " .. tostring(sea) .. ")")
                        travelToSea("Sea3")
                        task.wait(5)
                        return
                    end

                    if not hasMirrorFractal() then
                        abort("Thiếu Mirror Fractal (Dough King drop)"); return
                    end
                    if not hasValkyrieHelm() then
                        abort("Thiếu Valkyrie Helm (Rip Indra drop)"); return
                    end

                    local ok, action = RaceV4Step()
                    if not ok then
                        if action == "missing_items" then
                            abort("Thiếu items"); return
                        end
                        task.wait(2)
                        return
                    end

                    if action == "began" or action == "continued" or action == "fired_prompt" then
                        setStatus("RaceV4: " .. action)
                        task.wait(2)
                        return
                    end
                    if action == "teleporting" or action == "to_temple" or action == "to_lever" then
                        setStatus("RaceV4: " .. action)
                        task.wait(2)
                        return
                    end
                    if action == "unknown_progress" then
                        setStatus("RaceV4 state unknown")
                        task.wait(3)
                        return
                    end

                    if getMysticIsland() then
                        if CheckClockTime() == "Night" then
                            setStatus("Mirage + Night → CollectBlueGear")
                            CollectBlueGear()
                            task.wait(3)
                            if CheckAbility() then
                                setStatus("Đã có Ability V4 - hoàn thành!")
                                notify("Mirage Tools", "Có Ability V4 rồi!")
                                autoFindRunning = false
                            end
                        else
                            setStatus("Mirage + Day → bay highest point")
                            local high = getHighestPoint()
                            local hrp = getHRP()
                            if high and hrp then
                                local targetCF = high.CFrame * CFrame.new(0, 211.88, 0)
                                if (targetCF.Position - hrp.Position).Magnitude > 10 then
                                    toTarget(targetCF)
                                end
                            end
                        end
                        return
                    end

                    local boat = checkBoat()
                    local hrp = getHRP()
                    if not hrp then task.wait(0.5) return end

                    if not boat or (boat.VehicleSeat.Position - hrp.Position).Magnitude >= 4000 then
                        if (BOAT_DEALER_CF.Position - hrp.Position).Magnitude > 8 then
                            setStatus("Bay đến Boat Dealer")
                            toTarget(BOAT_DEALER_CF)
                        else
                            setStatus("Mua PirateBrigade")
                            pcall(function() CommF_:InvokeServer("BuyBoat", "PirateBrigade") end)
                            task.wait(3)
                        end
                    else
                        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                        if not hum.Sit then
                            setStatus("Ngồi lên thuyền")
                            toTarget(boat.VehicleSeat.CFrame, true)
                            task.wait(1)
                        else
                            noclipBoat(boat)
                            setStatus("Sail ra biển tìm Mirage")
                            task.spawn(function()
                                while autoFindRunning and sailingActive do
                                    pcall(clearSeaRocks)
                                    task.wait(0.5)
                                end
                            end)
                            sailTo(SEA3_FAR_CF, 350)
                            task.wait(3)
                        end
                    end
                end)
                task.wait(0.5)
            end
        end)
    end,
}

Tab:CreateSection("Settings")

local antiAfkEnabled = true
Tab:CreateToggle {
    Title = "Anti-AFK",
    Default = true,
    Callback = function(state)
        antiAfkEnabled = state
        setStatus(state and "Anti-AFK ON" or "Anti-AFK OFF")
    end,
}

local noFogEnabled = false
Tab:CreateToggle {
    Title = "No Fog",
    Default = false,
    Callback = function(state)
        noFogEnabled = state
        if state then
            pcall(function()
                Lighting.FogEnd = 100000
                Lighting.FogStart = 100000
                for _, v in ipairs(Lighting:GetDescendants()) do
                    if v:IsA("Atmosphere") or v:IsA("BlurEffect") then v:Destroy() end
                end
                for _, v in ipairs(Workspace:GetDescendants()) do
                    if v:IsA("Atmosphere") or v:IsA("FogEffect") then
                        pcall(function() v:Destroy() end)
                    end
                end
            end)
        else
            pcall(function()
                Lighting.FogEnd = 600
                Lighting.FogStart = 0
            end)
        end
    end,
}

task.spawn(function()
    while task.wait(5) do
        if noFogEnabled then
            pcall(function()
                if Lighting.FogEnd < 100000 then Lighting.FogEnd = 100000 end
                if Lighting.FogStart < 100000 then Lighting.FogStart = 100000 end
                for _, v in ipairs(Lighting:GetDescendants()) do
                    if (v:IsA("Atmosphere") or v:IsA("BlurEffect")) and v.Parent then
                        v:Destroy()
                    end
                end
            end)
        end
    end
end)

Tab:CreateSection("Help")
Tab:CreateParagraph {
    Title = "Hướng dẫn",
    Content = "UI: RightCtrl ẩn/hiện\n- Auto Find: Sea3 → items → RaceV4 → pull lever → sail\n- Lụm gear: banana logic (check transparency)\n- Pull Lever: gạt cần Temple of Time",
}

LocalPlayer.Idled:Connect(function()
    if not antiAfkEnabled then return end
    pcall(function()
        VirtualUser:Button2Down(Vector2.new(0, 0), Workspace.CurrentCamera.CFrame)
        task.wait(1)
        VirtualUser:Button2Up(Vector2.new(0, 0), Workspace.CurrentCamera.CFrame)
    end)
end)

-- ========== Main loop ==========
task.spawn(function()
    while task.wait(0.5) do
        pcall(function()
            local mystic = getMysticIsland()
            local mirage = getMirageLocation()
            local gear = getBlueGear()
            local sea = getCurrentSea()
            local boat = checkBoat()
            local moveState = "Idle"
            local genv = getgenv()
            if genv.__MirageMove and genv.__MirageMove.GetState then
                local ok, st = pcall(genv.__MirageMove.GetState)
                if ok then moveState = st end
            end

            local lines = {}
            table.insert(lines, currentAction)
            table.insert(lines, "")
            table.insert(lines, "Sea: " .. tostring(sea))
            table.insert(lines, "Move: " .. tostring(moveState))
            table.insert(lines, "Boat: " .. (boat and "✓" or "✗"))
            table.insert(lines, "Mirror Fractal: " .. (hasMirrorFractal() and "✓" or "✗"))
            table.insert(lines, "Valkyrie Helm: " .. (hasValkyrieHelm() and "✓" or "✗"))
            table.insert(lines, "Ability V4: " .. (CheckAbility() and "✓" or "✗"))
            table.insert(lines, "RaceV4: " .. CheckAcientOneStatus())
            table.insert(lines, "Time: " .. CheckClockTime())
            table.insert(lines, "Mirage: " .. ((mystic or mirage) and "✓" or "✗"))
            table.insert(lines, "Blue Gear: " .. (gear and "✓" or "✗"))
            if gear then
                table.insert(lines, "  Transparency: " .. tostring(gear.Transparency))
            end

            if liveStatus and liveStatus.SetContent then
                liveStatus:SetContent(table.concat(lines, "\n"))
            end
        end)
    end
end)

notify("Mirage Tools", "v3 loaded. RightCtrl to toggle UI.")
