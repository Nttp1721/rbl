--[[
    MEIZU LIBRARY 3.9 - GITHUB DEMO RUNNER
    Replace the repository's lib.lua with MeizuLibrary_NoirLuxe_OpposedPanels_v4.0.lua first.
    Then run this file in an environment that supports game:HttpGet and loadstring.
]]

local LIBRARY_URL = "https://raw.githubusercontent.com/Nttp1721/rbl/refs/heads/main/lib.lua"

local function reportError(title, message)
    warn(("[Meizu Demo] %s\n%s"):format(title, tostring(message)))
end

local loaded, result = pcall(function()
    local source = game:HttpGet(LIBRARY_URL)
    assert(type(source) == "string" and #source > 0, "GitHub returned an empty source")
    assert(type(loadstring) == "function", "loadstring is not supported in this environment")
    local chunk, compileError = loadstring(source)
    assert(type(chunk) == "function", compileError or "Could not compile lib.lua")
    return chunk()
end)

if not loaded then
    reportError("Could not load lib.lua", result)
    return
end

local Library = result
assert(type(Library) == "table", "lib.lua did not return a library table")
assert(type(Library.ShowDemo) == "function", "This lib.lua does not expose ShowDemo()")

local ok, demo = xpcall(function()
    return Library:ShowDemo({
        Title = "MeizuLibrary v" .. tostring(Library.Version or "?") .. " | Demo",
        Theme = "Dark",
    })
end, debug.traceback)

if not ok then
    reportError("ShowDemo failed", demo)
    return
end

print("[Meizu Demo] Loaded version:", Library.Version or "unknown")
print("[Meizu Demo] Demo window created:", demo ~= nil)

if type(Library.Notify) == "function" then
    pcall(function()
        Library:Notify({
            Title = "Meizu Demo",
            Content = "Library loaded. Test Elements, Display and Feedback.",
            Type = "success",
            Duration = 5,
        })
    end)
end
