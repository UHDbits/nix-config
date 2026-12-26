--!nonstrict
-- iio-niri keeps the lock itself, so ask it rather than tracking our own copy
-- (a restarted iio-niri comes back unlocked).
local iio = "@iioNiri@"
local locked = false

local function render()
  shortcut.setLabel(if locked then "Rotation Locked" else "Auto-Rotate")
  shortcut.setIcon("lock", "rotate-rectangle")
  shortcut.setActive(locked)
end

-- The reply's `response`, or nil if iio-niri isn't answering.
local function response(result)
  if result.exitCode ~= 0 then
    return nil
  end
  local reply = noctalia.json.decode(result.stdout)
  if type(reply) ~= "table" or reply.status ~= "ok" then
    return nil
  end
  return reply.response
end

local function refresh()
  noctalia.runAsync({ iio, "msg", "print-state" }, function(result)
    local state = response(result)
    locked = type(state) == "table" and state.lock_rotation == true
    render()
  end)
end

function onClick()
  -- Replies with the old value.
  noctalia.runAsync({ iio, "msg", "toggle-lock-rotation" }, function(result)
    local was = response(result)
    if was == nil then
      refresh()
      return
    end
    locked = not was
    render()
  end)
end

-- Sent when attaching or detaching the keyboard changes the lock.
function onIpc(event)
  if event == "refresh" then
    refresh()
  end
end

render()
refresh()
