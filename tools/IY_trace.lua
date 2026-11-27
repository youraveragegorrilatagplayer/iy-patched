-- Loads the patched Infinite Yield with plugin tracing on, and reports which plugin
-- was loading when watched things change. Output goes to the F9 console; search [TRACE].
_G.IY_TRACE_PLUGINS = true
_G.IY_CURRENT_PLUGIN = "(before any plugin)"
local loadingDone = false

local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

local function report(what)
    local phase = loadingDone and "after IY finished loading; last plugin was" or "WHILE loading"
    print(("[TRACE] %s  <- %s: %s"):format(what, phase, tostring(_G.IY_CURRENT_PLUGIN)))
end

-- Roblox's own chat fades constantly; watching it just floods the log.
local IGNORE = { Chat = true, BubbleChat = true, Freecam = true }
-- Properties that change all the time and never cause a gray screen.
local NOISY = { AbsolutePosition = true, AbsoluteSize = true, AbsoluteRotation = true,
                AbsoluteCanvasSize = true, AbsoluteWindowSize = true, CanvasPosition = true,
                TextBounds = true, TextFits = true, ContentText = true, GuiState = true,
                Text = true, TextTransparency = true, TextStrokeTransparency = true }
local MAX_PER_PROP = 3   -- stop logging a property after this many changes on one object

local function watchObj(o)
    local counts = {}
    o.Changed:Connect(function(prop)
        if NOISY[prop] then return end
        counts[prop] = (counts[prop] or 0) + 1
        if counts[prop] > MAX_PER_PROP then return end
        local ok, val = pcall(function() return o[prop] end)
        report(("%s.%s -> %s"):format(o:GetFullName(), prop, ok and tostring(val) or "?"))
    end)
end

local function watchGui(sg)
    if not sg:IsA("LayerCollector") or IGNORE[sg.Name] then return end
    report("PlayerGui got " .. sg.ClassName .. " '" .. sg.Name .. "' Enabled=" .. tostring(sg.Enabled))
    watchObj(sg)
    for _, d in ipairs(sg:GetDescendants()) do watchObj(d) end
    sg.DescendantAdded:Connect(function(d)
        report("added " .. d.ClassName .. " '" .. d.Name .. "' into " .. d.Parent:GetFullName())
        watchObj(d)
    end)
    sg.DescendantRemoving:Connect(function(d)
        report("removed " .. d.ClassName .. " '" .. d.Name .. "' from " .. sg.Name)
    end)
end
for _, c in ipairs(pg:GetChildren()) do watchGui(c) end
pg.ChildAdded:Connect(watchGui)

-- Watch the character for a single limb joint being removed (the arm bug).
local function watchCharacter(char)
    char.DescendantRemoving:Connect(function(d)
        if d:IsA("Motor6D") and char.Parent then
            report("character lost " .. d.ClassName .. " '" .. d.Name .. "' (character still alive)")
        end
    end)
end
if lp.Character then watchCharacter(lp.Character) end
lp.CharacterAdded:Connect(watchCharacter)

loadstring(readfile("IY_patched.lua"))()
loadingDone = true
print("[TRACE] IY finished loading. Last plugin: " .. tostring(_G.IY_CURRENT_PLUGIN))
