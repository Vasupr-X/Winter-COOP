if not IsServer() then
    modifier_wc_trace = class({})
    function modifier_wc_trace:IsHidden() return true end
    return
end
require("winter.trace")
