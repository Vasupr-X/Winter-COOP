-- Frozen UI & Server-Client Contract for Playtest Package 4 (Client & Server safe)
-- Single source of truth for CustomNetTables names, key prefixes, and CustomGameEventManager events.

local C = {}

C.NET_TABLES = {
  RUN  = "winter_run",
  HUD  = "winter_hud",
  SHOP = "winter_shop",
}

C.NET_KEYS = {
  RUN_STATE = "state",
  PLAYER_PREFIX = "p_",
}

function C.playerKey(pid)
  return C.NET_KEYS.PLAYER_PREFIX .. tostring(tonumber(pid) or 0)
end

-- Client -> Server events (all enforce PlayerID ownership, pause, phase & anti-spam guards on server)
C.EVENTS_C2S = {
  SHOP_PURCHASE      = "wc_shop_purchase",       -- { section="columns"|"specials", slotIndex=1..N, targetItemUid?, targetSocketIdx? }
  SHOP_REROLL        = "wc_shop_reroll",         -- {}
  SHOP_TOGGLE_LOCK   = "wc_shop_toggle_lock",    -- { section="columns"|"specials", slotIndex=1..N }
  SHOP_BUY_HEART     = "wc_shop_buy_heart",      -- {}
  SHOP_SELL_ITEM     = "wc_shop_sell_item",      -- { itemUid="it_1" }
  SHOP_OPEN_CLOSE    = "wc_shop_open_close",     -- { open=0|1 }
  NPC_ACTION         = "wc_npc_action",          -- { npcId, action, itemUid?, socketIdx?, dealId?, stars?, amount?, direction?, double?, cost? }
  SNOWFLAKE_SOCKET   = "wc_snowflake_socket",    -- { stashUid="st_1", targetItemUid="it_1" }
  VOID_LOAN_TAKE     = "wc_void_loan_take",      -- { amount? }
  COMMON_GIFT_ACTION = "wc_common_gift_action",  -- { action="consume_rune"|"heritage_upgrade", targetItemUid? }
  UI_REQUEST_SYNC    = "wc_ui_request_sync",     -- {}
}

-- Legacy C2S events registered outside ui_sync.lua (e.g. gifts.lua)
C.EVENTS_LEGACY_C2S = {
  BH_MIX             = "winter_mix",             -- { part=1|2|3 } (Jinada 3-sector poison wheel FIFO in gifts.lua)
  BH_WHEEL_STATE     = "wc_bh_wheel_state",      -- { open=0|1 } (suppresses accidental Jinada Quickcast/autocast while W is held)
}

-- Server -> Client events
C.EVENTS_S2C = {
  FEEDBACK   = "wc_ui_feedback",                 -- { category="shop"|"loan"|"snowflake"|"gift"|"npc", ok=0|1, reason="", message="" }
  NPC_STATE  = "wc_npc_state",                   -- { nearbyNpc="", inShopRange=0|1, shopId="", modalOpen=0|1, activeNpc="", npcData={} }
  SHOP_MODAL = "wc_shop_modal",                  -- { open=0|1, shopId="", inShopRange=0|1 }
}

C.LIMITS = {
  ANTI_SPAM_SEC = 0.15,
  MAX_SLOT_INDEX = 16,
  MAX_HEARTS = 5,
  HEART_COST = 800,
}

return C
