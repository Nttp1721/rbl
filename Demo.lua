--[[
    MEIZU LIBRARY - GITHUB DEMO RUNNER
    Loads the user's current library from GitHub and opens its built-in demo.

    Demo includes:
      Toggle, Slider, Dropdown, MultiDropdown, Segmented, Stepper,
      Input, Keybind, ColorPicker, Paragraph, Label, Progress, Button,
      Notifications, Dialog, plus the library's Settings tab.

    This is a UI-only test. It does not automate gameplay or perform game actions.
]]

local LIBRARY_URL = "https://raw.githubusercontent.com/Nttp1721/rbl/refs/heads/main/Lib.lua"

local function reportError(title, message)
    warn(("[Meizu Demo] %s\n%s"):format(title, tostring(message)))
end

-- Download and execute the current library source.
local loadOK, LibraryOrError = pcall(function()
    local source = game:HttpGet(LIBRARY_URL)
    assert(type(source) == "string" and #source > 0, "GitHub returned an empty library source")

    local compiler = loadstring
    assert(type(compiler) == "function", "This environment does not support loadstring")

    local chunk, compileError = compiler(source)
    assert(type(chunk) == "function", compileError or "Could not compile library source")
    return chunk()
end)

if not loadOK then
    reportError("Could not load MeizuLibrary from GitHub", LibraryOrError)
    return
end

local Library = LibraryOrError
if type(Library) ~= "table" then
    reportError("Invalid library result", "The GitHub file did not return a library table")
    return
end

if type(Library.ShowDemo) ~= "function" then
    reportError("Demo API not found", "This library version does not expose Library:ShowDemo()")
    return
end

-- Open the library's built-in component showcase.
local demoOK, WindowOrError = xpcall(function()
    return Library:ShowDemo({
        Title = "MeizuLibrary v" .. tostring(Library.Version or "?") .. " | Demo",
        Theme = "Dark",
    })
end, debug.traceback)

if not demoOK then
    reportError("ShowDemo failed", WindowOrError)
    if type(Library.Notify) == "function" then
        pcall(function()
            Library:Notify({
                Title = "Demo Error",
                Content = "ShowDemo failed. Check the executor/Studio output for details.",
                Type = "error",
                Duration = 6,
            })
        end)
    end
    return
end

print("[Meizu Demo] Library loaded successfully:", Library.Version or "unknown")
print("[Meizu Demo] Built-in demo window created:", WindowOrError ~= nil)

-- Print a compact API/instance report for debugging.
if type(Library.Stats) == "function" then
    local statsOK, stats = pcall(function()
        return Library:Stats()
    end)
    if statsOK and type(stats) == "table" then
        print(("[Meizu Demo] Stats | Instances: %s | Tabs: %s | Flags: %s | UIStroke: %s"):
            format(tostring(stats.Instances or "?"), tostring(stats.Tabs or "?"),
                tostring(stats.Flags or "?"), tostring(stats.UIStroke or "?")))
    elseif not statsOK then
        reportError("Stats check failed", stats)
    end
end

if type(Library.Notify) == "function" then
    pcall(function()
        Library:Notify({
            Title = "Meizu Demo",
            Content = "Library loaded. Try the controls in Elements, Display and Feedback.",
            Type = "success",
            Duration = 5,
        })
    end)
end
