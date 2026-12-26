-- Auto-executed by Source 2 Dota 2 on BOTH Server VM and Client VM.
-- Registers standalone Client-VM-safe custom Lua modifiers so Client and Server
-- always share identical LinkLuaModifier bindings before Activate() runs.

local ok, err = pcall(function()
 local lm = require("winter.link_modifiers")
 if type(lm) == "table" and lm.registerAll then
  lm.registerAll()
 end
end)
if not ok then
 print("[WC] ERROR addon_init link_modifiers: " .. tostring(err))
end
