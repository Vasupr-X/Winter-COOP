-- Encounter definition registry.
-- Registers the existing alpha trials from winter.run without duplicating their data,
-- and provides a clean registration point for future normal rooms and boss encounters.
local Registry={
 definitions={},
 order={},
}

-- Register an encounter definition:
-- def = {
--   id (string), title (string), kind ("normal"|"boss"),
--   pool? (table of unit kinds), captain? (string), captainAt? (number),
--   duration? (number), startCount? (number), reinforce? (number),
--   interval? (number), minInterval? (number), cap? (number),
--   limits? ({ maxTotalEnemies?, perKindCap? }),
--   reinforcements? ({ enabled, baseCount, interval, minInterval, cap, pool }),
--   onStart? (fn(manager, state)),
--   onTick? (fn(manager, state, dt, world)),
--   onCleanup? (fn(manager, state, reason)),
--   meta? (table)
-- }
function Registry.register(def)
 assert(type(def)=="table" and type(def.id)=="string","Registry.register requires table with string id")
 if not Registry.definitions[def.id] then
  Registry.order[#Registry.order+1]=def.id
 end
 Registry.definitions[def.id]=def
 return def
end

function Registry.get(id)
 return Registry.definitions[id]
end

function Registry.list(kind)
 local out={}
 for i=1,#Registry.order do
  local def=Registry.definitions[Registry.order[i]]
  if def and (not kind or def.kind==kind) then out[#out+1]=def end
 end
 return out
end

-- Adapt an existing Run.trials entry into a normalized encounter definition.
function Registry.fromTrial(trial,roundIndex)
 if not trial then return nil end
 local id=trial.id or trial.kind or ("trial_"..tostring(roundIndex or 0))
 local existing=Registry.definitions[id]
 if existing then return existing end
 return {
  id=id,
  title=trial.title or id,
  kind=trial.boss and "boss" or "normal",
  pool=trial.pool or {},
  captain=trial.captain,
  captainAt=trial.captainAt,
  duration=trial.duration,
  trial=trial,
  meta={roundIndex=roundIndex},
 }
end

function Registry.registerDefaults(runModule)
 local R=runModule or require("winter.run")
 for i,trial in ipairs(R.trials or {}) do
  local id=trial.id or trial.kind or ("trial_"..i)
  Registry.register({
   id=id,
   title=trial.title or id,
   kind=trial.boss and "boss" or "normal",
   pool=trial.pool or {},
   captain=trial.captain,
   captainAt=trial.captainAt,
   duration=trial.duration,
   trial=trial,
   meta={roundIndex=i,source="winter.run"},
  })
 end
end

return Registry
