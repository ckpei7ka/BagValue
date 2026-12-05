-- Junk marks.
--
-- WoW Forever ships no junk API of its own: C_Item and C_Container expose no
-- function that reads or writes a junk mark, and the default bags do not mark
-- anything. The marks a player sees come from the bag addon, and the two bag
-- addons that can mark items on this client publish theirs:
--
--   EllesmereUI Bags  EUI_CategoryManager:IsJunk(itemID, quality)
--                     true for grey items (except quest items) and for every
--                     item marked with its Junk Marker; IsJunkMarkerEnabled()
--                     says whether the marker is on at all.
--   Dejunk            DejunkApi:IsJunk(bag, slot)
--                     its own filter: quality, user lists, TSM groups, ...
--
-- Both are plain globals the addons assign, so nothing has to be loaded as a
-- dependency: this file probes them when it is asked. EllesmereUI wins when
-- both are installed, because that is the bags window whose junk coins the
-- player actually sees. With neither installed, poor quality is the fallback
-- every vendor considers junk.
--
-- The addon only ever READS these; a mark is never changed from here.

local _, ns = ...

local function ellesmere()
    local cm = _G.EUI_CategoryManager
    if type(cm) ~= "table" or type(cm.IsJunk) ~= "function" then return nil end
    if type(cm.IsJunkMarkerEnabled) == "function" then
        local ok, enabled = pcall(cm.IsJunkMarkerEnabled, cm)
        if not ok or not enabled then return nil end
    end
    return cm
end

local function dejunk()
    local api = _G.DejunkApi
    if type(api) ~= "table" or type(api.IsJunk) ~= "function" then return nil end
    return api
end

-- Which mark counts right now: "ellesmere", "dejunk" or "quality", plus the
-- table to ask (nil for the fallback).
function ns.JunkProvider()
    local cm = ellesmere()
    if cm then return "ellesmere", cm end
    local api = dejunk()
    if api then return "dejunk", api end
    return "quality", nil
end

function ns.JunkSourceLabel(provider)
    if provider == "ellesmere" then return "EllesmereUI Bags" end
    if provider == "dejunk" then return "Dejunk" end
    return "Poor quality (no junk marker installed)"
end

-- True when the item sitting in bag/slot counts as junk right now. Never
-- throws: a provider that errors simply does not count the item.
function ns.IsJunkItem(info, bag, slot, provider, handle)
    if type(info) ~= "table" then return false end
    if provider == "ellesmere" and handle then
        local ok, junk = pcall(handle.IsJunk, handle, info.itemID, info.quality)
        return ok and junk == true
    elseif provider == "dejunk" and handle then
        local ok, junk = pcall(handle.IsJunk, handle, bag, slot)
        return ok and junk == true
    end
    return info.quality == 0
end

function ns.JunkCountText(count)
    count = ns.SafeNumber(count, 0) or 0
    if count == 1 then return "1 item" end
    return ("%d items"):format(count)
end

-- A mark came or went (or the Junk Marker was switched): rescan soon. The
-- hooks run after the addon's own method, so marking itself stays untouched.
-- Installed once, lazily, because both addons may load after this one.
local watching = false

function ns.WatchJunkChanges()
    if watching then return end
    watching = true
    local refresh = function()
        if ns.RequestRefresh then ns.RequestRefresh(0.2) end
    end

    local cm = _G.EUI_CategoryManager
    if type(cm) == "table" and type(cm.OnJunkChanged) == "function" and type(hooksecurefunc) == "function" then
        hooksecurefunc(cm, "OnJunkChanged", refresh)
    end

    local api = _G.DejunkApi
    if type(api) == "table" and type(api.AddListener) == "function" then
        pcall(api.AddListener, api, refresh)
    end
end
