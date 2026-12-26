-- Client-VM safe linked Lua modifiers for Boss Enigma (Package 5 §10.1, §10.3, §10.5).
-- STRICTLY ZERO require() calls; arena bounds & parameters passed via AddNewModifier kv.
-- Verified Valve API enums/callbacks match tools/schemas/dota_modifier_api.json.

local function clampCourt(x, y, cx, cy, lim)
 local clampedX = math.max(cx - lim, math.min(cx + lim, x))
 local clampedY = math.max(cy - lim, math.min(cy + lim, y))
 return clampedX, clampedY
end

local function isWalkable(pos)
 if not GridNav then return true end
 if GridNav.IsTraversable and not GridNav:IsTraversable(pos) then return false end
 if GridNav.IsBlocked and GridNav:IsBlocked(pos) then return false end
 return true
end

local function snapGround(pos, unit)
 if GetGroundHeight then
  pos.z = GetGroundHeight(pos, unit)
 end
 return pos
end

local function releaseHorizontal(mod, parent)
 if IsServer() and mod.ownsMotion then
  mod.ownsMotion = false
  if parent and not parent:IsNull() and parent.RemoveHorizontalMotionController then
   parent:RemoveHorizontalMotionController(mod)
  end
 end
end

-- =========================================================================
-- 1. Linear Malefice Debuff (§10.1): strictly 2 triggers, each stuns, damages,
--    and pushes 300u away from Enigma's CURRENT position at that trigger moment.
-- =========================================================================
modifier_wc_enigma_malefice_debuff = class({})
function modifier_wc_enigma_malefice_debuff:IsHidden() return false end
function modifier_wc_enigma_malefice_debuff:IsDebuff() return true end
function modifier_wc_enigma_malefice_debuff:IsPurgable() return true end
function modifier_wc_enigma_malefice_debuff:GetTexture() return "enigma_malefice" end

function modifier_wc_enigma_malefice_debuff:OnCreated(kv)
 if not IsServer() then return end
 self.dmg = tonumber(kv and kv.damage) or 115
 self.stun = tonumber(kv and kv.stun) or 0.75
 self.tickRate = math.max(0.1, tonumber(kv and kv.tick_rate) or 1.8)
 self.maxTicks = math.max(1, math.floor(tonumber(kv and kv.ticks) or 2))
 self.pushDist = tonumber(kv and kv.push_dist) or 300
 self.pushDur = math.max(0.05, tonumber(kv and kv.push_dur) or 0.25)
 self.centerX = tonumber(kv and kv.center_x) or 0
 self.centerY = tonumber(kv and kv.center_y) or 0
 self.courtLimit = math.max(400, tonumber(kv and kv.court_limit) or 2780)
 self.ticksDone = 0
 self:TriggerProc()
 if self.ticksDone < self.maxTicks then
  self:StartIntervalThink(self.tickRate)
 end
end

function modifier_wc_enigma_malefice_debuff:OnRefresh(kv)
 if not IsServer() then return end
 self:OnCreated(kv)
end

function modifier_wc_enigma_malefice_debuff:OnIntervalThink()
 if not IsServer() then return end
 self:TriggerProc()
end

function modifier_wc_enigma_malefice_debuff:TriggerProc()
 if not IsServer() then return end
 if (self.ticksDone or 0) >= (self.maxTicks or 2) then
  self:StartIntervalThink(-1)
  self:Destroy()
  return
 end
 local parent = self:GetParent()
 local caster = self:GetCaster()
 if not parent or parent:IsNull() or not parent:IsAlive()
  or not caster or caster:IsNull() or not caster:IsAlive() then
  self:StartIntervalThink(-1)
  self:Destroy()
  return
 end
 self.ticksDone = (self.ticksDone or 0) + 1
 if ApplyDamage then
  ApplyDamage({
   victim = parent,
   attacker = caster,
   damage = self.dmg or 115,
   damage_type = DAMAGE_TYPE_MAGICAL,
  })
 end
 if not parent:IsNull() and parent:IsAlive() and parent.AddNewModifier then
  parent:AddNewModifier(caster, nil, "modifier_stunned", { duration = self.stun or 0.75 })
  local pPos = parent:GetAbsOrigin()
  local cPos = caster:GetAbsOrigin()
  local dx = (pPos.x or 0) - (cPos.x or 0)
  local dy = (pPos.y or 0) - (cPos.y or 0)
  local len = math.sqrt(dx * dx + dy * dy)
  if len > 0.001 then
   dx, dy = dx / len, dy / len
  else
   local fwd = caster.GetForwardVector and caster:GetForwardVector() or nil
   dx = (fwd and fwd.x) or 1
   dy = (fwd and fwd.y) or 0
   local fl = math.sqrt(dx * dx + dy * dy)
   if fl > 0.001 then dx, dy = dx / fl, dy / fl else dx, dy = 1, 0 end
  end
  parent:AddNewModifier(caster, nil, "modifier_wc_enigma_malefice_push", {
   duration = self.pushDur or 0.25,
   dir_x = dx,
   dir_y = dy,
   distance = self.pushDist or 300,
   center_x = self.centerX or 0,
   center_y = self.centerY or 0,
   court_limit = self.courtLimit or 2780,
  })
 end
 if self.ticksDone >= (self.maxTicks or 2) then
  self:StartIntervalThink(-1)
 end
end

-- =========================================================================
-- 2. Smooth Horizontal Knockback for Malefice (§10.1): ~0.25s slide,
--    clamped to arena court bounds, zero teleportation, FindClearSpace on end.
-- =========================================================================
modifier_wc_enigma_malefice_push = class({})
function modifier_wc_enigma_malefice_push:IsHidden() return true end
function modifier_wc_enigma_malefice_push:IsDebuff() return true end
function modifier_wc_enigma_malefice_push:IsPurgable() return false end

function modifier_wc_enigma_malefice_push:OnCreated(kv)
 if not IsServer() then return end
 local parent = self:GetParent()
 if not parent or parent:IsNull() then return end
 local dx = tonumber(kv and kv.dir_x) or 1
 local dy = tonumber(kv and kv.dir_y) or 0
 local len = math.sqrt(dx * dx + dy * dy)
 if len > 0.001 then dx, dy = dx / len, dy / len else dx, dy = 1, 0 end
 self.distance = math.max(0, tonumber(kv and kv.distance) or 300)
 self.duration = math.max(0.05, tonumber(kv and kv.duration) or 0.25)
 self.centerX = tonumber(kv and kv.center_x) or 0
 self.centerY = tonumber(kv and kv.center_y) or 0
 self.courtLimit = math.max(400, tonumber(kv and kv.court_limit) or 2780)
 self.startPos = parent:GetAbsOrigin()
 local tx, ty = clampCourt(
  self.startPos.x + dx * self.distance,
  self.startPos.y + dy * self.distance,
  self.centerX, self.centerY, self.courtLimit
 )
 self.targetPos = Vector(tx, ty, self.startPos.z or 0)
 self.elapsed = 0
 if not self.ownsMotion and self.ApplyHorizontalMotionController then
  self.ownsMotion = self:ApplyHorizontalMotionController()
 end
end

function modifier_wc_enigma_malefice_push:OnRefresh(kv)
 if not IsServer() then return end
 self:OnCreated(kv)
end

function modifier_wc_enigma_malefice_push:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if not me or me:IsNull() or not me:IsAlive() then
  self:Destroy()
  return
 end
 self.elapsed = (self.elapsed or 0) + math.max(0, dt or 0)
 local frac = math.min(1, self.elapsed / (self.duration or 0.25))
 -- Smooth ease-out curve: fast initial impulse settling gently at 300u.
 local eased = 1 - (1 - frac) * (1 - frac)
 local nx = self.startPos.x + (self.targetPos.x - self.startPos.x) * eased
 local ny = self.startPos.y + (self.targetPos.y - self.startPos.y) * eased
 nx, ny = clampCourt(nx, ny, self.centerX, self.centerY, self.courtLimit)
 local nextPos = Vector(nx, ny, self.startPos.z or 0)
 if not isWalkable(nextPos) then
  self:Destroy()
  return
 end
 snapGround(nextPos, me)
 me:SetAbsOrigin(nextPos)
 if frac >= 1 then
  self:Destroy()
 end
end

function modifier_wc_enigma_malefice_push:OnHorizontalMotionInterrupted()
 self.ownsMotion = false
 if IsServer() then self:Destroy() end
end

function modifier_wc_enigma_malefice_push:OnDestroy()
 if not IsServer() then return end
 local parent = self:GetParent()
 releaseHorizontal(self, parent)
 if parent and not parent:IsNull() and parent:IsAlive() and FindClearSpaceForUnit then
  FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
 end
end

-- =========================================================================
-- 3. Moving Black Hole Vortex Dummy Mover (§10.3): carries ONE persistent
--    enigma_blackhole.vpcf (PATTACH_ABSORIGIN_FOLLOW) smoothly to courtLimit.
-- =========================================================================
modifier_wc_enigma_bh_mover = class({})
function modifier_wc_enigma_bh_mover:IsHidden() return true end
function modifier_wc_enigma_bh_mover:IsPurgable() return false end

function modifier_wc_enigma_bh_mover:CheckState()
 return {
  [MODIFIER_STATE_NO_HEALTH_BAR] = true,
  [MODIFIER_STATE_UNSELECTABLE] = true,
  [MODIFIER_STATE_INVULNERABLE] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end

function modifier_wc_enigma_bh_mover:OnCreated(kv)
 if not IsServer() then return end
 local dx = tonumber(kv and kv.dir_x) or 1
 local dy = tonumber(kv and kv.dir_y) or 0
 local len = math.sqrt(dx * dx + dy * dy)
 if len > 0.001 then dx, dy = dx / len, dy / len else dx, dy = 1, 0 end
 self.dirX = dx
 self.dirY = dy
 self.speed = math.max(0, tonumber(kv and kv.speed) or 145)
 self.centerX = tonumber(kv and kv.center_x) or 0
 self.centerY = tonumber(kv and kv.center_y) or 0
 self.courtLimit = math.max(400, tonumber(kv and kv.court_limit) or 2780)
 self.reachedBoundary = false
 if self.ApplyHorizontalMotionController then
  self.ownsMotion = self:ApplyHorizontalMotionController()
 end
end

function modifier_wc_enigma_bh_mover:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if not me or me:IsNull() or self.reachedBoundary then
  self:Destroy()
  return
 end
 local cur = me:GetAbsOrigin()
 local step = self.speed * math.max(0, dt or 0)
 local rawX = cur.x + self.dirX * step
 local rawY = cur.y + self.dirY * step
 local hitBound = math.abs(rawX - self.centerX) >= self.courtLimit
  or math.abs(rawY - self.centerY) >= self.courtLimit
 local nx, ny = clampCourt(rawX, rawY, self.centerX, self.centerY, self.courtLimit)
 local nextPos = Vector(nx, ny, cur.z or 0)
 if hitBound then
  snapGround(nextPos, me)
  me:SetAbsOrigin(nextPos)
  self.reachedBoundary = true
  local cb = me.wcOnBoundary
  if type(cb) == "function" then pcall(cb) end
  self:Destroy()
  return
 end
 if not isWalkable(nextPos) then
  -- Stay on last walkable cell rather than crossing blocked terrain.
  return
 end
 snapGround(nextPos, me)
 me:SetAbsOrigin(nextPos)
end

function modifier_wc_enigma_bh_mover:OnHorizontalMotionInterrupted()
 self.ownsMotion = false
end

function modifier_wc_enigma_bh_mover:OnDestroy()
 if not IsServer() then return end
 releaseHorizontal(self, self:GetParent())
end

-- =========================================================================
-- 4. Moving Black Hole Victim Pull (§10.3): smooth drag toward live moving
--    vortex dummy. Hidden so modifier_wc_enigma_blackhole_pull remains the
--    single visible debuff icon (compatibility with existing tests & HUD).
-- =========================================================================
modifier_wc_enigma_bh_victim = class({})
function modifier_wc_enigma_bh_victim:IsHidden() return true end
function modifier_wc_enigma_bh_victim:IsDebuff() return true end
function modifier_wc_enigma_bh_victim:IsPurgable() return false end

function modifier_wc_enigma_bh_victim:CheckState()
 return {
  [MODIFIER_STATE_STUNNED] = true,
  [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
 }
end

function modifier_wc_enigma_bh_victim:DeclareFunctions()
 return { MODIFIER_PROPERTY_OVERRIDE_ANIMATION }
end

function modifier_wc_enigma_bh_victim:GetOverrideAnimation()
 return ACT_DOTA_FLAIL
end

function modifier_wc_enigma_bh_victim:OnCreated(kv)
 if not IsServer() then return end
 self:ApplyParams(kv)
 if not self.ownsMotion and self.ApplyHorizontalMotionController then
  self.ownsMotion = self:ApplyHorizontalMotionController()
 end
end

function modifier_wc_enigma_bh_victim:OnRefresh(kv)
 if not IsServer() then return end
 self:ApplyParams(kv)
end

function modifier_wc_enigma_bh_victim:ApplyParams(kv)
 local entIdx = tonumber(kv and kv.vortex_ent)
 if entIdx and EntIndexToHScript then
  self.vortexEnt = EntIndexToHScript(entIdx)
 end
 self.pullSpeed = math.max(0, tonumber(kv and kv.pull_speed) or 240)
 self.radius = math.max(50, tonumber(kv and kv.radius) or 420)
 self.centerX = tonumber(kv and kv.center_x) or 0
 self.centerY = tonumber(kv and kv.center_y) or 0
 self.courtLimit = math.max(400, tonumber(kv and kv.court_limit) or 2780)
end

function modifier_wc_enigma_bh_victim:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if not me or me:IsNull() or not me:IsAlive() then
  self:Destroy()
  return
 end
 local vortex = self.vortexEnt
 if not vortex or vortex:IsNull() then
  self:Destroy()
  return
 end
 local cur = me:GetAbsOrigin()
 local vPos = vortex:GetAbsOrigin()
 local dx = vPos.x - cur.x
 local dy = vPos.y - cur.y
 local dist = math.sqrt(dx * dx + dy * dy)
 if dist > (self.radius or 420) + 40 then
  self:Destroy()
  return
 end
 if dist <= 40 then return end
 local step = math.min(dist - 40, (self.pullSpeed or 240) * math.max(0, dt or 0))
 local nx, ny = clampCourt(
  cur.x + (dx / dist) * step,
  cur.y + (dy / dist) * step,
  self.centerX or 0, self.centerY or 0, self.courtLimit or 2780
 )
 local nextPos = Vector(nx, ny, cur.z or 0)
 if not isWalkable(nextPos) then return end
 snapGround(nextPos, me)
 me:SetAbsOrigin(nextPos)
end

function modifier_wc_enigma_bh_victim:OnHorizontalMotionInterrupted()
 self.ownsMotion = false
 if IsServer() then self:Destroy() end
end

function modifier_wc_enigma_bh_victim:OnDestroy()
 if not IsServer() then return end
 local parent = self:GetParent()
 releaseHorizontal(self, parent)
 if parent and not parent:IsNull() and parent:IsAlive() and FindClearSpaceForUnit then
  FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
 end
end

-- =========================================================================
-- 5. Scepter Gravity Pull During Eidolon Merge (§10.5): wide 2500u pull,
--    ~150 u/s resistible speed, ZERO damage, ZERO stun/root/silence/lock!
-- =========================================================================
modifier_wc_enigma_scepter_pull = class({})
function modifier_wc_enigma_scepter_pull:IsHidden() return false end
function modifier_wc_enigma_scepter_pull:IsDebuff() return true end
function modifier_wc_enigma_scepter_pull:IsPurgable() return false end
function modifier_wc_enigma_scepter_pull:GetTexture() return "enigma_black_hole" end

-- Strictly NO CheckState disables: heroes can freely walk, cast, and resist.

function modifier_wc_enigma_scepter_pull:OnCreated(kv)
 if not IsServer() then return end
 self:ApplyParams(kv)
 if not self.ownsMotion and self.ApplyHorizontalMotionController then
  self.ownsMotion = self:ApplyHorizontalMotionController()
 end
end

function modifier_wc_enigma_scepter_pull:OnRefresh(kv)
 if not IsServer() then return end
 self:ApplyParams(kv)
end

function modifier_wc_enigma_scepter_pull:ApplyParams(kv)
 self.pullSpeed = math.max(0, tonumber(kv and kv.pull_speed) or 150)
 self.radius = math.max(100, tonumber(kv and kv.radius) or 2500)
 self.centerX = tonumber(kv and kv.center_x) or 0
 self.centerY = tonumber(kv and kv.center_y) or 0
 self.courtLimit = math.max(400, tonumber(kv and kv.court_limit) or 2780)
end

function modifier_wc_enigma_scepter_pull:UpdateHorizontalMotion(me, dt)
 if not IsServer() then return end
 if not me or me:IsNull() or not me:IsAlive() then
  self:Destroy()
  return
 end
 local caster = self:GetCaster()
 if not caster or caster:IsNull() or not caster:IsAlive() then
  self:Destroy()
  return
 end
 local cur = me:GetAbsOrigin()
 local cPos = caster:GetAbsOrigin()
 local dx = cPos.x - cur.x
 local dy = cPos.y - cur.y
 local dist = math.sqrt(dx * dx + dy * dy)
 if dist > (self.radius or 2500) then
  self:Destroy()
  return
 end
 if dist <= 80 then return end
 local step = math.min(dist - 80, (self.pullSpeed or 150) * math.max(0, dt or 0))
 local nx, ny = clampCourt(
  cur.x + (dx / dist) * step,
  cur.y + (dy / dist) * step,
  self.centerX or 0, self.centerY or 0, self.courtLimit or 2780
 )
 local nextPos = Vector(nx, ny, cur.z or 0)
 if not isWalkable(nextPos) then return end
 snapGround(nextPos, me)
 me:SetAbsOrigin(nextPos)
end

function modifier_wc_enigma_scepter_pull:OnHorizontalMotionInterrupted()
 self.ownsMotion = false
 if IsServer() then self:Destroy() end
end

function modifier_wc_enigma_scepter_pull:OnDestroy()
 if not IsServer() then return end
 releaseHorizontal(self, self:GetParent())
end
