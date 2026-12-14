-- SPDX-License-Identifier: GPL-2.0-or-later
-- Error reports. Catching and keeping them, and the report window, are
-- BazLib's shared error reports (Libs/BazShared.lua), which every Baz addon
-- carries: whichever copy is newest catches for all of them, so each error
-- is recorded once. BazShared loads just before this file, so errors in the
-- rest of BazBars' start-up are caught too.
--
-- BazBars keeps /bb errors, and hands over the reports it saved itself
-- before (BazBarsDevDB) the first time it loads.
local _, private = ...
local Errors = private.BazShared.Errors

BazBars.DevErrors = {
    Capture = function(_, message, stack, kind, count) return Errors:Capture(message, stack, kind, count) end,
    Command = function(_, args) return Errors:Command(args, "BazBars") end,
    Clear = function() Errors:Clear() end,
}

Errors:Register("BazBars", {
    title = "BazBars",
    version = function() return BazBars.VERSION end,
    command = "/bb errors",
    print = function(text) BazBars:Print(text) end,
    legacy = "BazBarsDevDB",
    onClear = function()
        BazBars._loginErrors = {}
        BazBars._loginErrorsTold = nil
    end,
})
