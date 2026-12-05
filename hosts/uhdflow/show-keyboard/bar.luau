--!nonstrict
local runtimeDir = noctalia.getenv("XDG_RUNTIME_DIR")

local function isKeyboardActive()
    return runtimeDir ~= nil and noctalia.fileExists(runtimeDir .. "/@keyboardDirectory@")
end

function onIpc(event)
    if event == "refresh" then
        barWidget.setVisible(isKeyboardActive())
    end
end

function onClick()
    if isKeyboardActive() then
        noctalia.runAsync({ "@systemctl@", "--user", "kill", "--kill-whom=main", "--signal=SIGRTMIN", "@keyboardService@" })
    end
end

barWidget.setGlyph("keyboard")
barWidget.setTooltip("Toggle Keyboard")
barWidget.setVisible(isKeyboardActive())
