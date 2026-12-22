const fs=require('fs'),assert=require('assert')
for(const p of ['addon_game_mode.lua','modifier_wc_trace.lua','winter/mode_cfg.lua','winter/dev.lua','winter/gifts.lua','winter/trace.lua','winter/encounters/events.lua','winter/encounters/objects.lua','winter/encounters/boss_phase.lua','winter/encounters/world_state.lua','winter/encounters/director_api.lua','winter/encounters/scripted_controller.lua','winter/encounters/registry.lua','winter/encounters/manager.lua','winter/encounters/check_encounters.lua','winter/encounters/common.lua','winter/encounters/normal_modifiers.lua','wc_encounters.lua','winter/encounters/classic_test_tools.lua','winter/encounters/mechanical_cfg.lua','winter/encounters/mechanical_modifiers.lua','winter/encounters/mechanical.lua','winter/encounters/check_mechanical.lua','wc_mechanical.lua','winter/encounters/bears.lua','winter/encounters/trolls.lua','winter/encounters/stone.lua','winter/encounters/winged.lua','winter/encounters/forest.lua','winter/encounters/meepo.lua','winter/encounters/pack_all.lua','winter/encounters/check_all_encounters.lua','wc_test_tools.lua','winter/test_tools_modifiers.lua','winter/test_tools.lua','winter/check_test_tools.lua','wc_pack.lua','winter/pack.lua','winter/pack_common.lua','winter/pack_config.lua','winter/pack_sven.lua','winter/pack_beast.lua','winter/pack_tech.lua','winter/arena.lua','winter/check_pack.lua','winter/wardrobe.lua','wc_second.lua','winter/partners.lua','winter/second.lua','winter/second_lich.lua','winter/second_pudge.lua','winter/second_drow.lua','winter/second_lycan.lua','winter/second_cfg.lua','winter/combat.lua','wc_third.lua','winter/check_gifts.lua','winter/third_cfg.lua','winter/hunter.lua','winter/swordsman.lua','winter/third.lua','winter/roster.lua','winter/bane.lua','winter/earth_spirit.lua','winter/faceless_void.lua','winter/chen.lua','winter/roster_cfg.lua','winter/mages.lua','winter/support.lua','winter/assassin.lua','winter/potions.lua','winter/momentum.lua','winter/companions.lua','winter/modes.lua','winter/rays.lua','winter/waves.lua','winter/lab.lua','winter/synthesis.lua','winter/catalog.lua','wc_roster.lua']){
 const s=fs.readFileSync(__dirname+'/game/dota_addons/winter_coop/scripts/vscripts/'+p,'utf8').replace(/"(?:[^"\\]|\\.)*"|--[^\n]*/g,'')
 const stack=[]
 for(const [w] of s.matchAll(/\b(?:function|if|do|end)\b|[(){}\[\]]/g)){
 if(['end',')','}',']'].includes(w))assert.equal(stack.pop(),w,p)
 else stack.push({'(':')','{':'}','[':']'}[w]||'end')
 }
 assert.equal(stack.length,0,p)
 console.log('balanced',p)
}


