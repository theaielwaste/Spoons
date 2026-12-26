--- === DockFollow ===
---
--- Automatically moves the macOS Dock to the monitor with the focused window.
---
--- When focus moves to a window on a different screen, DockFollow briefly moves the mouse pointer to the bottom-center edge of that screen so macOS shows the Dock there, then restores the pointer to its previous position.
---
--- Download: [https://github.com/Hammerspoon/Spoons/raw/master/Spoons/DockFollow.spoon.zip](https://github.com/Hammerspoon/Spoons/raw/master/Spoons/DockFollow.spoon.zip)

local obj = {}
obj.__index = obj

-- Metadata
obj.name = "DockFollow"
obj.version = "1.0"
obj.author = "Andrew Bell"
obj.homepage = "https://github.com/theaielwaste/DockFollow.spoon"
obj.license = "MIT - https://opensource.org/licenses/MIT"

--- DockFollow.logger
--- Variable
--- Logger object used within the Spoon. Can be accessed to set the default log level for the messages coming from the Spoon.
obj.logger = hs.logger.new("DockFollow")

--- DockFollow.moveDelay
--- Variable
--- Number of seconds to wait at the bottom edge of the screen before pushing the pointer 1px further down. Defaults to `0.15`.
obj.moveDelay = 0.15

--- DockFollow.restoreDelay
--- Variable
--- Number of seconds to wait after pushing the pointer 1px further down before restoring the original mouse position. Defaults to `0.05`.
obj.restoreDelay = 0.05

obj.windowFilter = nil
obj.lastScreenID = nil
obj.timers = {}

local function cancelTimers(self)
    for _, timer in ipairs(self.timers) do
        timer:stop()
    end
    self.timers = {}
end

--- DockFollow:start()
--- Method
--- Starts watching for window focus changes and moves the Dock to the screen of the focused window when focus moves to a different monitor. If DockFollow is already running, it is stopped and started again.
---
--- Parameters:
---  * None
---
--- Returns:
---  * The DockFollow object
function obj:start()
    if self.windowFilter then
        self:stop()
    end

    self.lastScreenID = nil
    self.windowFilter = hs.window.filter.new()
    self.windowFilter:subscribe(hs.window.filter.windowFocused, function(win)
        if not win then return end
        local screen = win:screen()
        if not screen then return end

        local screenID = screen:id()
        -- Only trigger if focus moved to a different monitor
        if screenID ~= self.lastScreenID then
            self.lastScreenID = screenID

            -- Save current mouse position
            local originalMousePos = hs.mouse.absolutePosition()
            local frame = screen:fullFrame()

            -- Target the bottom-center edge of the active window's screen
            local bottomEdge = {
                x = frame.x + (frame.w / 2),
                y = frame.y + frame.h - 1
            }

            -- Briefly move mouse to the edge to summon the Dock, then restore
            cancelTimers(self)
            hs.mouse.absolutePosition(bottomEdge)
            local moveTimer = hs.timer.doAfter(self.moveDelay, function()
                -- Push 1px further down to ensure macOS registers the edge hit
                hs.mouse.absolutePosition({ x = bottomEdge.x, y = frame.y + frame.h })
                local restoreTimer = hs.timer.doAfter(self.restoreDelay, function()
                    hs.mouse.absolutePosition(originalMousePos)
                end)
                table.insert(self.timers, restoreTimer)
            end)
            table.insert(self.timers, moveTimer)
        end
    end)

    return self
end

--- DockFollow:stop()
--- Method
--- Stops watching for window focus changes, cancels any pending pointer restore, and resets the remembered screen.
---
--- Parameters:
---  * None
---
--- Returns:
---  * The DockFollow object
function obj:stop()
    if self.windowFilter then
        self.windowFilter:unsubscribeAll()
        self.windowFilter = nil
    end
    cancelTimers(self)
    self.lastScreenID = nil
    return self
end

return obj
