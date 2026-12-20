-- Fresh wallpaper patch for KOReader on Kindle.
-- Downloads the hourly Leeds weather + HKD FX dashboard PNG
-- (rendered by apharmduk/kindle-dashboard GitHub Actions)
-- on KOReader start, on wake-up, and on Wi-Fi connect,
-- so the sleep screen shows the latest fetched image.
-- Adapted from https://koreader.rssfriends.com/ (field-tested pattern).
local UIManager = require("ui/uimanager")
local NetworkMgr = require("ui/network/manager")

local IMG = "/mnt/us/wallpaper.png"
local URL = "https://apharmduk.github.io/kindle-dashboard/dashboard.png"

local function fetch()
    if not NetworkMgr:isConnected() then return false end
    os.execute('(TMP="' .. IMG .. '.tmp.$$"; '
        .. 'curl -sS -k --max-time 60 -o "$TMP" "' .. URL .. '?t=$(date +%s)" '
        .. '&& mv "$TMP" "' .. IMG .. '"; rm -f "$TMP") >/dev/null 2>&1 &')
    return true
end

local function fetchWithRetry()
    if not fetch() then
        UIManager:scheduleIn(30, fetch)
    end
end

UIManager:scheduleIn(30, fetchWithRetry)

-- Also refetch every 15 minutes while KOReader stays open,
-- so a long reading session still picks up new images.
local function periodic()
    fetch()
    UIManager:scheduleIn(900, periodic)
end
UIManager:scheduleIn(900, periodic)

local orig_check = NetworkMgr.connectivityCheck
function NetworkMgr:connectivityCheck(...)
    UIManager:unschedule(fetch)
    UIManager:scheduleIn(15, fetch)
    return orig_check(self, ...)
end

local orig_broadcast = UIManager.broadcastEvent
function UIManager:broadcastEvent(event)
    if event and event.handler == "onResume" then
        UIManager:unschedule(fetchWithRetry)
        UIManager:scheduleIn(20, fetchWithRetry)
    end
    return orig_broadcast(self, event)
end
