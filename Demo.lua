-- MeizuLibrary v3.6 - Roblox Studio Test Demo
-- Setup:
-- 1) Put MeizuLibrary_NoirLuxe_OpposedPanels_v3.6.lua in a ModuleScript
--    named "MeizuLibrary" inside ReplicatedStorage.
-- 2) Put this file in a LocalScript under StarterPlayer > StarterPlayerScripts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local moduleScript = ReplicatedStorage:WaitForChild("MeizuLibrary")

local ok, Library = pcall(require, moduleScript)
if not ok then
    warn("[MeizuLibrary Demo] Could not load module:", Library)
    return
end

if type(Library) ~= "table" or type(Library.ShowDemo) ~= "function" then
    warn("[MeizuLibrary Demo] Module loaded, but ShowDemo() was not found.")
    return
end

local success, windowOrError = pcall(function()
    return Library:ShowDemo({
        Title = "MeizuLibrary v3.6",
        Theme = "Dark",
    })
end)

if not success then
    warn("[MeizuLibrary Demo] UI creation failed:", windowOrError)
    return
end

local Window = windowOrError
print("[MeizuLibrary Demo] Loaded successfully.")

-- Quick visual checks: toast notification and window toggle.
task.delay(1, function()
    if Library and type(Library.Notify) == "function" then
        Library:Notify({
            Title = "MeizuLibrary",
            Content = "Demo đã khởi chạy thành công! Hãy thử các tab và thành phần giao diện.",
            Type = "success",
            Duration = 4,
        })
    end
end)

