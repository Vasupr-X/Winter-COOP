// Winter Coop Panorama UI (ES5-strict for Source 2 resourcecompiler/V8)
// Contract: scripts/vscripts/winter/ui_contract.lua

(function () {
  var NET_TABLES = {
    RUN: "winter_run",
    HUD: "winter_hud",
    SHOP: "winter_shop"
  };

  var NET_KEYS = {
    RUN_STATE: "state",
    PLAYER_PREFIX: "p_"
  };

  var EVENTS_C2S = {
    SHOP_PURCHASE: "wc_shop_purchase",
    SHOP_REROLL: "wc_shop_reroll",
    SHOP_TOGGLE_LOCK: "wc_shop_toggle_lock",
    SHOP_BUY_HEART: "wc_shop_buy_heart",
    SHOP_SELL_ITEM: "wc_shop_sell_item",
    SHOP_OPEN_CLOSE: "wc_shop_open_close",
    NPC_ACTION: "wc_npc_action",
    SNOWFLAKE_SOCKET: "wc_snowflake_socket",
    VOID_LOAN_TAKE: "wc_void_loan_take",
    COMMON_GIFT_ACTION: "wc_common_gift_action",
    UI_REQUEST_SYNC: "wc_ui_request_sync"
  };

  var EVENTS_S2C = {
    FEEDBACK: "wc_ui_feedback",
    NPC_STATE: "wc_npc_state",
    SHOP_MODAL: "wc_shop_modal"
  };

  var FALLBACK_CARDS = {
    chen: ["Покаяние при гибели", "Ветераны • десять существ", "Связь с союзником", "Барьер от избытка лечения"],
    faceless_void: ["Следы прошлого (солдаты MK)", "Свободный слот (R7)", "Зона времени (усиленная)", "Кредит (панель справа)"],
    earth_spirit: ["Удар статуей (спад до 44%)", "Каменный бильярд", "Полярность", "Перекат (+урон от камня)"],
    bane: ["Цепной кошмар", "Присвоение эффектов", "Галлюцинации", "Числовая симметрия"],
    rubick: ["Telekinesis • 25% при атаке на Rubick", "Fade Bolt • рост числа отскоков", "Концентрация • усиление без урона", "Spell Steal • синтез двух заклинаний"],
    puck: ["Сфера • 1-й обмен обновляет, далее нет", "Разлом • купол от снарядов", "Phase Shift • область", "Катушка • возврат в точку каста"],
    brewmaster: ["Thunder Clap • подброс и отдача", "Зелья • каждые 60 с", "Хмель • 10% защиты, 7 ударов", "Primal Split • оболочки 75/50/25%"],
    wisp: ["Tether • до 3 связей (150% деление)", "Spirits • один большой дух", "Equilibrium • Эмпатия 70/15/15", "Relocate • пара порталов"],
    batrider: ["Мазут • распространение огня", "Flamebreak • бомбардировка", "Firefly • полёт за здоровье", "Лассо • вращение и бросок"],
    templar_assassin: ["Refraction • случайная защита", "Meld • три копии", "Ловушки • псионические призмы", "Psi Blades • стена от реального spill"],
    pudge: ["Hook • альтернативное применение", "Rot • аура + газовый рывок/облако", "Devour • 4 места, +3 силы за 35 с", "Сынок • точный уровень и скиллы отца"],
    lycan: ["Howl • заразное бешенство", "Жертва волка • 40% HP (600r)", "Призрачные волки", "Feral Impulse • наскок (+бонус FI)"],
    lich: ["Frost Blast • векторный снежный ком", "Frost Shield • спасение один раз", "Chain Frost • шар-орбита у смерти цели", "Единая мана • единый синий ресурс"],
    sven: ["Storm Hammer • 4 отскока без доп. маны", "Great Cleave • волна каждый 3-й удар", "Warcry • атаки и мягкий проход", "Innate • броня ↔ сила атаки"],
    techies: ["Sticky Bomb • липучки вместо пуль", "Reactive Tazer • 7 растущих разрядов", "Blast Off! • курсор, стоп: -wc stop", "Proximity Mines • отброс к соседней мине"],
    primal_beast: ["Onslaught • разгон 400 → 950", "Trample • прыжок (3× урон + толчок)", "Rock Throw • веер из 6 (дальний 2-й отскок)", "Pulverize • 20% на один захват"],
    bounty_hunter: ["Сюрикен • раздвоение", "Jinada • смесь ядов", "Shadow Walk • критический удар", "Cheese • сыр за серию"],
    juggernaut: ["Blade Fury • кольцо-дуга с возвратом", "Blade Dance • три стойки", "Вард • импульс каждые 3 атаки союзника", "Omnislash • 4 заряда перемещения"],
    drow_ranger: ["Лёд • снеговик из 3 шаров (3 с)", "Gust • ледяная «П»-стена", "Multishot • скольжение назад", "Метки • крит 500% (только автоатака)"],
    silencer: ["Проклятие • лечение союзников", "Глефы • безмолвие", "Last Word • цепь 100/50/25% (кап 200%)", "Немая армия • +0.25с/300 (кап +1.5с)"]
  };

  var COMMON_GIFT_TITLES = {
    merchants_favor: "Благосклонность торговца",
    rune_stash: "Тайник рун",
    roomy_backpack: "Вместительный рюкзак",
    flawless: "Безупречность",
    panic_attack: "Паническая атака",
    heritage: "Наследство",
    guardian_golem: "Голем-хранитель",
    second_wind: "Второе дыхание"
  };

  var RARITY_LABELS = {
    common: "Обычная",
    rare: "Редкая",
    epic: "Эпическая",
    legendary: "Легендарная"
  };

  var RARITY_CLASSES = {
    common: "RarityCommon",
    rare: "RarityRare",
    epic: "RarityEpic",
    legendary: "RarityLegendary"
  };

  var RARITY_TEXT_CLASSES = {
    common: "RarityTextCommon",
    rare: "RarityTextRare",
    epic: "RarityTextEpic",
    legendary: "RarityTextLegendary"
  };

  var SPECIAL_LABELS = {
    snowflake: "СНЕЖИНКА",
    passive_amp: "УСИЛИТЕЛЬ",
    defect_remover: "ОЧИСТКА",
    shard: "SHARD",
    scepter: "SCEPTER"
  };

  var SPECIAL_GLYPHS = {
    snowflake: "❄",
    passive_amp: "▲",
    defect_remover: "✦",
    shard: "◈",
    scepter: "♛"
  };

  // Client state
  var boardState = null;
  var runNetState = null;
  var runState = null;
  var hudState = null;
  var shopState = null;
  var legacyGifts = null;

  function mergeRunStates() {
    var out = {};
    var k;
    if (runNetState && typeof runNetState === "object") {
      for (k in runNetState) {
        if (runNetState.hasOwnProperty(k)) {
          out[k] = runNetState[k];
        }
      }
    }
    if (boardState && typeof boardState === "object") {
      for (k in boardState) {
        if (boardState.hasOwnProperty(k)) {
          out[k] = boardState[k];
        }
      }
    }
    if (runNetState && typeof runNetState.act !== "undefined") {
      out.act = runNetState.act;
    }
    if (runNetState && typeof runNetState.testMode !== "undefined" && typeof out.test === "undefined") {
      out.test = runNetState.testMode;
    }
    runState = (boardState || runNetState) ? out : null;
  }
  var shopPanelOpen = false;
  var snowflakesPanelOpen = false;
  var selectedTargetItemUid = "";
  var npcState = { nearbyNpc: "", nearbyLabel: "", inShopRange: 0, shopId: "", modalOpen: 0, activeNpc: "", npcData: {} };
  var toastGen = 0;
  var shopFeedbackGen = 0;
  var sfFeedbackGen = 0;
  var npcFeedbackGen = 0;

  var EVENTS_LEGACY_C2S = {
    BH_MIX: "winter_mix",
    BH_WHEEL_STATE: "wc_bh_wheel_state"
  };

  var BH_WHEEL_NEUTRAL_RADIUS = 50;
  var BH_WHEEL_HOLD_DELAY_SEC = 0.15;
  var BH_WHEEL_KEEPALIVE_SEC = 2.0;
  var BH_WHEEL_W = 400;
  var BH_WHEEL_H = 300;
  var BH_WHEEL_HALF_W = 200;
  var BH_WHEEL_HALF_H = 150;
  var BH_WHEEL_MARGIN_PX = 8;
  var BH_DEFAULT_KEY_LABEL = "W";
  var BH_DEFAULT_KEY_CODE = 33;
  // UNVERIFIED_L3: Source 2 ButtonCode_t numeric mapping for GameUI.IsKeyDown().
  // Existing winter.js only assumed W=33; all other A-Z (11..36) and 0-9 (1..10)
  // codes require L3/L4 Dota 2 engine confirmation on live keyboard layouts.
  var BH_KEYCODE_MAP = {
    "0": 1, "1": 2, "2": 3, "3": 4, "4": 5, "5": 6, "6": 7, "7": 8, "8": 9, "9": 10,
    "A": 11, "B": 12, "C": 13, "D": 14, "E": 15, "F": 16, "G": 17, "H": 18, "I": 19,
    "J": 20, "K": 21, "L": 22, "M": 23, "N": 24, "O": 25, "P": 26, "Q": 27, "R": 28,
    "S": 29, "T": 30, "U": 31, "V": 32, "W": 33, "X": 34, "Y": 35, "Z": 36
  };
  var BH_POISON_INFO = {
    1: { shortLabel: "Урон", orbLabel: "УР", fullLabel: "Урон", tip: "Яд: Урон — 20% атаки/с в течение 4с за стак", cls: "BhOrb1" },
    2: { shortLabel: "Холод", orbLabel: "ХЛ", fullLabel: "Холод", tip: "Яд: Холод — -15% скорости передвижения и атаки на 4с за стак", cls: "BhOrb2" },
    3: { shortLabel: "Уязв.", orbLabel: "УЗ", fullLabel: "Уязвимость", tip: "Яд: Уязвимость — +10% получаемого урона на 4с за стак", cls: "BhOrb3" }
  };
  var bhOrbTips = ["", "", ""];

  // Existing interactive hero helpers
  var bhWheelEnabled = false;
  var bhWheelActive = false;
  var bhWheelOpenedBy = "";
  var bhWheelArmed = true;
  var bhWheelSector = 0;
  var lastQueuedSector = 0;
  var needsCenterForSame = false;
  var bhWheelNeedsCenterToStart = false;
  var bhWheelOrigin = null;
  var bhWheelPollScheduled = false;
  var bhWheelServerOpen = false;
  var bhWheelLastKeepaliveAt = 0;
  var bhKeyDownAt = 0;
  var bhKeyBlockedUntilRelease = false;
  var bhLastKeyLabel = BH_DEFAULT_KEY_LABEL;
  var aiming = null;
  var aimGen = 0;
  var previewing = false;
  var circles = [];

  // Lich Vital Mana native HUD & 60 FPS overhead bar state
  var lichHudScheduled = false;
  var lichHudGen = 0;
  var lichHudMode = "";
  var lichOrigHealthMana = null;
  var lichHealthManaHeroIdx = -1;
  var lichOrigManaPanels = [];
  var lichOrigImagePanels = [];
  var lichAbilityHeroIdx = -1;
  var lichLastPortraitEnt = -1;
  var lichHudPanelCache = {
    hudRoot: null,
    hudEls: null,
    healthMana: null,
    abRoot: null,
    slots: {}
  };
  var lichLocalBarState = { lastTickMaxHp: -1 };
  var lichAllyBarPool = {};
  var LICH_OVERHEAD_W = 106;
  var LICH_OVERHEAD_H = 10;
  var LICH_BAR_OFFSET_FALLBACK = 200; // UNVERIFIED_L3: fallback Z offset when Entities.GetHealthBarOffset unavailable.

  function getLocalPlayerId() {
    if (typeof Players !== "undefined" && typeof Players.GetLocalPlayer === "function") {
      var pid = Players.GetLocalPlayer();
      if (pid >= 0) {
        return pid;
      }
    }
    return 0;
  }

  function playerKey() {
    return NET_KEYS.PLAYER_PREFIX + String(getLocalPlayerId());
  }

  function asBool(v) {
    return v === true || v === 1 || v === "1" || v === "true";
  }

  function asNum(v, fallback) {
    var n = Number(v);
    if (isFinite(n)) {
      return n;
    }
    return fallback;
  }

  function toArray(x) {
    if (!x) {
      return [];
    }
    if (typeof x.length === "number" && x.length >= 0) {
      var copy = [];
      for (var i = 0; i < x.length; i++) {
        copy.push(x[i]);
      }
      return copy;
    }
    var keys = Object.keys(x).sort(function (a, b) {
      var na = Number(a);
      var nb = Number(b);
      if (isFinite(na) && isFinite(nb)) {
        return na - nb;
      }
      return a < b ? -1 : a > b ? 1 : 0;
    });
    var out = [];
    for (var j = 0; j < keys.length; j++) {
      if (x[keys[j]] !== null && typeof x[keys[j]] !== "undefined") {
        out.push(x[keys[j]]);
      }
    }
    return out;
  }

  function sendToServer(eventName, payload) {
    if (typeof GameEvents !== "undefined" && typeof GameEvents.SendCustomGameEventToServer === "function") {
      GameEvents.SendCustomGameEventToServer(eventName, payload || {});
    }
  }

  function prettifyItemName(name) {
    if (!name) {
      return "Предмет";
    }
    var s = String(name).replace(/^item_/, "");
    var parts = s.split("_");
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].length > 0) {
        parts[i] = parts[i].charAt(0).toUpperCase() + parts[i].slice(1);
      }
    }
    return parts.join(" ");
  }

  function normalizeHeroKey(raw) {
    if (!raw) {
      return "";
    }
    return String(raw).replace(/^npc_dota_hero_/, "");
  }

  function formatGold(n) {
    return String(Math.floor(asNum(n, 0))) + "g";
  }

  function setPanelVisible(id, flag) {
    var p = $(id);
    if (p) {
      p.visible = Boolean(flag);
    }
  }

  function clearPanel(p) {
    if (p && typeof p.RemoveAndDeleteChildren === "function") {
      p.RemoveAndDeleteChildren();
    }
  }

  function makeEl(type, parent, cls) {
    var el = $.CreatePanel(type, parent, "");
    if (cls) {
      var list = cls.split(" ");
      for (var i = 0; i < list.length; i++) {
        if (list[i]) {
          el.AddClass(list[i]);
        }
      }
    }
    return el;
  }

  function makeLabel(parent, text, cls) {
    var l = makeEl("Label", parent, cls);
    l.text = String(text === null || typeof text === "undefined" ? "" : text);
    return l;
  }

  function makeItemIcon(parent, itemName) {
    if (!itemName) {
      return null;
    }
    try {
      var img = makeEl("DOTAItemImage", parent, "ItemThumb");
      img.itemname = String(itemName);
      return img;
    } catch (err) {
      return null;
    }
  }

  function getCurrentGold() {
    if (shopState && typeof shopState.gold !== "undefined") {
      return Math.floor(asNum(shopState.gold, 0));
    }
    if (hudState && typeof hudState.gold !== "undefined") {
      return Math.floor(asNum(hudState.gold, 0));
    }
    return 0;
  }

  function getOwnedItems() {
    if (hudState && hudState.snowflakes && hudState.snowflakes.items) {
      return toArray(hudState.snowflakes.items);
    }
    return [];
  }

  function ensureValidSelectedItem() {
    var items = getOwnedItems();
    if (items.length === 0) {
      selectedTargetItemUid = "";
      return null;
    }
    for (var i = 0; i < items.length; i++) {
      if (String(items[i].uid || "") === selectedTargetItemUid) {
        return items[i];
      }
    }
    selectedTargetItemUid = String(items[0].uid || "");
    return items[0];
  }

  function getItemDisplayName(item) {
    if (!item) {
      return "";
    }
    return String(item.displayName || item.label || prettifyItemName(item.itemName || item.uid));
  }

  function cycleSelectedItem() {
    var items = getOwnedItems();
    if (items.length === 0) {
      selectedTargetItemUid = "";
      renderAll();
      return;
    }
    var idx = -1;
    for (var i = 0; i < items.length; i++) {
      if (String(items[i].uid || "") === selectedTargetItemUid) {
        idx = i;
        break;
      }
    }
    var next = items[(idx + 1) % items.length];
    selectedTargetItemUid = String(next.uid || "");
    renderAll();
  }

  function findFirstDefectSocketIndex(item) {
    if (!item || !item.sockets) {
      return 0;
    }
    var socks = toArray(item.sockets);
    for (var i = 0; i < socks.length; i++) {
      if (socks[i] && socks[i].defect) {
        return asNum(socks[i].index, i + 1);
      }
    }
    return 0;
  }

  function formatDefectText(defect) {
    if (!defect) {
      return "";
    }
    if (typeof defect === "string") {
      return defect;
    }
    var label = defect.label || defect.id || "Дефект";
    if (typeof defect.value !== "undefined" && defect.value !== null && defect.value !== "") {
      return String(label) + " (" + String(defect.value) + ")";
    }
    return String(label);
  }

  function formatSocketLine(sock) {
    if (!sock) {
      return { text: "Пустая ячейка", cls: "", defect: "", isNegative: false };
    }
    var kind = String(sock.kind || "");
    if (kind === "negative") {
      var negText = String(sock.label || "Негативный эффект");
      if (typeof sock.value !== "undefined" && sock.value !== null && sock.value !== "") {
        negText += " (" + String(sock.value) + ")";
      }
      return { text: negText, cls: "SocketNegative", defect: "Встроенный негативный эффект", isNegative: true };
    }
    var rarity = String(sock.rarity || "common");
    var rLabel = RARITY_LABELS[rarity] || rarity;
    var label = String(sock.label || sock.flakeId || "Снежинка");
    var txt = "❄ " + label + " [" + rLabel + "]";
    if (typeof sock.value !== "undefined" && sock.value !== null && sock.value !== "") {
      txt += " (" + String(sock.value) + ")";
    }
    return {
      text: txt,
      cls: RARITY_CLASSES[rarity] || "RarityCommon",
      defect: formatDefectText(sock.defect),
      isNegative: false
    };
  }

  function showToast(ok, message) {
    var toast = $("#Toast");
    var label = $("#ToastText");
    if (!toast || !label) {
      return;
    }
    toastGen += 1;
    var myGen = toastGen;
    label.text = String(message || (ok ? "Готово" : "Ошибка"));
    toast.SetHasClass("ToastOk", ok);
    toast.SetHasClass("ToastErr", !ok);
    toast.visible = true;
    $.Schedule(3.5, function () {
      if (myGen === toastGen && toast) {
        toast.visible = false;
      }
    });
  }

  function showInlineFeedback(panelId, isShop, ok, message) {
    var l = $(panelId);
    if (!l) {
      return;
    }
    var gen;
    if (isShop) {
      shopFeedbackGen += 1;
      gen = shopFeedbackGen;
    } else {
      sfFeedbackGen += 1;
      gen = sfFeedbackGen;
    }
    l.text = String(message || "");
    l.SetHasClass("Ok", ok);
    l.SetHasClass("Err", !ok);
    l.visible = Boolean(message);
    $.Schedule(3.5, function () {
      if ((isShop ? shopFeedbackGen : sfFeedbackGen) === gen && l) {
        l.visible = false;
      }
    });
  }

  // ------------------------------------------------------------------
  // 1. Center Run Board (preserved from winter_state + synced to winter_run)
  // ------------------------------------------------------------------
  function renderBoard(s) {
    if (!s) {
      return;
    }
    setPanelVisible("#Board", true);
    setPanelVisible("#Start", false);
    var revive = asNum(s.revive, 0);
    setPanelVisible("#Revive", revive > 0);
    $("#Revive").text = revive > 0 ? "Ближайшее возрождение через " + revive + " с" : "";
    $("#Chapter").text = "ЗИМНИЕ ИСПЫТАНИЯ   /   0" + asNum(s.round, 1);
    var titleMap = {
      test_idle: "Тестовая арена",
      won: "Победа команды",
      lost: "Команда пала"
    };
    $("#Title").text = titleMap[s.phase] || s.title || "";
    var taskMap = {
      test_idle: "Бой остановлен. Выберите босса в панели тестов.",
      lobby: "Встаньте на разные плиты  " + asNum(s.ready, 0) + " / " + asNum(s.count, 0),
      fight: asNum(s.returning, 0) === 1 ? "Бегите в открытую безопасную комнату!" : asNum(s.seconds, 0) + " с  •  Врагов " + asNum(s.left, 0),
      prepare: "До старта  •  " + asNum(s.seconds, 0) + " с",
      rest: "Передышка  •  " + asNum(s.seconds, 0) + " с",
      won: "Испытания завершены!",
      lost: "Возрождений не осталось"
    };
    $("#Task").text = taskMap[s.phase] || "";
    $("#Team").text = "В строю  " + asNum(s.alive, 0) + " / " + asNum(s.count, 0) + "      Ваши возрождения  " + asNum(s.lives, 0);
  }

  // ------------------------------------------------------------------
  // 2. Top Action Bar (#HudBar)
  // ------------------------------------------------------------------
  function renderHudBar() {
    var gold = getCurrentGold();
    var isRest = Boolean(runState && runState.phase === "rest");
    var serverShopOpen = Boolean(shopState && asBool(shopState.open));
    var shopBtn = $("#ShopToggle");
    if (shopBtn) {
      shopBtn.SetHasClass("Open", shopPanelOpen || serverShopOpen);
      shopBtn.SetHasClass("HintRest", isRest && !shopPanelOpen);
    }
    var shopLabel = $("#ShopToggleLabel");
    if (shopLabel) {
      shopLabel.text = isRest && !shopPanelOpen ? "Магазин • ОТДЫХ" : "Магазин";
    }
    var goldBadge = $("#ShopGoldBadge");
    if (goldBadge) {
      goldBadge.text = formatGold(gold);
    }

    var sfBtn = $("#SnowflakesToggle");
    if (sfBtn) {
      sfBtn.SetHasClass("Open", snowflakesPanelOpen);
    }
    var sfBadge = $("#SnowflakesBadge");
    if (sfBadge) {
      var sfObj = hudState && hudState.snowflakes ? hudState.snowflakes : null;
      var sfAgg = sfObj && sfObj.aggregate ? sfObj.aggregate : sfObj;
      var sfCount = sfAgg ? asNum(sfAgg.snowflakeCount, 0) : 0;
      var stashLen = sfObj ? toArray(sfObj.stash).length : 0;
      sfBadge.text = stashLen > 0 ? String(sfCount) + " (+" + String(stashLen) + ")" : String(sfCount);
    }
  }

  // ------------------------------------------------------------------
  // 3. Faceless Void G4 Loan Widget (#VoidLoanPanel)
  // ------------------------------------------------------------------
  function renderVoidLoan() {
    var panel = $("#VoidLoanPanel");
    if (!panel) {
      return;
    }
    var vl = hudState && hudState.voidLoan ? hudState.voidLoan : null;
    var show = Boolean(vl && asBool(vl.eligibleHero) && asBool(vl.giftEnabled));
    panel.visible = show;
    if (!show) {
      return;
    }
    var debt = asNum(vl.debt, 0);
    var maxAmount = asNum(vl.maxAmount, 0);
    var scars = asNum(vl.scars, 0);
    var cdMult = asNum(vl.cdMultPct, 100);
    var speedPct = asNum(vl.speedScalePct, 100);
    var canTake = asBool(vl.canTakeNow);

    $("#VoidLoanDebt").text = debt > 0 ? "Долг: " + formatGold(debt) : "Нет долга";
    $("#VoidLoanMax").text = "Лимит кредита: " + formatGold(maxAmount);
    $("#VoidLoanScars").text = "Шрамы: " + String(scars);
    $("#VoidLoanPenalty").text = "КД x" + String(Math.round(cdMult)) + "% · Скор. " + String(Math.round(speedPct)) + "%";
    var btn = $("#VoidLoanBtn");
    if (btn) {
      btn.enabled = canTake;
    }
    $("#VoidLoanBtnLabel").text = canTake ? "Взять кредит (" + formatGold(maxAmount) + ")" : "Взять кредит";
    var reasonText = !canTake && vl.reason ? String(vl.reason) : "";
    $("#VoidLoanReason").text = reasonText;
    setPanelVisible("#VoidLoanReason", reasonText !== "");
  }

  // ------------------------------------------------------------------
  // 4. Common Gifts Strip (#CommonGiftsBar)
  // ------------------------------------------------------------------
  function renderCommonGifts() {
    var bar = $("#CommonGiftsBar");
    if (!bar) {
      return;
    }
    var cg = hudState && hudState.commonGifts ? hudState.commonGifts : null;
    if (!cg) {
      bar.visible = false;
      return;
    }

    var itemsRaw = cg.items ? toArray(cg.items) : [];
    var activeRaw = itemsRaw.length > 0 ? itemsRaw : (cg.active ? cg.active : ((typeof cg.length === "number" || cg["1"]) ? cg : []));
    var active = toArray(activeRaw);
    var runeStash = toArray(cg.runeStash || (hudState && hudState.runeStash));
    var heritageCharges = asNum(cg.heritageCharges, asBool(cg.heritageAvailable) ? 1 : 0);
    if (cg.heritage && typeof cg.heritage === "object") {
      heritageCharges = asNum(cg.heritage.charges, asBool(cg.heritage.available) ? 1 : heritageCharges);
    }
    if (heritageCharges <= 0 && itemsRaw.length > 0) {
      for (var hi = 0; hi < itemsRaw.length; hi++) {
        if (itemsRaw[hi] && itemsRaw[hi].id === "heritage") {
          heritageCharges = asNum(itemsRaw[hi].charges, 0);
          break;
        }
      }
    }

    var show = active.length > 0 || runeStash.length > 0 || heritageCharges > 0;
    bar.visible = show;
    if (!show) {
      return;
    }

    var listEl = $("#CommonGiftsList");
    clearPanel(listEl);
    for (var i = 0; i < active.length; i++) {
      var g = active[i];
      var row = makeEl("Panel", listEl, "CgRow");
      var top = makeEl("Panel", row, "CgRowTop");
      var title = typeof g === "string" ? (COMMON_GIFT_TITLES[g] || g) : String(g.title || COMMON_GIFT_TITLES[g.id] || g.id || "Дар");
      makeLabel(top, title, "CgTitle");
      var metaParts = [];
      if (g && typeof g === "object") {
        var cdVal = typeof g.cooldownRemaining !== "undefined" ? asNum(g.cooldownRemaining, 0) : asNum(g.cooldown, 0);
        if (cdVal > 0) {
          metaParts.push("КД " + Math.ceil(cdVal) + "с");
        }
        if (typeof g.charges !== "undefined" && g.charges !== null && asNum(g.charges, 0) > 0) {
          metaParts.push("×" + String(asNum(g.charges, 0)));
        }
        if (asNum(g.stacks, 0) > 0) {
          metaParts.push("+" + String(asNum(g.stacks, 0)) + "%");
        } else if (asNum(g.amp, 0) > 0) {
          metaParts.push("+" + String(asNum(g.amp, 0)) + "%");
        }
      }
      if (metaParts.length > 0) {
        makeLabel(top, metaParts.join(" · "), "CgMeta");
      }
      if (g && typeof g === "object" && g.summary) {
        makeLabel(row, String(g.summary), "CgSummary");
      }
    }

    var hasRune = runeStash.length > 0;
    var runeBtn = $("#ConsumeRuneBtn");
    if (runeBtn) {
      runeBtn.visible = hasRune;
      runeBtn.enabled = hasRune;
      var firstRune = hasRune ? runeStash[0] : null;
      var runeName = firstRune ? (typeof firstRune === "string" ? firstRune : String(firstRune.label || firstRune.id || "руна")) : "";
      $("#ConsumeRuneLabel").text = hasRune ? "Использовать руну (" + runeStash.length + (runeName ? " · " + runeName : "") + ")" : "Использовать руну";
    }

    var selItem = ensureValidSelectedItem();
    var herBtn = $("#HeritageUpgradeBtn");
    var herHint = $("#HeritageHint");
    var hasHeritage = heritageCharges > 0;
    if (herBtn) {
      herBtn.visible = hasHeritage;
      herBtn.enabled = hasHeritage && Boolean(selItem);
      $("#HeritageUpgradeLabel").text = "Улучшить снежинку (Наследство ×" + String(heritageCharges) + ")";
    }
    if (herHint) {
      if (hasHeritage && selItem) {
        herHint.text = "Цель: " + getItemDisplayName(selItem);
        herHint.visible = true;
      } else if (hasHeritage) {
        herHint.text = "Выберите предмет в «Снежинки и статы»";
        herHint.visible = true;
      } else {
        herHint.visible = false;
      }
    }
  }

  // ------------------------------------------------------------------
  // 5. Personal Gifts Panel (#Gifts) — winter_hud.personalGifts primary, winter_gifts fallback
  // ------------------------------------------------------------------
  function bindGiftButton(idx) {
    var btn = $("#Gift" + idx);
    if (btn) {
      btn.SetPanelEvent("onactivate", function () {
        sendToServer("winter_action", { slot: idx });
      });
    }
  }

  function renderGifts() {
    var rawPg = hudState && hudState.personalGifts ? hudState.personalGifts : null;
    var pg = (rawPg && Object.keys(rawPg).length > 0) ? rawPg : null;
    var hero = "";
    var isLobby = Boolean(runState && runState.phase === "lobby");
    var realTestMode = false;
    var canToggleFlag = false;
    var statusText = "";
    var slots = [];

    if (pg) {
      if (typeof pg.length === "number" || (!pg.hero && !pg.flags && Object.keys(pg).length > 0 && pg["1"])) {
        slots = toArray(pg);
        hero = normalizeHeroKey((hudState && hudState.hero && (hudState.hero.name || hudState.hero.kind)) || (legacyGifts && legacyGifts.hero));
        realTestMode = Boolean((runState && (asBool(runState.test) || asBool(runState.testMode))) || (legacyGifts && asBool(legacyGifts.testMode)));
        statusText = (legacyGifts && legacyGifts.status) || "";
      } else {
        hero = normalizeHeroKey(pg.hero || (hudState && hudState.hero && (hudState.hero.name || hudState.hero.kind)) || (legacyGifts && legacyGifts.hero));
        realTestMode = asBool(pg.testMode) || Boolean(runState && (asBool(runState.test) || asBool(runState.testMode))) || Boolean(legacyGifts && asBool(legacyGifts.testMode));
        canToggleFlag = asBool(pg.canToggle);
        statusText = pg.status || (hudState && hudState.abilityState && hudState.abilityState.statusText) || (legacyGifts && legacyGifts.status) || "";
        if (pg.items || pg.slots) {
          var rawSlots = toArray(pg.items || pg.slots);
          for (var rsi = 0; rsi < rawSlots.length; rsi++) {
            var rs = rawSlots[rsi];
            if (!rs) {
              continue;
            }
            var slotNum = asNum(typeof rs.slot !== "undefined" ? rs.slot : rs.index, rsi + 1);
            var isEn = (typeof rs.enabled !== "undefined" ? asBool(rs.enabled) : asBool(rs.active)) ? 1 : 0;
            var isAvail = (typeof rs.cancelled !== "undefined" ? !asBool(rs.cancelled) : (typeof rs.available === "undefined" ? true : asBool(rs.available))) ? 1 : 0;
            slots.push({
              slot: slotNum,
              title: rs.title || rs.label || "",
              summary: rs.summary || "",
              enabled: isEn,
              available: isAvail
            });
          }
        } else if (typeof pg.flags !== "undefined") {
          var fStr = String(pg.flags);
          var fCards = FALLBACK_CARDS[hero] || [];
          for (var fi = 0; fi < Math.min(4, fCards.length); fi++) {
            slots.push({
              slot: fi + 1,
              title: fCards[fi],
              enabled: fStr.charAt(fi) === "1" ? 1 : 0,
              available: 1
            });
          }
        }
      }
    } else if (legacyGifts && FALLBACK_CARDS[legacyGifts.hero]) {
      hero = normalizeHeroKey(legacyGifts.hero);
      realTestMode = asBool(legacyGifts.testMode);
      statusText = legacyGifts.status || "";
      var lFlags = String(legacyGifts.flags || "");
      var lCards = FALLBACK_CARDS[hero];
      for (var li = 0; li < Math.min(4, lCards.length); li++) {
        slots.push({
          slot: li + 1,
          title: lCards[li],
          enabled: lFlags.charAt(li) === "1" ? 1 : 0,
          available: 1
        });
      }
    }

    var hasScepter = Boolean(hudState && hudState.hero && (asBool(hudState.hero.hasScepter) || asBool(hudState.hero.scepter)));
    var hasShard = Boolean(hudState && hudState.hero && (asBool(hudState.hero.hasShard) || asBool(hudState.hero.shard)));

    var panel = $("#Gifts");
    if (!panel) {
      return;
    }
    if (!hero && slots.length === 0 && !hasScepter && !hasShard) {
      panel.visible = false;
      return;
    }

    function flag(slotNum) {
      for (var fi = 0; fi < slots.length; fi++) {
        if (asNum(slots[fi].slot, fi + 1) === slotNum) {
          return asBool(slots[fi].enabled);
        }
      }
      return false;
    }
    var canPick = isLobby || realTestMode || canToggleFlag;
    var activeCount = 0;
    for (var ac = 0; ac < slots.length; ac++) {
      if (asBool(slots[ac].enabled)) {
        activeCount += 1;
      }
    }
    // Preserve exact const active idiom checked by smoke_mock_dota.lua & check_pkg6_bh_wheel.lua
    const active = hero === "lycan" && flag(1);
    var show = canPick || activeCount > 0 || active || hero === "silencer" || Boolean(statusText) || hasScepter || hasShard;
    panel.visible = show;
    if (!show) {
      return;
    }

    panel.SetHasClass("Compact", !canPick);
    $("#GiftsTitle").text = canPick ? "СУВЕНИРЫ   /   ВЫБОР" : "АКТИВНЫЕ ДАРЫ";
    setPanelVisible("#GiftsTitle", canPick || activeCount > 0 || hasScepter || hasShard);

    // Scepter / Shard badges
    var badgesEl = $("#GiftsBadges");
    clearPanel(badgesEl);
    if (hasScepter) {
      makeLabel(badgesEl, "SCEPTER", "AghBadge AghScepter");
    }
    if (hasShard) {
      makeLabel(badgesEl, "SHARD", "AghBadge AghShard");
    }

    for (var i = 1; i <= 4; i++) {
      var btn = $("#Gift" + i);
      var lbl = $("#Desc" + i);
      var slotData = null;
      for (var si = 0; si < slots.length; si++) {
        if (asNum(slots[si].slot, si + 1) === i) {
          slotData = slots[si];
          break;
        }
      }
      if (!slotData && FALLBACK_CARDS[hero] && FALLBACK_CARDS[hero][i - 1]) {
        slotData = { slot: i, title: FALLBACK_CARDS[hero][i - 1], enabled: 0, available: 1 };
      }
      if (!slotData) {
        btn.visible = false;
        continue;
      }
      var enabled = asBool(slotData.enabled);
      var available = typeof slotData.available === "undefined" ? true : asBool(slotData.available);
      var shouldShowBtn = canPick || enabled;
      btn.visible = shouldShowBtn;
      btn.enabled = canPick && available;
      btn.SetHasClass("Chosen", enabled);
      btn.SetHasClass("Unavailable", !available);
      var titleText = String(slotData.title || slotData.label || (FALLBACK_CARDS[hero] && FALLBACK_CARDS[hero][i - 1]) || ("Дар " + i));
      lbl.text = (enabled ? "✓  " : (available ? "—  " : "×  ")) + titleText;
    }

    $("#Gift5").visible = active;
    $("#Gift5").enabled = active;
    $("#Desc5").text = hero === "lycan" ? "Войти в бешенство" : "";

    var fallbackStatus = "";
    if (hero === "silencer" && legacyGifts && typeof legacyGifts.intel !== "undefined") {
      fallbackStatus = "Доп. интеллект   +" + String(legacyGifts.intel);
    } else if (isLobby && !realTestMode) {
      fallbackStatus = "Выберите не более двух подарков";
    } else if (realTestMode) {
      fallbackStatus = "Тестовый режим • все подарки доступны";
    } else if (active) {
      fallbackStatus = "Сначала изучите способность";
    }
    var finalStatus = statusText || fallbackStatus;
    $("#Status").text = finalStatus;
    setPanelVisible("#Status", finalStatus !== "");
  }

  // ------------------------------------------------------------------
  // 6. Native Lich Vital Mana HUD (#health_mana + #Ability0..5 + 60 FPS #LichOverheadBar) & Ability Metrics
  // ------------------------------------------------------------------
  function getDotaHudRoot() {
    var p = $.GetContextPanel();
    while (p && typeof p.GetParent === "function") {
      var parent = p.GetParent();
      if (!parent) {
        break;
      }
      p = parent;
    }
    return p || null;
  }

  function findHudChild(root, id) {
    if (!root || typeof root.FindChildTraverse !== "function") {
      return null;
    }
    try {
      return root.FindChildTraverse(id);
    } catch (err) {
      return null;
    }
  }

  function isPanelValid(p) {
    if (!p) {
      return false;
    }
    if (typeof p.IsValid === "function") {
      try {
        return Boolean(p.IsValid());
      } catch (err) {
        return false;
      }
    }
    return true;
  }

  function getCachedHudEls() {
    if (!isPanelValid(lichHudPanelCache.hudRoot)) {
      lichHudPanelCache.hudRoot = getDotaHudRoot();
      lichHudPanelCache.hudEls = null;
      lichHudPanelCache.healthMana = null;
      lichHudPanelCache.abRoot = null;
      lichHudPanelCache.slots = {};
    }
    if (!isPanelValid(lichHudPanelCache.hudRoot)) {
      return null;
    }
    if (!isPanelValid(lichHudPanelCache.hudEls)) {
      lichHudPanelCache.hudEls = findHudChild(lichHudPanelCache.hudRoot, "HUDElements") || lichHudPanelCache.hudRoot;
      lichHudPanelCache.healthMana = null;
      lichHudPanelCache.abRoot = null;
      lichHudPanelCache.slots = {};
    }
    return isPanelValid(lichHudPanelCache.hudEls) ? lichHudPanelCache.hudEls : null;
  }

  function getCachedHealthMana() {
    if (isPanelValid(lichHudPanelCache.healthMana)) {
      return lichHudPanelCache.healthMana;
    }
    var hudEls = getCachedHudEls();
    if (!hudEls) {
      return null;
    }
    lichHudPanelCache.healthMana = findHudChild(hudEls, "health_mana");
    return isPanelValid(lichHudPanelCache.healthMana) ? lichHudPanelCache.healthMana : null;
  }

  function getCachedAbilitiesRoot() {
    if (isPanelValid(lichHudPanelCache.abRoot)) {
      return lichHudPanelCache.abRoot;
    }
    var hudEls = getCachedHudEls();
    if (!hudEls) {
      return null;
    }
    var abRoot = findHudChild(hudEls, "abilities");
    if (!abRoot) {
      var branch = findHudChild(hudEls, "AbilitiesAndStatBranch");
      abRoot = branch ? findHudChild(branch, "abilities") : null;
    }
    lichHudPanelCache.abRoot = abRoot;
    lichHudPanelCache.slots = {};
    return isPanelValid(lichHudPanelCache.abRoot) ? lichHudPanelCache.abRoot : null;
  }

  function getChildPanels(parent) {
    var out = [];
    if (!isPanelValid(parent)) {
      return out;
    }
    try {
      if (typeof parent.Children === "function") {
        var list = parent.Children();
        if (list) {
          for (var i = 0; i < list.length; i++) {
            if (isPanelValid(list[i])) {
              out.push(list[i]);
            }
          }
          return out;
        }
      }
      if (typeof parent.GetChildCount === "function" && typeof parent.GetChild === "function") {
        var count = parent.GetChildCount();
        for (var j = 0; j < count; j++) {
          var ch = parent.GetChild(j);
          if (isPanelValid(ch)) {
            out.push(ch);
          }
        }
      }
    } catch (err) {
      return out;
    }
    return out;
  }

  function findSlotAbilityImage(slotPanel) {
    if (!isPanelValid(slotPanel)) {
      return null;
    }
    // Scope inside #AbilityButton so #HiddenAbilityImage is never matched.
    var abBtn = findHudChild(slotPanel, "AbilityButton");
    if (isPanelValid(abBtn)) {
      return findHudChild(abBtn, "AbilityImage");
    }
    return findHudChild(slotPanel, "AbilityImage");
  }

  function readPanelAbilityName(abImg) {
    if (!isPanelValid(abImg)) {
      return "";
    }
    try {
      if (typeof abImg.abilityname === "string" && abImg.abilityname) {
        return abImg.abilityname;
      }
      if (typeof abImg.GetAttributeString === "function") {
        var attr = abImg.GetAttributeString("abilityname", "");
        if (attr) {
          return String(attr);
        }
      }
    } catch (err) {
      return "";
    }
    return "";
  }

  function parseAbilitySlotId(panel) {
    if (!isPanelValid(panel) || typeof panel.id !== "string") {
      return -1;
    }
    var m = /^Ability(\d+)$/.exec(panel.id);
    return m ? Number(m[1]) : -1;
  }

  function getCachedAbilitySlotPanels(abRoot, slot) {
    var cached = lichHudPanelCache.slots[slot];
    if (cached && isPanelValid(cached.slotPanel) && isPanelValid(cached.manaLbl) && isPanelValid(cached.abImg)) {
      return cached;
    }
    var slotPanel = (cached && isPanelValid(cached.slotPanel)) ? cached.slotPanel : findHudChild(abRoot, "Ability" + String(slot));
    if (!isPanelValid(slotPanel)) {
      lichHudPanelCache.slots[slot] = null;
      return null;
    }
    var manaLbl = (cached && isPanelValid(cached.manaLbl)) ? cached.manaLbl : findHudChild(slotPanel, "ManaCost");
    var abImg = (cached && isPanelValid(cached.abImg)) ? cached.abImg : findSlotAbilityImage(slotPanel);
    lichHudPanelCache.slots[slot] = { slotPanel: slotPanel, manaLbl: manaLbl, abImg: abImg };
    return lichHudPanelCache.slots[slot];
  }

  function collectAbilitySlotEntries(abRoot) {
    var entries = [];
    var children = getChildPanels(abRoot);
    for (var i = 0; i < children.length; i++) {
      var child = children[i];
      var manaLbl = findHudChild(child, "ManaCost");
      var abImg = findSlotAbilityImage(child);
      if (!isPanelValid(manaLbl) && !isPanelValid(abImg)) {
        continue;
      }
      var idSlot = parseAbilitySlotId(child);
      var key = idSlot >= 0 ? ("slot_" + String(idSlot)) : ("dyn_" + String(i));
      entries.push({
        key: key,
        slotHint: idSlot >= 0 ? idSlot : i,
        slotPanel: child,
        manaLbl: manaLbl,
        abImg: abImg,
        panelAbName: readPanelAbilityName(abImg)
      });
    }
    if (entries.length === 0) {
      for (var slot = 0; slot < 6; slot++) {
        var cachedSlot = getCachedAbilitySlotPanels(abRoot, slot);
        if (!cachedSlot) {
          continue;
        }
        entries.push({
          key: "slot_" + String(slot),
          slotHint: slot,
          slotPanel: cachedSlot.slotPanel,
          manaLbl: cachedSlot.manaLbl,
          abImg: cachedSlot.abImg,
          panelAbName: readPanelAbilityName(cachedSlot.abImg)
        });
      }
    }
    return entries;
  }

  function getLiveAbilityInfo(heroIdx, slot) {
    var out = { abIdx: -1, abName: "", manaCost: null };
    if (heroIdx < 0 || typeof Entities === "undefined" || typeof Entities.GetAbility !== "function") {
      return out;
    }
    try {
      var abIdx = Entities.GetAbility(heroIdx, slot);
      if (typeof abIdx === "number" && abIdx >= 0) {
        out.abIdx = abIdx;
        if (typeof Abilities !== "undefined" && typeof Abilities.GetAbilityName === "function") {
          out.abName = String(Abilities.GetAbilityName(abIdx) || "");
        }
        if (typeof Abilities !== "undefined" && typeof Abilities.GetManaCost === "function") {
          var liveCost = asNum(Abilities.GetManaCost(abIdx), NaN);
          if (isFinite(liveCost)) {
            out.manaCost = Math.max(0, Math.round(liveCost));
          }
        }
      }
    } catch (errAb) {
      out.abIdx = -1;
      out.abName = "";
      out.manaCost = null;
    }
    return out;
  }

  function snapshotInlineStyle(panel, propList) {
    var snap = {};
    if (!isPanelValid(panel) || !panel.style) {
      return snap;
    }
    for (var i = 0; i < propList.length; i++) {
      var prop = propList[i];
      var val = panel.style[prop];
      snap[prop] = (typeof val === "undefined" || val === null) ? null : val;
    }
    return snap;
  }

  function restoreInlineStyle(panel, snap) {
    if (!isPanelValid(panel) || !panel.style || !snap) {
      return;
    }
    var keys = Object.keys(snap);
    for (var i = 0; i < keys.length; i++) {
      var prop = keys[i];
      panel.style[prop] = snap[prop] === null ? null : snap[prop];
    }
  }

  function setStyleIfDiff(panel, prop, val) {
    if (!isPanelValid(panel) || !panel.style) {
      return;
    }
    if (panel.style[prop] !== val) {
      panel.style[prop] = val;
    }
  }

  function restoreLichHealthMana(portraitEnt, portraitValid) {
    if (!lichOrigHealthMana) {
      return;
    }
    var keys = Object.keys(lichOrigHealthMana);
    for (var i = 0; i < keys.length; i++) {
      var key = keys[i];
      var rec = lichOrigHealthMana[key];
      if (rec && isPanelValid(rec.panel)) {
        restoreInlineStyle(rec.panel, rec.styles);
        if (key === "hpRegen" && rec.lastWrittenText !== null && rec.panel.text === rec.lastWrittenText) {
          // Never write Lich's stale "+0.0" origText onto another unit; populate live HP regen or clear for native HUD.
          var targetRegenText = "";
          if (portraitValid && isEntityAliveClient(portraitEnt) && typeof Entities !== "undefined" && typeof Entities.GetHealthThinkRegen === "function") {
            try {
              var liveHpRegen = asNum(Entities.GetHealthThinkRegen(portraitEnt), NaN);
              if (isFinite(liveHpRegen)) {
                targetRegenText = (liveHpRegen >= 0 ? "+" : "") + liveHpRegen.toFixed(1);
              }
            } catch (errHr) {
              targetRegenText = "";
            }
          }
          rec.panel.text = targetRegenText;
        } else if (rec.hasOwnProperty("origText") && rec.lastWrittenText !== null && rec.panel.text === rec.lastWrittenText) {
          rec.panel.text = rec.origText;
        }
        if (rec.hasOwnProperty("lastWrittenText")) {
          rec.lastWrittenText = null;
        }
      }
    }
    lichOrigHealthMana = null;
    lichHealthManaHeroIdx = -1;
  }

  function pruneInvalidSnapshotEntries(list) {
    for (var i = list.length - 1; i >= 0; i--) {
      if (!list[i] || !isPanelValid(list[i].panel)) {
        list.splice(i, 1);
      }
    }
  }

  function findSnapshotEntry(list, panel) {
    if (!panel) {
      return null;
    }
    for (var i = 0; i < list.length; i++) {
      if (list[i] && list[i].panel === panel) {
        return list[i];
      }
    }
    return null;
  }

  function getPortraitEntityIndex(fallbackIdx) {
    if (typeof Players !== "undefined" && typeof Players.GetLocalPlayerPortraitUnit === "function") {
      try {
        var pEnt = Players.GetLocalPlayerPortraitUnit();
        return (typeof pEnt === "number") ? pEnt : -1;
      } catch (errP) {
        return -1;
      }
    }
    return fallbackIdx;
  }

  function isEntityValidClient(entIdx) {
    if (typeof entIdx !== "number" || entIdx < 0) {
      return false;
    }
    if (typeof Entities !== "undefined" && typeof Entities.IsValidEntity === "function") {
      try {
        return Boolean(Entities.IsValidEntity(entIdx));
      } catch (errEv) {
        return false;
      }
    }
    return true;
  }

  function isEntityAliveClient(entIdx) {
    if (typeof entIdx !== "number" || entIdx < 0) {
      return false;
    }
    if (typeof Entities !== "undefined" && typeof Entities.IsAlive === "function") {
      try {
        return Boolean(Entities.IsAlive(entIdx));
      } catch (errEa) {
        return false;
      }
    }
    return true;
  }

  function getOrSnapshotManaPanel(panel) {
    if (!isPanelValid(panel)) {
      return null;
    }
    var existing = findSnapshotEntry(lichOrigManaPanels, panel);
    if (existing) {
      return existing;
    }
    var rec = {
      panel: panel,
      styles: snapshotInlineStyle(panel, ["color", "visibility"]),
      text: (typeof panel.text === "undefined" || panel.text === null) ? null : panel.text,
      lastWrittenText: null
    };
    lichOrigManaPanels.push(rec);
    return rec;
  }

  function getOrSnapshotImagePanel(panel) {
    if (!isPanelValid(panel)) {
      return null;
    }
    var existing = findSnapshotEntry(lichOrigImagePanels, panel);
    if (existing) {
      return existing;
    }
    var rec = {
      panel: panel,
      styles: snapshotInlineStyle(panel, ["opacity"])
    };
    lichOrigImagePanels.push(rec);
    return rec;
  }

  function restoreLichAbilityCosts(targetEnt, targetValid) {
    if (lichOrigManaPanels.length === 0 && lichOrigImagePanels.length === 0) {
      lichAbilityHeroIdx = -1;
      return;
    }
    var heroIdx = (typeof targetEnt === "number") ? targetEnt : lichAbilityHeroIdx;
    var canQueryTarget = (typeof targetValid === "boolean") ? targetValid : isEntityValidClient(heroIdx);
    var liveSlots = [];
    var liveByName = {};
    if (canQueryTarget && heroIdx >= 0) {
      for (var s = 0; s < 6; s++) {
        var sInfo = getLiveAbilityInfo(heroIdx, s);
        liveSlots[s] = sInfo;
        if (sInfo.abName) {
          liveByName[sInfo.abName] = sInfo;
        }
      }
    }
    var abRoot = getCachedAbilitiesRoot();
    var slotEntries = abRoot ? collectAbilitySlotEntries(abRoot) : [];
    for (var mi = 0; mi < lichOrigManaPanels.length; mi++) {
      var mRec = lichOrigManaPanels[mi];
      if (!mRec || !isPanelValid(mRec.panel)) {
        continue;
      }
      restoreInlineStyle(mRec.panel, mRec.styles);
      var matchedEntry = null;
      for (var se = 0; se < slotEntries.length; se++) {
        if (slotEntries[se].manaLbl === mRec.panel) {
          matchedEntry = slotEntries[se];
          break;
        }
      }
      var info = null;
      var differentAbility = false;
      if (canQueryTarget && matchedEntry) {
        if (matchedEntry.panelAbName) {
          if (liveByName.hasOwnProperty(matchedEntry.panelAbName)) {
            info = liveByName[matchedEntry.panelAbName];
          } else {
            differentAbility = true;
          }
        } else if (matchedEntry.slotHint >= 0 && matchedEntry.slotHint < liveSlots.length) {
          info = liveSlots[matchedEntry.slotHint];
        }
      }
      if (info && info.manaCost !== null) {
        var costStr = info.manaCost > 0 ? String(info.manaCost) : "";
        if (mRec.panel.text !== costStr) {
          mRec.panel.text = costStr;
        }
      } else if (differentAbility || !canQueryTarget || heroIdx !== lichAbilityHeroIdx) {
        if (mRec.lastWrittenText !== null && mRec.panel.text === mRec.lastWrittenText) {
          mRec.panel.text = "";
        }
      } else if (mRec.text !== null && typeof mRec.text !== "undefined") {
        mRec.panel.text = mRec.text;
      }
      mRec.lastWrittenText = null;
    }
    for (var ii = 0; ii < lichOrigImagePanels.length; ii++) {
      var iRec = lichOrigImagePanels[ii];
      if (iRec && isPanelValid(iRec.panel)) {
        restoreInlineStyle(iRec.panel, iRec.styles);
      }
    }
    lichOrigManaPanels = [];
    lichOrigImagePanels = [];
    lichAbilityHeroIdx = -1;
  }

  // Child IDs verified in local_vpk_cache/auto-7052-v2/panorama_hud_meta.json:2148-2262
  // (ManaContainer, BarSpacer, HealthContainer, HealthLabel, HealthProgress, HealthProgress_Left, HealthRegenLabel).
  // UNVERIFIED_L3: runtime HealthProgress_Right, washColor "#ffffff", HealthBurner tint, and #Ability0..5
  // ManaCost/AbilityImage contrast require live L3/L4 Dota 2 Panorama inspection.
  function applyLichHealthManaStyle(localHeroIdx, vm) {
    var hm = getCachedHealthMana();
    if (!hm) {
      return;
    }
    if (lichOrigHealthMana && lichHealthManaHeroIdx !== localHeroIdx) {
      restoreLichHealthMana();
    }
    if (lichOrigHealthMana) {
      var checkKeys = Object.keys(lichOrigHealthMana);
      for (var ci = 0; ci < checkKeys.length; ci++) {
        var checkRec = lichOrigHealthMana[checkKeys[ci]];
        if (checkRec && checkRec.panel && !isPanelValid(checkRec.panel)) {
          lichOrigHealthMana = null;
          lichHealthManaHeroIdx = -1;
          break;
        }
      }
    }
    if (!lichOrigHealthMana) {
      var manaCont = findHudChild(hm, "ManaContainer");
      var barSpacer = findHudChild(hm, "BarSpacer");
      var hpCont = findHudChild(hm, "HealthContainer");
      var hpProg = findHudChild(hm, "HealthProgress");
      var hpLeft = findHudChild(hm, "HealthProgress_Left");
      var hpRight = findHudChild(hm, "HealthProgress_Right");
      var hpBurner = findHudChild(hm, "HealthBurner");
      var hpLbl = findHudChild(hm, "HealthLabel");
      var hpRegen = findHudChild(hm, "HealthRegenLabel");
      lichOrigHealthMana = {
        manaCont: { panel: manaCont, styles: snapshotInlineStyle(manaCont, ["visibility", "height", "width", "opacity"]) },
        barSpacer: { panel: barSpacer, styles: snapshotInlineStyle(barSpacer, ["visibility", "height"]) },
        hpCont: { panel: hpCont, styles: snapshotInlineStyle(hpCont, ["width", "height"]) },
        hpProg: { panel: hpProg, styles: snapshotInlineStyle(hpProg, ["width", "height", "backgroundColor"]) },
        hpLeft: { panel: hpLeft, styles: snapshotInlineStyle(hpLeft, ["backgroundImage", "backgroundColor", "washColor"]) },
        hpRight: { panel: hpRight, styles: snapshotInlineStyle(hpRight, ["backgroundImage", "backgroundColor"]) },
        hpBurner: { panel: hpBurner, styles: snapshotInlineStyle(hpBurner, ["visibility", "opacity"]) },
        hpLbl: { panel: hpLbl, styles: snapshotInlineStyle(hpLbl, ["color", "textShadow"]) },
        hpRegen: {
          panel: hpRegen,
          styles: snapshotInlineStyle(hpRegen, ["color"]),
          origText: (isPanelValid(hpRegen) && typeof hpRegen.text !== "undefined" && hpRegen.text !== null) ? hpRegen.text : "",
          lastWrittenText: null
        }
      };
      lichHealthManaHeroIdx = localHeroIdx;
    }
    var c = lichOrigHealthMana;
    if (isPanelValid(c.manaCont.panel)) {
      setStyleIfDiff(c.manaCont.panel, "visibility", "collapse");
      setStyleIfDiff(c.manaCont.panel, "height", "0px");
    }
    if (isPanelValid(c.barSpacer.panel)) {
      setStyleIfDiff(c.barSpacer.panel, "visibility", "collapse");
      setStyleIfDiff(c.barSpacer.panel, "height", "0px");
    }
    if (isPanelValid(c.hpCont.panel)) {
      setStyleIfDiff(c.hpCont.panel, "width", "100%");
      setStyleIfDiff(c.hpCont.panel, "height", "100%");
    }
    if (isPanelValid(c.hpProg.panel)) {
      setStyleIfDiff(c.hpProg.panel, "width", "100%");
      setStyleIfDiff(c.hpProg.panel, "height", "100%");
      setStyleIfDiff(c.hpProg.panel, "backgroundColor", "transparent");
    }
    if (isPanelValid(c.hpLeft.panel)) {
      setStyleIfDiff(c.hpLeft.panel, "backgroundImage", "none");
      setStyleIfDiff(c.hpLeft.panel, "washColor", "#ffffff");
      setStyleIfDiff(c.hpLeft.panel, "backgroundColor", "#2478ee");
    }
    if (c.hpRight && isPanelValid(c.hpRight.panel)) {
      setStyleIfDiff(c.hpRight.panel, "backgroundImage", "none");
      setStyleIfDiff(c.hpRight.panel, "backgroundColor", "#081830");
    }
    if (c.hpBurner && isPanelValid(c.hpBurner.panel)) {
      setStyleIfDiff(c.hpBurner.panel, "visibility", "collapse");
      setStyleIfDiff(c.hpBurner.panel, "opacity", "0");
    }
    if (isPanelValid(c.hpLbl.panel)) {
      setStyleIfDiff(c.hpLbl.panel, "color", "#e8f4ff");
      setStyleIfDiff(c.hpLbl.panel, "textShadow", "0px 1px 2px #000000");
    }
    if (isPanelValid(c.hpRegen.panel)) {
      setStyleIfDiff(c.hpRegen.panel, "color", "#9ed0ff");
      var manaRegen = NaN;
      if (typeof Entities !== "undefined" && typeof Entities.GetManaThinkRegen === "function" && localHeroIdx >= 0) {
        try {
          var liveRegen = asNum(Entities.GetManaThinkRegen(localHeroIdx), NaN);
          if (isFinite(liveRegen)) {
            manaRegen = liveRegen;
          }
        } catch (errMr) {
          manaRegen = NaN;
        }
      }
      if (!isFinite(manaRegen) && vm && typeof vm.regen !== "undefined") {
        var svrRegen = asNum(vm.regen, NaN);
        if (isFinite(svrRegen)) {
          manaRegen = svrRegen;
        }
      }
      if (isFinite(manaRegen)) {
        var regenText = (manaRegen >= 0 ? "+" : "") + manaRegen.toFixed(1);
        if (c.hpRegen.panel.text !== regenText) {
          c.hpRegen.panel.text = regenText;
        }
        c.hpRegen.lastWrittenText = regenText;
      }
    }
  }

  function applyLichAbilityCosts(localHeroIdx, vm) {
    if (localHeroIdx < 0 || !vm) {
      restoreLichAbilityCosts(localHeroIdx, isEntityValidClient(localHeroIdx));
      return;
    }
    if (typeof Entities === "undefined" || typeof Entities.GetAbility !== "function" ||
        typeof Abilities === "undefined" || typeof Abilities.GetAbilityName !== "function") {
      return;
    }
    var abRoot = getCachedAbilitiesRoot();
    if (!abRoot) {
      return;
    }
    var hasSnapshots = lichOrigManaPanels.length > 0 || lichOrigImagePanels.length > 0;
    if (hasSnapshots && lichAbilityHeroIdx !== localHeroIdx) {
      restoreLichAbilityCosts(localHeroIdx, isEntityValidClient(localHeroIdx));
    }
    if (lichAbilityHeroIdx !== localHeroIdx) {
      lichAbilityHeroIdx = localHeroIdx;
    }
    pruneInvalidSnapshotEntries(lichOrigManaPanels);
    pruneInvalidSnapshotEntries(lichOrigImagePanels);
    var costByName = {};
    var abList = vm.abilities ? toArray(vm.abilities) : [];
    for (var ai = 0; ai < abList.length; ai++) {
      var item = abList[ai];
      if (item && typeof item === "object" && item.name) {
        costByName[String(item.name)] = item;
      }
    }
    var curHp = asNum(vm.current, 0);
    if (typeof Entities.GetHealth === "function") {
      try {
        var liveHp = Entities.GetHealth(localHeroIdx);
        if (isFinite(liveHp)) {
          curHp = liveHp;
        }
      } catch (errHp) {
        curHp = asNum(vm.current, 0);
      }
    }
    var liveSlots = [];
    var liveByName = {};
    for (var ls = 0; ls < 6; ls++) {
      var lInfo = getLiveAbilityInfo(localHeroIdx, ls);
      lInfo.slot = ls;
      liveSlots[ls] = lInfo;
      if (lInfo.abName) {
        liveByName[lInfo.abName] = lInfo;
      }
    }
    var slotEntries = collectAbilitySlotEntries(abRoot);
    for (var se = 0; se < slotEntries.length; se++) {
      var seRec = slotEntries[se];
      var manaLbl = seRec.manaLbl;
      var abImg = seRec.abImg;
      var info = (seRec.panelAbName && liveByName.hasOwnProperty(seRec.panelAbName))
        ? liveByName[seRec.panelAbName]
        : (seRec.slotHint >= 0 && seRec.slotHint < liveSlots.length ? liveSlots[seRec.slotHint] : { abIdx: -1, abName: seRec.panelAbName || "", manaCost: null, slot: seRec.slotHint });
      var abName = info.abName || seRec.panelAbName || "";
      var manaRec = getOrSnapshotManaPanel(manaLbl);
      var imgRec = getOrSnapshotImagePanel(abImg);
      var entry = abName && costByName.hasOwnProperty(abName) ? costByName[abName] : null;
      if (!entry) {
        if (manaRec && isPanelValid(manaLbl)) {
          restoreInlineStyle(manaLbl, manaRec.styles);
          if (info.manaCost !== null) {
            if (info.manaCost > 0) {
              var liveStr = String(info.manaCost);
              if (manaLbl.text !== liveStr) {
                manaLbl.text = liveStr;
              }
            } else {
              if (manaLbl.text !== "") {
                manaLbl.text = "";
              }
              setStyleIfDiff(manaLbl, "visibility", "collapse");
            }
          } else if (manaRec.lastWrittenText !== null && manaLbl.text === manaRec.lastWrittenText) {
            manaLbl.text = "";
          } else if (manaRec.text !== null && typeof manaRec.text !== "undefined") {
            manaLbl.text = manaRec.text;
          }
          manaRec.lastWrittenText = null;
        }
        if (imgRec && isPanelValid(abImg)) {
          restoreInlineStyle(abImg, imgRec.styles);
        }
        continue;
      }
      var isFree = asBool(entry.free);
      var cost = Math.max(0, Math.round(asNum(entry.cost, 0)));
      var expectedNative = isFree ? 0 : cost;
      // When native OVERRIDE_ABILITY_SPECIAL already matches expected cost, preserve native DOM & blue insufficient-mana border.
      if (info.manaCost !== null && info.manaCost === expectedNative) {
        if (manaRec && isPanelValid(manaLbl)) {
          restoreInlineStyle(manaLbl, manaRec.styles);
          if (manaRec.lastWrittenText !== null && manaLbl.text === manaRec.lastWrittenText && manaRec.text !== null && typeof manaRec.text !== "undefined") {
            manaLbl.text = manaRec.text;
          }
          manaRec.lastWrittenText = null;
        }
        if (imgRec && isPanelValid(abImg)) {
          restoreInlineStyle(abImg, imgRec.styles);
        }
        continue;
      }
      var canAfford = isFree || (curHp >= cost);
      var targetText = isFree ? "0" : (cost > 0 ? String(cost) : "");
      var targetColor = isFree ? "#5effa3" : (!canAfford ? "#ff6666" : "#8fd4ff");
      if (isPanelValid(manaLbl)) {
        if (targetText === "") {
          if (manaLbl.text !== "") {
            manaLbl.text = "";
          }
          setStyleIfDiff(manaLbl, "visibility", "collapse");
        } else {
          setStyleIfDiff(manaLbl, "visibility", "visible");
          if (manaLbl.text !== targetText) {
            manaLbl.text = targetText;
          }
          setStyleIfDiff(manaLbl, "color", targetColor);
        }
        if (manaRec) {
          manaRec.lastWrittenText = targetText;
        }
      }
      if (isPanelValid(abImg)) {
        setStyleIfDiff(abImg, "opacity", (!canAfford && cost > 0) ? "0.45" : "1.0");
      }
    }
  }

  function entityHasBuffName(entIdx, targetBuff) {
    if (entIdx < 0 || typeof Entities === "undefined" || typeof Entities.GetNumBuffs !== "function" ||
        typeof Entities.GetBuff !== "function" || typeof Buffs === "undefined" || typeof Buffs.GetName !== "function") {
      return false;
    }
    try {
      var n = Entities.GetNumBuffs(entIdx);
      for (var i = 0; i < n; i++) {
        var buff = Entities.GetBuff(entIdx, i);
        if (buff >= 0 && Buffs.GetName(entIdx, buff) === targetBuff) {
          return true;
        }
      }
    } catch (err) {
      return false;
    }
    return false;
  }

  function rebuildOverheadTicks(ticksEl, state, maxHp) {
    var roundedMax = Math.max(1, Math.round(maxHp));
    if (state.lastTickMaxHp === roundedMax) {
      return;
    }
    state.lastTickMaxHp = roundedMax;
    clearPanel(ticksEl);
    if (!ticksEl || roundedMax <= 250) {
      return;
    }
    var step = 250;
    var count = 0;
    for (var hpMark = step; hpMark < roundedMax && count < 64; hpMark += step) {
      count += 1;
      var xPx = Math.round(LICH_OVERHEAD_W * (hpMark / roundedMax));
      var isMajor = (hpMark % 1000) === 0;
      var tick = makeEl("Panel", ticksEl, isMajor ? "LichOverheadTickMajor" : "LichOverheadTick");
      // UNVERIFIED_L3: pixel offset via style.position inside #LichOverheadTicks pending live L3 check.
      tick.style.position = String(Math.max(1, Math.min(LICH_OVERHEAD_W - 2, xPx))) + "px 0px 0px";
    }
  }

  function updateOverheadBar(barEl, fillEl, ticksEl, state, entIdx, forceOrbiting) {
    if (!barEl || !fillEl || !ticksEl) {
      return;
    }
    if (entIdx < 0 || typeof Entities === "undefined" || typeof Entities.IsAlive !== "function" ||
        typeof Entities.GetAbsOrigin !== "function" || typeof Game === "undefined" ||
        typeof Game.WorldToScreenX !== "function" || typeof Game.WorldToScreenY !== "function") {
      barEl.visible = false;
      return;
    }
    var alive = false;
    try {
      alive = Boolean(Entities.IsAlive(entIdx));
    } catch (errA) {
      alive = false;
    }
    if (!alive || forceOrbiting || entityHasBuffName(entIdx, "modifier_wc_orbit")) {
      barEl.visible = false;
      return;
    }
    var hp = 0;
    var maxHp = 1;
    var pos = null;
    var barOffset = LICH_BAR_OFFSET_FALLBACK;
    try {
      hp = Math.max(0, asNum(Entities.GetHealth(entIdx), 0));
      maxHp = Math.max(1, asNum(Entities.GetMaxHealth(entIdx), 1));
      pos = Entities.GetAbsOrigin(entIdx);
      if (typeof Entities.GetHealthBarOffset === "function") {
        var off = asNum(Entities.GetHealthBarOffset(entIdx), -1);
        if (off > 0) {
          barOffset = off;
        }
      }
    } catch (errE) {
      barEl.visible = false;
      return;
    }
    if (!pos || !isFinite(pos[0]) || !isFinite(pos[1]) || !isFinite(pos[2])) {
      barEl.visible = false;
      return;
    }
    var rawX = Game.WorldToScreenX(pos[0], pos[1], pos[2] + barOffset);
    var rawY = Game.WorldToScreenY(pos[0], pos[1], pos[2] + barOffset);
    if (!isFinite(rawX) || !isFinite(rawY) || rawX < 0 || rawY < 0) {
      barEl.visible = false;
      return;
    }
    var root = $.GetContextPanel();
    var scaleX = Math.max(0.01, asNum(root && root.actualuiscale_x, 1));
    var scaleY = Math.max(0.01, asNum(root && root.actualuiscale_y, 1));
    var viewW = asNum(root && root.actuallayoutwidth, 0) / scaleX;
    var viewH = asNum(root && root.actuallayoutheight, 0) / scaleY;
    if (!(viewW > 0)) {
      viewW = (typeof Game.GetScreenWidth === "function") ? (asNum(Game.GetScreenWidth(), 1920) / scaleX) : 1920;
    }
    if (!(viewH > 0)) {
      viewH = (typeof Game.GetScreenHeight === "function") ? (asNum(Game.GetScreenHeight(), 1080) / scaleY) : 1080;
    }
    var sx = rawX / scaleX;
    var sy = rawY / scaleY;
    if (sx < -LICH_OVERHEAD_W || sy < -LICH_OVERHEAD_H || sx > viewW + LICH_OVERHEAD_W || sy > viewH + LICH_OVERHEAD_H) {
      barEl.visible = false;
      return;
    }
    rebuildOverheadTicks(ticksEl, state, maxHp);
    var pct = Math.max(0, Math.min(100, (hp / maxHp) * 100));
    setStyleIfDiff(fillEl, "width", String(pct) + "%");
    var left = Math.round(sx - LICH_OVERHEAD_W / 2);
    var top = Math.round(sy - LICH_OVERHEAD_H);
    setStyleIfDiff(barEl, "position", String(left) + "px " + String(top) + "px 0px");
    barEl.visible = true;
  }

  function findAlliedBlueLiches(localHeroIdx) {
    var out = [];
    if (typeof Entities === "undefined" || typeof Entities.GetAllHeroEntities !== "function" ||
        typeof Entities.GetUnitName !== "function") {
      return out;
    }
    var heroes = null;
    try {
      heroes = Entities.GetAllHeroEntities();
    } catch (errH) {
      return out;
    }
    if (!heroes) {
      return out;
    }
    for (var i = 0; i < heroes.length; i++) {
      var ent = heroes[i];
      if (ent >= 0 && ent !== localHeroIdx && Entities.GetUnitName(ent) === "npc_dota_hero_lich" &&
          entityHasBuffName(ent, "modifier_wc_blue")) {
        out.push(ent);
      }
    }
    return out;
  }

  function hideUnusedAllyBars(activeMap) {
    var keys = Object.keys(lichAllyBarPool);
    for (var i = 0; i < keys.length; i++) {
      var k = keys[i];
      if (!activeMap.hasOwnProperty(k)) {
        var entry = lichAllyBarPool[k];
        if (entry && isPanelValid(entry.bar)) {
          entry.bar.visible = false;
        }
      }
    }
  }

  function getOrCreateAllyBar(entIdx) {
    var key = String(entIdx);
    if (lichAllyBarPool.hasOwnProperty(key)) {
      var existing = lichAllyBarPool[key];
      if (existing && isPanelValid(existing.bar) && isPanelValid(existing.fill) && isPanelValid(existing.ticks)) {
        return existing;
      }
      delete lichAllyBarPool[key];
    }
    var layer = $("#LichAllyOverheadLayer");
    if (!layer) {
      return null;
    }
    var bar = makeEl("Panel", layer, "LichOverheadBarPool");
    bar.hittest = false;
    var fill = makeEl("Panel", bar, "LichOverheadFillPool");
    fill.hittest = false;
    var ticks = makeEl("Panel", bar, "LichOverheadTicksPool");
    ticks.hittest = false;
    lichAllyBarPool[key] = { bar: bar, fill: fill, ticks: ticks, lastTickMaxHp: -1 };
    return lichAllyBarPool[key];
  }

  function lichHudTick(gen) {
    if (gen !== lichHudGen) {
      return;
    }
    lichHudScheduled = false;
    var anyFast = false;
    try {
      var vm = hudState && hudState.hero && hudState.hero.vitalMana ? hudState.hero.vitalMana : null;
      var vmActive = Boolean(vm && asBool(vm.active));
      var localHeroIdx = getLocalHeroEntityIndex();
      var localBar = $("#LichOverheadBar");
      var localFill = $("#LichOverheadFill");
      var localTicks = $("#LichOverheadTicks");
      var localIsLichBlue = vmActive && (localHeroIdx >= 0 ? (typeof Entities !== "undefined" && typeof Entities.GetUnitName === "function" ? Entities.GetUnitName(localHeroIdx) === "npc_dota_hero_lich" : true) : (hudState && hudState.hero && normalizeHeroKey(hudState.hero.kind) === "lich"));
      var portraitEnt = getPortraitEntityIndex(localHeroIdx);
      if (portraitEnt !== lichLastPortraitEnt) {
        lichLastPortraitEnt = portraitEnt;
        lichHudPanelCache.slots = {};
      }
      var portraitValid = isEntityValidClient(portraitEnt);
      // Keep single blue bar while Lich is dead (portraitEnt === localHeroIdx); restore immediately on portrait switch.
      var viewingLocalLich = Boolean(localIsLichBlue && localHeroIdx >= 0 && portraitValid && portraitEnt === localHeroIdx);

      if (viewingLocalLich) {
        applyLichHealthManaStyle(localHeroIdx, vm);
        applyLichAbilityCosts(localHeroIdx, vm);
      } else {
        restoreLichHealthMana(portraitEnt, portraitValid);
        restoreLichAbilityCosts(portraitEnt, portraitValid);
      }

      if (localIsLichBlue && localHeroIdx >= 0) {
        anyFast = true;
        updateOverheadBar(localBar, localFill, localTicks, lichLocalBarState, localHeroIdx, asBool(vm.orbiting));
      } else if (isPanelValid(localBar)) {
        localBar.visible = false;
      }

      var allies = findAlliedBlueLiches(localHeroIdx);
      var activeAllyMap = {};
      for (var ai = 0; ai < allies.length; ai++) {
        var aEnt = allies[ai];
        activeAllyMap[String(aEnt)] = true;
        anyFast = true;
        var aRec = getOrCreateAllyBar(aEnt);
        if (aRec) {
          updateOverheadBar(aRec.bar, aRec.fill, aRec.ticks, aRec, aEnt, false);
        }
      }
      hideUnusedAllyBars(activeAllyMap);
    } catch (err) {
      // Keep scheduler alive on transient Panorama/engine errors
    }

    if (gen !== lichHudGen) {
      return;
    }
    lichHudMode = anyFast ? "fast" : "idle";
    lichHudScheduled = true;
    $.Schedule(anyFast ? 0 : 0.5, function () {
      lichHudTick(gen);
    });
  }

  function ensureLichHudLoop(forceFast) {
    if (forceFast && lichHudMode !== "fast") {
      lichHudGen += 1;
      lichHudTick(lichHudGen);
      return;
    }
    if (lichHudScheduled) {
      return;
    }
    lichHudGen += 1;
    var gen = lichHudGen;
    lichHudScheduled = true;
    $.Schedule(0, function () {
      lichHudTick(gen);
    });
  }

  function renderHeroTelemetry() {
    var vm = hudState && hudState.hero && hudState.hero.vitalMana ? hudState.hero.vitalMana : null;
    var vmActive = Boolean(vm && asBool(vm.active));
    var localHeroIdx = getLocalHeroEntityIndex();
    var HIDDEN_DEBUG_METRIC_KEYS = { vitalHp: true, costPct: true };
    if (vmActive) {
      ensureLichHudLoop(true);
    } else {
      var portraitEnt = getPortraitEntityIndex(localHeroIdx);
      restoreLichHealthMana();
      restoreLichAbilityCosts(portraitEnt, isEntityValidClient(portraitEnt));
      var localBar = $("#LichOverheadBar");
      if (localBar) {
        localBar.visible = false;
      }
      if (localHeroIdx >= 0) {
        ensureLichHudLoop(false);
      }
    }

    var ab = hudState && hudState.abilityState ? hudState.abilityState : null;
    var abBox = $("#AbilityMetrics");
    if (!abBox) {
      return;
    }
    if (!ab) {
      abBox.visible = false;
      return;
    }
    var statusText = ab.statusText ? String(ab.statusText) : "";
    if (vmActive && !asBool(vm.orbiting) && /^MP\s+\d+\/\d+\s*·\s*стоимость\s+\d+/.test(statusText)) {
      statusText = "";
    }
    var metricsEl = $("#AbilityMetricsList");
    clearPanel(metricsEl);
    var metricsCount = 0;
    if (ab.metrics) {
      if (typeof ab.metrics.length === "number" || ab.metrics["1"]) {
        var mArr = toArray(ab.metrics);
        for (var i = 0; i < mArr.length; i++) {
          var m = mArr[i];
          if (m && typeof m === "object") {
            var mKey = String(m.key || m.label || "");
            if (HIDDEN_DEBUG_METRIC_KEYS.hasOwnProperty(mKey)) {
              continue;
            }
            makeLabel(metricsEl, String(m.label || m.key || "") + ": " + String(m.value), "MetricPill");
            metricsCount += 1;
          } else if (m !== null && typeof m !== "undefined") {
            makeLabel(metricsEl, String(m), "MetricPill");
            metricsCount += 1;
          }
        }
      } else {
        var mKeys = Object.keys(ab.metrics);
        for (var k = 0; k < mKeys.length; k++) {
          var mk = mKeys[k];
          if (HIDDEN_DEBUG_METRIC_KEYS.hasOwnProperty(mk)) {
            continue;
          }
          makeLabel(metricsEl, mk + ": " + String(ab.metrics[mk]), "MetricPill");
          metricsCount += 1;
        }
      }
    }
    $("#AbilityStatusText").text = statusText;
    setPanelVisible("#AbilityStatusText", statusText !== "");
    metricsEl.visible = metricsCount > 0;
    abBox.visible = statusText !== "" || metricsCount > 0;
  }

  // ------------------------------------------------------------------
  // 7. Full Shop Modal (#ShopPanel)
  // ------------------------------------------------------------------
  function bindTextTooltip(panel, tipText) {
    if (!panel || !tipText || typeof panel.SetPanelEvent !== "function") {
      return;
    }
    var text = String(tipText);
    panel.SetPanelEvent("onmouseover", function () {
      if (typeof $ !== "undefined" && typeof $.DispatchEvent === "function") {
        $.DispatchEvent("DOTAShowTextTooltip", panel, text);
      }
    });
    panel.SetPanelEvent("onmouseout", function () {
      if (typeof $ !== "undefined" && typeof $.DispatchEvent === "function") {
        $.DispatchEvent("DOTAHideTextTooltip");
      }
    });
  }

  function bindShopLock(btn, section, slotIndex) {
    btn.SetPanelEvent("onactivate", function () {
      sendToServer(EVENTS_C2S.SHOP_TOGGLE_LOCK, {
        section: section,
        slotIndex: slotIndex
      });
    });
  }

  function bindShopBuy(btn, section, slotIndex, kind) {
    btn.SetPanelEvent("onactivate", function () {
      var payload = {
        section: section,
        slotIndex: slotIndex
      };
      if (section === "specials" && (kind === "passive_amp" || kind === "defect_remover")) {
        var sel = ensureValidSelectedItem();
        if (!sel) {
          showToast(false, "Сначала выберите предмет-цель");
          showInlineFeedback("#ShopFeedback", true, false, "Нет подходящего предмета-цели");
          return;
        }
        payload.targetItemUid = String(sel.uid);
        if (kind === "defect_remover") {
          var defIdx = findFirstDefectSocketIndex(sel);
          if (defIdx > 0) {
            payload.targetSocketIdx = defIdx;
          }
        }
      }
      sendToServer(EVENTS_C2S.SHOP_PURCHASE, payload);
    });
  }

  function formatShopDiscountText(shop) {
    var parts = [];
    var bhPct = asNum(shop.bhDiscountPct, 0);
    if (bhPct > 0) {
      parts.push("BH -" + String(Math.round(bhPct)) + "%");
    }
    if (asBool(shop.hasFavor) || asBool(shop.merchantsFavor)) {
      parts.push("Благосклонность торговца");
    }
    if (parts.length === 0 && asNum(shop.discountPct, 0) > 0) {
      var rawDisc = asNum(shop.discountPct, 0);
      var discPct = rawDisc <= 1 ? Math.round(rawDisc * 100) : Math.round(rawDisc);
      if (discPct > 0) {
        parts.push("Скидка -" + String(discPct) + "%");
      }
    }
    return parts.join(" · ");
  }

  function renderShop() {
    var panel = $("#ShopPanel");
    if (!panel) {
      return;
    }
    panel.visible = shopPanelOpen;
    if (!shopPanelOpen) {
      return;
    }

    var shop = shopState || {};
    var cols = toArray(shop.columns);
    var specs = toArray(shop.specials);
    var shopInitialized = shop && typeof shop.initialized !== "undefined" ? asBool(shop.initialized) : (cols.length > 0 || specs.length > 0);
    var canTransact = shop && typeof shop.canTransact !== "undefined" ? asBool(shop.canTransact) : true;
    var gold = getCurrentGold();
    var act = asNum(shop.act, runState ? asNum(runState.act, 1) : 1);
    var hearts = asNum(shop.hearts, hudState && typeof hudState.hearts !== "undefined" ? asNum(hudState.hearts, 3) : 3);
    var maxHearts = asNum(shop.maxHearts, hudState && typeof hudState.maxHearts !== "undefined" ? asNum(hudState.maxHearts, 5) : 5);
    var heartCost = asNum(shop.heartCost, 800);
    var freeRerolls = asNum(shop.freeRerollsLeft, 0);
    var rawRerollCost = asNum(shop.rerollCost, 100);
    var rerollCost = (freeRerolls <= 0 && rawRerollCost <= 0) ? 100 : rawRerollCost;

    $("#ShopAct").text = "Акт " + String(act);
    $("#ShopGold").text = formatGold(gold);
    $("#ShopHearts").text = "Сердца: " + String(hearts) + " / " + String(maxHearts);

    var discText = formatShopDiscountText(shop);
    $("#ShopDiscount").text = discText;
    setPanelVisible("#ShopDiscount", discText !== "");

    // Target selector for passive_amp / defect_remover
    var selItem = ensureValidSelectedItem();
    var ownedItems = getOwnedItems();
    var selDefIdx = selItem ? findFirstDefectSocketIndex(selItem) : 0;
    $("#ShopTargetLabel").text = selItem ? ("Цель: " + getItemDisplayName(selItem) + (selDefIdx > 0 ? " (⚠ дефект)" : "")) : "Цель: нет предметов";
    var cycleBtn = $("#ShopTargetCycleBtn");
    if (cycleBtn) {
      cycleBtn.enabled = ownedItems.length > 1;
      cycleBtn.visible = ownedItems.length > 0;
    }

    // 3 Component Columns
    var colsEl = $("#ShopColumns");
    clearPanel(colsEl);
    if (cols.length === 0) {
      makeLabel(colsEl, "Магазин ещё не сформирован. Ожидайте синхронизации с сервером.", "EmptyNote");
    } else {
      for (var c = 0; c < cols.length; c++) {
        var slot = cols[c];
        if (!slot) {
          continue;
        }
        var cIdx = asNum(slot.slotIndex, c + 1);
        var purchased = asBool(slot.purchased);
        var locked = asBool(slot.locked);
        var price = asNum(slot.price, 0);
        var itemName = String(slot.itemName || slot.itemId || "");

        var displayName = String(slot.displayName || slot.label || prettifyItemName(itemName));
        var card = makeEl("Panel", colsEl, "ShopCard");
        card.SetHasClass("Purchased", purchased);
        card.SetHasClass("Locked", locked);

        var top = makeEl("Panel", card, "ShopCardTop");
        makeItemIcon(top, itemName);
        var titleCol = makeEl("Panel", top, "ShopCardTitleCol");
        makeLabel(titleCol, displayName, "ShopCardName");

        var priceRow = makeEl("Panel", titleCol, "ShopPriceRow");
        makeLabel(priceRow, formatGold(price), "ShopPrice");
        var vTag = String(slot.varianceTag || "normal");
        if (vTag === "discount") {
          makeLabel(priceRow, "СКИДКА", "VarBadge VarDiscount");
        } else if (vTag === "markup") {
          makeLabel(priceRow, "НАЦЕНКА", "VarBadge VarMarkup");
        }

        var sockInfo = formatSocketLine(slot.socket);
        var sockBox = makeEl("Panel", card, "SocketBox " + sockInfo.cls);
        makeLabel(sockBox, sockInfo.text, "SocketText");
        if (sockInfo.defect) {
          makeLabel(sockBox, "⚠ " + sockInfo.defect, "SocketDefect");
        }

        var cardTipLines = [displayName + " — " + formatGold(price)];
        if (vTag === "discount") {
          cardTipLines.push("СКИДКА");
        } else if (vTag === "markup") {
          cardTipLines.push("НАЦЕНКА");
        }
        if (sockInfo.text) {
          cardTipLines.push(sockInfo.text);
        }
        if (sockInfo.defect) {
          cardTipLines.push("⚠ " + sockInfo.defect);
        }
        if (purchased) {
          cardTipLines.push("Куплено");
        } else if (locked) {
          cardTipLines.push("Закреплён");
        }
        bindTextTooltip(card, cardTipLines.join("\n"));

        var btns = makeEl("Panel", card, "ShopCardBtns");
        var lockBtn = makeEl("Button", btns, "LockBtn");
        lockBtn.SetHasClass("Locked", locked);
        lockBtn.enabled = !purchased;
        makeLabel(lockBtn, locked ? "🔒 Закреплён" : "Закрепить", "");
        bindShopLock(lockBtn, "columns", cIdx);
        bindTextTooltip(lockBtn, locked ? "Снять закрепление перед обновлением" : "Закрепить слот при обновлении магазина");

        var buyBtn = makeEl("Button", btns, "BuyBtn");
        buyBtn.enabled = canTransact && !purchased && gold >= price;
        makeLabel(buyBtn, purchased ? "Куплено" : "Купить", "");
        bindShopBuy(buyBtn, "columns", cIdx, "component");
        bindTextTooltip(buyBtn, purchased ? "Уже куплено" : (gold < price ? "Недостаточно золота (" + formatGold(price) + ")" : "Купить " + displayName + " (" + formatGold(price) + ")"));
      }
    }

    // Special Offers Row (3 or 4+ with Oracle wheel_of_fortune)
    var specsEl = $("#ShopSpecials");
    clearPanel(specsEl);
    if (specs.length === 0) {
      makeLabel(specsEl, "Особые предложения отсутствуют.", "EmptyNote");
    } else {
      for (var s = 0; s < specs.length; s++) {
        var sp = specs[s];
        if (!sp) {
          continue;
        }
        var sIdx = asNum(sp.slotIndex, s + 1);
        var spKind = String(sp.kind || "snowflake");
        var spRar = String(sp.rarity || "common");
        var spPurchased = asBool(sp.purchased);
        var spLocked = asBool(sp.locked);
        var spPrice = asNum(sp.price, 0);
        var needsTarget = spKind === "passive_amp" || spKind === "defect_remover";

        var spCardCls = "SpecialCard";
        if (spKind === "scepter") {
          spCardCls += " KindScepter";
        } else if (spKind === "shard") {
          spCardCls += " KindShard";
        } else {
          spCardCls += " " + (RARITY_CLASSES[spRar] || "RarityCommon");
        }
        var spCard = makeEl("Panel", specsEl, spCardCls);
        spCard.SetHasClass("Purchased", spPurchased);
        spCard.SetHasClass("Locked", spLocked);

        var spTop = makeEl("Panel", spCard, "ShopCardTop");
        if (sp.itemName) {
          makeItemIcon(spTop, String(sp.itemName));
        } else {
          var iconBox = makeEl("Panel", spTop, "SpecialIconBox");
          makeLabel(iconBox, SPECIAL_GLYPHS[spKind] || "★", "");
        }
        var spKindLabel = SPECIAL_LABELS[spKind] || spKind.toUpperCase();
        var spDisplayName = String(sp.label || spKind);
        var spTitleCol = makeEl("Panel", spTop, "ShopCardTitleCol");
        makeLabel(spTitleCol, spKindLabel, "SpecialKindTag");
        makeLabel(spTitleCol, spDisplayName, "ShopCardName");
        makeLabel(spTitleCol, formatGold(spPrice), "ShopPrice");

        if (needsTarget) {
          makeLabel(spCard, selItem ? "→ " + getItemDisplayName(selItem) : "→ Нужен предмет", "SpecialTargetNote");
        }

        var spTipLines = [spKindLabel + ": " + spDisplayName + " — " + formatGold(spPrice)];
        if (needsTarget) {
          spTipLines.push(selItem ? ("Цель: " + getItemDisplayName(selItem)) : "Сначала выберите предмет-цель");
        }
        if (spPurchased) {
          spTipLines.push("Куплено");
        } else if (spLocked) {
          spTipLines.push("Закреплён");
        }
        bindTextTooltip(spCard, spTipLines.join("\n"));

        var spBtns = makeEl("Panel", spCard, "ShopCardBtns");
        var spLockBtn = makeEl("Button", spBtns, "LockBtn");
        spLockBtn.SetHasClass("Locked", spLocked);
        spLockBtn.enabled = !spPurchased;
        makeLabel(spLockBtn, spLocked ? "🔒" : "Замок", "");
        bindShopLock(spLockBtn, "specials", sIdx);
        bindTextTooltip(spLockBtn, spLocked ? "Снять закрепление перед обновлением" : "Закрепить слот при обновлении магазина");

        var spBuyBtn = makeEl("Button", spBtns, "BuyBtn");
        spBuyBtn.enabled = canTransact && !spPurchased && gold >= spPrice && (!needsTarget || Boolean(selItem));
        makeLabel(spBuyBtn, spPurchased ? "Куплено" : "Купить", "");
        bindShopBuy(spBuyBtn, "specials", sIdx, spKind);
        bindTextTooltip(spBuyBtn, spPurchased ? "Уже куплено" : (needsTarget && !selItem ? "Сначала выберите предмет-цель" : (gold < spPrice ? "Недостаточно золота (" + formatGold(spPrice) + ")" : "Купить " + spDisplayName + " (" + formatGold(spPrice) + ")")));
      }
    }

    // Footer buttons: Sell Selected, Permanent Heart & Reroll
    var sellBtn = $("#ShopSellSelectedBtn");
    if (sellBtn) {
      sellBtn.enabled = canTransact && Boolean(selItem);
      $("#ShopSellSelectedLabel").text = selItem ? ("Продать: " + getItemDisplayName(selItem) + " (50%)") : "Продать (выберите предмет)";
    }

    var heartBtn = $("#BuyHeartBtn");
    if (heartBtn) {
      var canBuyHeart = canTransact && hearts < maxHearts && gold >= heartCost;
      heartBtn.enabled = canBuyHeart;
      $("#BuyHeartLabel").text = hearts >= maxHearts ? "Максимум сердец (" + hearts + "/" + maxHearts + ")" : "Сердце +1 (" + formatGold(heartCost) + ")";
    }

    var rerollBtn = $("#RerollBtn");
    if (rerollBtn) {
      if (!shopInitialized) {
        rerollBtn.enabled = false;
        $("#RerollLabel").text = "Ожидание магазина...";
      } else {
        var canReroll = canTransact && (freeRerolls > 0 || gold >= rerollCost);
        rerollBtn.enabled = canReroll;
        $("#RerollLabel").text = freeRerolls > 0 ? "Бесплатно (" + String(freeRerolls) + ")" : "Обновить (" + formatGold(rerollCost) + ")";
      }
    }
  }

  // ------------------------------------------------------------------
  // 8. Snowflakes & Stats Drawer (#SnowflakesPanel)
  // ------------------------------------------------------------------
  function bindSelectItem(card, uid) {
    card.SetPanelEvent("onactivate", function () {
      selectedTargetItemUid = String(uid);
      renderAll();
    });
  }

  function bindSocketStash(btn, stashUid) {
    btn.SetPanelEvent("onactivate", function () {
      var sel = ensureValidSelectedItem();
      if (!sel) {
        showToast(false, "Сначала выберите предмет");
        showInlineFeedback("#SfFeedback", false, false, "Сначала выберите предмет-цель");
        return;
      }
      sendToServer(EVENTS_C2S.SNOWFLAKE_SOCKET, {
        stashUid: String(stashUid),
        targetItemUid: String(sel.uid)
      });
    });
  }

  function appendPills(parent, data, cls) {
    if (!data) {
      return 0;
    }
    var count = 0;
    if (typeof data.length === "number" || data["1"]) {
      var arr = toArray(data);
      for (var i = 0; i < arr.length; i++) {
        var entry = arr[i];
        var txt = "";
        if (entry && typeof entry === "object") {
          txt = String(entry.label || entry.id || entry.statKey || "");
          if (typeof entry.value !== "undefined" && entry.value !== null && entry.value !== "") {
            txt += ": " + String(entry.value);
          }
        } else if (entry !== null && typeof entry !== "undefined") {
          txt = String(entry);
        }
        if (txt) {
          makeLabel(parent, txt, cls);
          count += 1;
        }
      }
    } else {
      var keys = Object.keys(data);
      for (var k = 0; k < keys.length; k++) {
        var val = data[keys[k]];
        if (val !== null && typeof val !== "undefined" && val !== 0 && val !== "") {
          makeLabel(parent, keys[k] + ": " + String(val), cls);
          count += 1;
        }
      }
    }
    return count;
  }

  function renderSnowflakesPanel() {
    var panel = $("#SnowflakesPanel");
    if (!panel) {
      return;
    }
    panel.visible = snowflakesPanelOpen;
    if (!snowflakesPanelOpen) {
      return;
    }

    var sf = hudState && hudState.snowflakes ? hudState.snowflakes : {};
    var sfAgg = sf.aggregate ? sf.aggregate : sf;
    $("#SfCountBadge").text = "Снежинок: " + String(asNum(sfAgg.snowflakeCount, 0));
    $("#SfAmpBadge").text = "Усиление: +" + String(asNum(sfAgg.passiveAmpPct, 0)) + "%";

    // Summary stats & defects
    var sumEl = $("#SfSummary");
    clearPanel(sumEl);
    var statsRow = makeEl("Panel", sumEl, "SfSumRow");
    var statCount = appendPills(statsRow, sfAgg.stats || sfAgg.aggregatedStats, "SfStatPill");
    if (statCount === 0) {
      makeLabel(statsRow, "Активных суммарных бонусов пока нет.", "EmptyNote");
    }
    var defectData = sfAgg.defects || sfAgg.aggregatedDefects;
    var defectRow = makeEl("Panel", sumEl, "SfSumRow");
    var defCount = appendPills(defectRow, defectData, "SfDefectPill");
    defectRow.visible = defCount > 0;

    // Equipped items list
    var selItem = ensureValidSelectedItem();
    var itemsEl = $("#SfItemsList");
    clearPanel(itemsEl);
    var items = getOwnedItems();
    if (items.length === 0) {
      makeLabel(itemsEl, "Нет зарегистрированных предметов со слотами снежинок.", "EmptyNote");
    } else {
      for (var i = 0; i < items.length; i++) {
        var item = items[i];
        var uid = String(item.uid || ("it_" + (i + 1)));
        var isSel = uid === selectedTargetItemUid;
        var card = makeEl("Panel", itemsEl, "SfItemCard");
        card.SetHasClass("Selected", isSel);
        bindSelectItem(card, uid);

        var header = makeEl("Panel", card, "SfItemHeader");
        makeItemIcon(header, item.itemName);
        makeLabel(header, getItemDisplayName(item) + (isSel ? "  [ВЫБРАН]" : ""), "SfItemName");
        if (asNum(item.passiveAmpPct, 0) > 0) {
          makeLabel(header, "+" + String(asNum(item.passiveAmpPct, 0)) + "% пассивки", "MetaPillGold");
        }

        var socketsRow = makeEl("Panel", card, "SfSocketsRow");
        var socks = toArray(item.sockets);
        if (socks.length === 0) {
          makeLabel(socketsRow, "Пустой слот", "EmptyNote");
        } else {
          for (var si = 0; si < socks.length; si++) {
            var info = formatSocketLine(socks[si]);
            var chip = makeEl("Panel", socketsRow, "SfSocketChip " + info.cls);
            var rar = socks[si] && socks[si].rarity ? String(socks[si].rarity) : "common";
            var textCls = "SfSocketChipLabel " + (info.isNegative ? "" : (RARITY_TEXT_CLASSES[rar] || ""));
            makeLabel(chip, info.text, textCls);
            if (info.defect) {
              makeLabel(chip, "⚠ " + info.defect, "SfSocketChipDefect");
            }
          }
        }
      }
    }

    // Unmounted Stash
    var stashEl = $("#SfStashList");
    clearPanel(stashEl);
    var stash = toArray(sf.stash);
    if (stash.length === 0) {
      makeLabel(stashEl, "Тайник пуст. Купите снежинки или усилители в лавке.", "EmptyNote");
    } else {
      for (var st = 0; st < stash.length; st++) {
        var entry = stash[st];
        if (!entry) {
          continue;
        }
        var stUid = String(entry.uid || entry.stashUid || ("st_" + (st + 1)));
        var stRar = String(entry.rarity || "common");
        var row = makeEl("Panel", stashEl, "SfStashRow");
        var infoCol = makeEl("Panel", row, "SfStashInfo");
        makeLabel(infoCol, String(entry.label || entry.flakeId || entry.kind || "Снежинка"), "SfStashTitle " + (RARITY_TEXT_CLASSES[stRar] || ""));
        var meta = (entry.kind === "passive_amp" ? "Усилитель пассивки" : "Снежинка") + " · " + (RARITY_LABELS[stRar] || stRar);
        if (asNum(entry.ampPct, 0) > 0) {
          meta += " · +" + String(asNum(entry.ampPct, 0)) + "%";
        }
        makeLabel(infoCol, meta, "SfStashMeta");

        var sockBtn = makeEl("Button", row, "SocketBtn");
        sockBtn.enabled = Boolean(selItem);
        makeLabel(sockBtn, "Вставить в выбранный предмет", "");
        bindSocketStash(sockBtn, stUid);
      }
    }
  }

  function sendNpcAction(npcId, action, extra) {
    var payload = { npcId: String(npcId || ""), action: String(action || "") };
    if (extra && typeof extra === "object") {
      for (var k in extra) {
        if (extra.hasOwnProperty(k)) {
          payload[k] = extra[k];
        }
      }
    }
    sendToServer(EVENTS_C2S.NPC_ACTION, payload);
  }

  function makeNpcButton(parent, labelText, enabled, onClick) {
    var b = makeEl("Button", parent, "ActionBtn");
    b.enabled = Boolean(enabled);
    makeLabel(b, labelText, "");
    b.SetPanelEvent("onactivate", onClick);
    return b;
  }

  function renderNpcPrompt() {
    var prompt = $("#NpcInteractPrompt");
    if (!prompt) {
      return;
    }
    var nearNpc = npcState && npcState.nearbyNpc ? String(npcState.nearbyNpc) : "";
    var show = nearNpc !== "" && !asBool(npcState.modalOpen);
    prompt.visible = show;
    if (show) {
      var lbl = $("#NpcInteractLabel");
      if (lbl) {
        lbl.text = "Поговорить: " + String(npcState.nearbyLabel || nearNpc);
      }
    }
  }

  function renderNpcModal() {
    var modal = $("#NpcServiceModal");
    if (!modal) {
      return;
    }
    var isOpen = Boolean(npcState && asBool(npcState.modalOpen) && npcState.activeNpc);
    modal.visible = isOpen;
    if (!isOpen) {
      return;
    }
    var npcId = String(npcState.activeNpc || "");
    var d = npcState.npcData || {};
    var titleEl = $("#NpcModalTitle");
    if (titleEl) {
      titleEl.text = String(d.title || npcState.nearbyLabel || npcId);
    }
    var body = $("#NpcModalBody");
    clearPanel(body);
    var selItem = ensureValidSelectedItem();
    var selUid = selItem ? String(selItem.uid || "") : "";
    var isTest = Boolean(runState && (asBool(runState.test) || asBool(runState.testMode)));

    if (npcId === "master") {
      makeLabel(body, selItem ? ("Выбран предмет: " + getItemDisplayName(selItem)) : "Выберите предмет в «Снежинки и статы»", "EmptyNote");
      var services = toArray(d.services);
      for (var i = 0; i < services.length; i++) {
        (function (sv) {
          var costTxt = sv.cost > 0 ? (String(sv.cost) + "g") : (String(Math.round((sv.costPct || 0.75) * 100)) + "%");
          var txt = String(sv.label || sv.id) + " (" + costTxt + ")" + (asBool(sv.used) ? " [ИСПОЛЬЗ.]" : "");
          makeNpcButton(body, txt, !asBool(sv.used) && Boolean(selItem), function () {
            sendNpcAction("master", sv.id, { itemUid: selUid, socketIdx: 1 });
          });
        })(services[i]);
      }
      makeNpcButton(body, "Отдать в эскроу на заполнение (800g)", Boolean(selItem), function () {
        sendNpcAction("master", "escrow_fill", { itemUid: selUid });
      });
      if (isTest) {
        makeNpcButton(body, "Завершить тест-визит (вернуть эскроу: " + String(asNum(d.escrowCount, 0)) + ")", true, function () {
          sendNpcAction("master", "finish_test_visit", {});
        });
      }
    } else if (npcId === "mephistopheles") {
      makeLabel(body, "Принято сделок: " + String(asNum(d.acceptedCount, 0)), "EmptyNote");
      var offers = toArray(d.offers);
      for (var m = 0; m < offers.length; m++) {
        (function (of) {
          makeNpcButton(body, "Принять: " + String(of.label || of.id), !asBool(d.visited), function () {
            sendNpcAction("mephistopheles", "accept", { dealId: String(of.id || "") });
          });
        })(offers[m]);
      }
      makeNpcButton(body, "Обновить предложения (тест)", isTest, function () {
        sendNpcAction("mephistopheles", "roll", {});
      });
    } else if (npcId === "oracle") {
      makeLabel(body, "Активная карта: " + String(d.activeCard || "нет"), "EmptyNote");
      var predRow = makeEl("Panel", body, "ShopCardBtns");
      for (var st = 0; st <= 3; st++) {
        (function (starsVal) {
          makeNpcButton(predRow, String(starsVal) + "★", true, function () {
            sendNpcAction("oracle", "predict", { stars: starsVal });
          });
        })(st);
      }
      if (isTest) {
        makeNpcButton(body, "Проверить прогноз (тест)", true, function () {
          sendNpcAction("oracle", "resolve_test", {});
        });
      }
    } else if (npcId === "yaykin") {
      makeLabel(body, asBool(d.hasEgg) ? ("Яйцо активно · +" + String(asNum(d.reward, 3000)) + "g / -" + String(asNum(d.penalty, 1500)) + "g") : "Яйца нет", "EmptyNote");
      makeNpcButton(body, "Взять яйцо (Акт I, 2 слота)", !asBool(d.hasEgg), function () {
        sendNpcAction("yaykin", "take_egg", { double: 0 });
      });
      makeNpcButton(body, "Взять яйцо (Акт II x2, 2 слота)", !asBool(d.hasEgg), function () {
        sendNpcAction("yaykin", "take_egg", { double: 1 });
      });
      if (isTest) {
        makeNpcButton(body, "Разбить яйцо (тест смерти)", asBool(d.hasEgg), function () {
          sendNpcAction("yaykin", "break_test", {});
        });
        makeNpcButton(body, "Рассчитать награду босса (тест)", asBool(d.hasEgg) || asBool(d.broken), function () {
          sendNpcAction("yaykin", "settle_test", {});
        });
      }
    } else if (npcId === "timber") {
      makeLabel(body, "Сосен срублено: " + String(asNum(d.chopped, 0)) + " / " + String(asNum(d.total, 5)) + " · Стаков: " + String(asNum(d.stacks, 0)) + "/20", "EmptyNote");
      makeNpcButton(body, "Начать испытание (5 зимних сосен)", !asBool(d.trialActive), function () {
        sendNpcAction("timber", "start_trial", {});
      });
      if (asBool(d.trialActive)) {
        makeNpcButton(body, "Срубить следующую сосну", true, function () {
          sendNpcAction("timber", "chop_tree", {});
        });
      }
      var tCost = asNum(d.nextCost, 0);
      makeNpcButton(body, asNum(d.stacks, 0) < 20 ? ("Купить стак Reactive Armor (" + String(tCost) + "g)") : "Максимум стаков (20/20)", asNum(d.stacks, 0) < 20, function () {
        sendNpcAction("timber", "buy_stack", {});
      });
    } else if (npcId === "ogre_magi") {
      makeLabel(body, "Ударов: " + String(asNum(d.hits, 0)) + " · Мультикастов: " + String(asNum(d.multicasts, 0)) + (asBool(d.wonX5) ? " · ВЫПАЛО x5!" : ""), "EmptyNote");
      makeLabel(body, String(d.warning || ""), "SideCardHint");
      makeNpcButton(body, "Запустить силомер (20с)", !asBool(d.trialActive), function () {
        sendNpcAction("ogre_magi", "start_trial", {});
      });
      makeNpcButton(body, "Бросить мультикаст", true, function () {
        sendNpcAction("ogre_magi", "roll_multicast", {});
      });
      makeNpcButton(body, "Купить бафф Огра (400g)", true, function () {
        sendNpcAction("ogre_magi", "buy_buff", {});
      });
      makeNpcButton(body, "Обмен СИЛ→ИНТ", true, function () {
        sendNpcAction("ogre_magi", "swap_custom", { direction: "str_to_int", amount: 20 });
      });
      makeNpcButton(body, "Обмен ИНТ→СИЛ", true, function () {
        sendNpcAction("ogre_magi", "swap_custom", { direction: "int_to_str", amount: 20 });
      });
      makeNpcButton(body, "Полный обмен СИЛ↔ИНТ (x5)", asBool(d.wonX5) && !asBool(d.swapped), function () {
        sendNpcAction("ogre_magi", "swap_full", {});
      });
    } else if (npcId === "phoenix") {
      makeLabel(body, "Яйцо: " + String(asNum(d.hitsLeft, 20)) + "/" + String(asNum(d.maxHits, 20)) + (asBool(d.saved) ? " · СПАСЕНО" : ""), "EmptyNote");
      makeNpcButton(body, "Запустить защиту яйца Supernova", !asBool(d.trialActive), function () {
        sendNpcAction("phoenix", "start_trial", {});
      });
      if (isTest && asBool(d.trialActive)) {
        makeNpcButton(body, "Удар по яйцу (тест)", true, function () {
          sendNpcAction("phoenix", "egg_hit_test", {});
        });
        makeNpcButton(body, "Завершить защиту успешно (тест)", true, function () {
          sendNpcAction("phoenix", "complete_trial_test", {});
        });
      }
      makeNpcButton(body, asBool(d.ownsSave) ? "Перерождение уже активно" : "Купить Перерождение (" + String(asNum(d.cost, 1600)) + "g)", asBool(d.saved) && !asBool(d.ownsSave), function () {
        sendNpcAction("phoenix", "buy_save", {});
      });
    }
  }

  function renderAll() {
    if (runState) {
      renderBoard(runState);
    }
    renderHudBar();
    renderVoidLoan();
    renderCommonGifts();
    renderGifts();
    renderBhPoisonQueue();
    renderHeroTelemetry();
    renderShop();
    renderSnowflakesPanel();
    renderNpcPrompt();
    renderNpcModal();
  }

  // ------------------------------------------------------------------
  // 9. Preserved Hero Interactive Helpers (BH W radial, Techies cursor, Primal Beast Rock Throw fan)
  // ------------------------------------------------------------------
  function getLegacyFlags() {
    if (legacyGifts && typeof legacyGifts.flags !== "undefined") {
      return String(legacyGifts.flags);
    }
    return "";
  }

  function getBhPoisonData() {
    var enabled = false;
    var rawOrbs = null;
    if (hudState && hudState.bhPoison && typeof hudState.bhPoison === "object") {
      enabled = asBool(hudState.bhPoison.enabled);
      if (hudState.bhPoison.orbs) {
        rawOrbs = hudState.bhPoison.orbs;
      }
    } else if (hudState && hudState.abilityState && typeof hudState.abilityState.bhWheelEnabled !== "undefined") {
      enabled = asBool(hudState.abilityState.bhWheelEnabled);
      if (hudState.abilityState.bhMix) {
        rawOrbs = hudState.abilityState.bhMix;
      }
    } else if (legacyGifts && typeof legacyGifts.bhWheelEnabled !== "undefined") {
      enabled = legacyGifts.hero === "bounty_hunter" && asBool(legacyGifts.bhWheelEnabled);
      if (legacyGifts.bhMix) {
        rawOrbs = legacyGifts.bhMix;
      }
    } else {
      enabled = Boolean(legacyGifts && legacyGifts.hero === "bounty_hunter" && getLegacyFlags().charAt(1) === "1");
      if (legacyGifts && legacyGifts.bhMix) {
        rawOrbs = legacyGifts.bhMix;
      }
    }
    var orbs = [];
    if (rawOrbs !== null && typeof rawOrbs !== "undefined") {
      var arr = toArray(rawOrbs);
      for (var i = 0; i < Math.min(3, arr.length); i++) {
        var val = Math.floor(asNum(arr[i], 0));
        if (val >= 1 && val <= 3) {
          orbs.push(val);
        }
      }
    } else {
      orbs = [1, 2, 3];
    }
    return { enabled: enabled, orbs: orbs };
  }

  function getNowSec() {
    if (typeof Date !== "undefined" && typeof Date.now === "function") {
      return Date.now() / 1000;
    }
    if (typeof Game !== "undefined" && typeof Game.Time === "function") {
      return asNum(Game.Time(), 0);
    }
    return 0;
  }

  function isGamePausedClient() {
    try {
      if (typeof Game !== "undefined" && typeof Game.IsGamePaused === "function" && Game.IsGamePaused()) {
        return true;
      }
    } catch (err) {
      return false;
    }
    return false;
  }

  function isModalOverlayOpen() {
    if (shopPanelOpen || snowflakesPanelOpen || (npcState && asBool(npcState.modalOpen))) {
      return true;
    }
    var sp = $("#ShopPanel");
    if (sp && sp.visible) {
      return true;
    }
    var sfp = $("#SnowflakesPanel");
    if (sfp && sfp.visible) {
      return true;
    }
    var nm = $("#NpcServiceModal");
    if (nm && nm.visible) {
      return true;
    }
    return false;
  }

  function closeNpcModalLocal() {
    if (npcState && (asBool(npcState.modalOpen) || npcState.activeNpc)) {
      npcState.modalOpen = 0;
      npcState.activeNpc = "";
      sendNpcAction("", "close", {});
    }
  }

  function getLocalHeroEntityIndex() {
    if (typeof Players === "undefined" || typeof Players.GetPlayerHeroEntityIndex !== "function") {
      return -1;
    }
    try {
      var heroIdx = Players.GetPlayerHeroEntityIndex(getLocalPlayerId());
      return (typeof heroIdx === "number" && heroIdx >= 0) ? heroIdx : -1;
    } catch (err) {
      return -1;
    }
  }

  function isLocalHeroBountyHunter() {
    var heroIdx = getLocalHeroEntityIndex();
    if (heroIdx >= 0 && typeof Entities !== "undefined" && typeof Entities.GetUnitName === "function") {
      try {
        return Entities.GetUnitName(heroIdx) === "npc_dota_hero_bounty_hunter";
      } catch (err) {
        return false;
      }
    }
    if (hudState && hudState.hero && hudState.hero.kind) {
      return normalizeHeroKey(hudState.hero.kind) === "bounty_hunter";
    }
    if (legacyGifts && legacyGifts.hero) {
      return normalizeHeroKey(legacyGifts.hero) === "bounty_hunter";
    }
    return true;
  }

  function mapKeybindToCode(rawKey) {
    if (!rawKey || typeof rawKey !== "string") {
      return null;
    }
    var norm = rawKey.replace(/^\s+|\s+$/g, "").toUpperCase();
    if (norm.indexOf("KEY_") === 0) {
      norm = norm.slice(4);
    }
    if (norm.length !== 1 || !BH_KEYCODE_MAP.hasOwnProperty(norm)) {
      return null;
    }
    var code = (norm === "W" && typeof KEY_W === "number") ? KEY_W : BH_KEYCODE_MAP[norm];
    return { label: norm, code: code };
  }

  // Resolves BH Jinada (slot-1) keybind dynamically, defaulting safely to W (33).
  // LIMITATIONS (UNVERIFIED_L3 — require Source 2 L3/L4 confirmation):
  //  1. Quickcast on Key Down can dispatch a frame-0 cast order before the 150ms hold
  //     threshold expires and before wc_bh_wheel_state { open: 1 } reaches the server.
  //  2. Non-W custom keycode values in BH_KEYCODE_MAP and non-single-char binds (e.g.
  //     SPACE/MOUSE4) are unverified against live Dota 2 GameUI.IsKeyDown().
  //  3. Native Dota 2 chat-box focus detection is not exposed via a verified Panorama
  //     API here; players typing in chat frequently may use +wc_jinada_wheel / button.
  function resolveBhJinadaKey() {
    var heroIdx = getLocalHeroEntityIndex();
    var raw = "";
    try {
      if (heroIdx >= 0 && typeof Entities !== "undefined" && typeof Entities.GetAbilityByName === "function" &&
          typeof Abilities !== "undefined" && typeof Abilities.GetKeybind === "function") {
        var abIdx = Entities.GetAbilityByName(heroIdx, "bounty_hunter_jinada");
        if (typeof abIdx === "number" && abIdx >= 0) {
          raw = Abilities.GetKeybind(abIdx);
        }
      }
    } catch (err) {
      raw = "";
    }
    var mapped = mapKeybindToCode(raw);
    if (mapped) {
      return mapped;
    }
    try {
      if (typeof Game !== "undefined" && typeof Game.GetKeybindForAbility === "function") {
        raw = Game.GetKeybindForAbility(1);
      }
    } catch (err2) {
      raw = "";
    }
    mapped = mapKeybindToCode(raw);
    if (mapped) {
      return mapped;
    }
    return {
      label: BH_DEFAULT_KEY_LABEL,
      code: typeof KEY_W === "number" ? KEY_W : BH_DEFAULT_KEY_CODE
    };
  }

  function hasConflictingModifierKey() {
    if (typeof GameUI === "undefined") {
      return false;
    }
    try {
      if (typeof GameUI.IsAltDown === "function" && GameUI.IsAltDown()) {
        return true;
      }
      if (typeof GameUI.IsControlDown === "function" && GameUI.IsControlDown()) {
        return true;
      }
      if (typeof GameUI.IsShiftDown === "function" && GameUI.IsShiftDown()) {
        return true;
      }
    } catch (err) {
      return false;
    }
    return false;
  }

  function canOpenBhWheelByKey() {
    if (!bhWheelEnabled || !isLocalHeroBountyHunter()) {
      return false;
    }
    if (isGamePausedClient() || isModalOverlayOpen() || hasConflictingModifierKey()) {
      return false;
    }
    return true;
  }

  function updateBhHintLabel(keyLabel) {
    bhLastKeyLabel = keyLabel || BH_DEFAULT_KEY_LABEL;
  }

  function setBhOrbGroup(prefix, orbs) {
    var useCompactGlyph = (prefix === "Bh");
    for (var i = 0; i < 3; i++) {
      var orbEl = $("#" + prefix + "Orb" + String(i));
      var textEl = $("#" + prefix + "OrbText" + String(i));
      var code = i < orbs.length ? orbs[i] : 0;
      var info = BH_POISON_INFO[code] || null;
      if (orbEl) {
        orbEl.SetHasClass("BhOrbEmpty", !info);
        orbEl.SetHasClass("BhOrb1", code === 1);
        orbEl.SetHasClass("BhOrb2", code === 2);
        orbEl.SetHasClass("BhOrb3", code === 3);
      }
      if (textEl) {
        textEl.text = info ? (useCompactGlyph ? info.orbLabel : info.shortLabel) : "—";
      }
      if (useCompactGlyph) {
        bhOrbTips[i] = info ? info.tip : "";
      }
    }
  }

  function updateBhWheelVisuals() {
    for (var j = 0; j < 3; j++) {
      var secEl = $("#Mix" + String(j));
      if (secEl) {
        secEl.SetHasClass("Active", bhWheelSector === (j + 1));
      }
    }
    var centerEl = $("#MixCenter");
    if (centerEl) {
      centerEl.SetHasClass("Armed", !bhWheelNeedsCenterToStart && bhWheelArmed);
    }
    var centerLbl = $("#MixCenterLabel");
    if (centerLbl) {
      if (bhWheelNeedsCenterToStart) {
        centerLbl.text = "В центр для старта";
      } else {
        centerLbl.text = bhWheelArmed ? "Выбор готов" : "В центр для повтора";
      }
    }
  }

  function closeBhWheel() {
    if (bhWheelServerOpen) {
      sendToServer(EVENTS_LEGACY_C2S.BH_WHEEL_STATE, { open: 0 });
      bhWheelServerOpen = false;
      bhWheelLastKeepaliveAt = 0;
    }
    bhWheelActive = false;
    bhWheelOpenedBy = "";
    bhWheelOrigin = null;
    bhWheelSector = 0;
    lastQueuedSector = 0;
    needsCenterForSame = false;
    bhWheelNeedsCenterToStart = false;
    bhWheelArmed = true;
    var wheelEl = $("#BhWheel");
    if (wheelEl) {
      wheelEl.visible = false;
    }
    updateBhWheelVisuals();
  }

  function updateBhWheelCursor() {
    var wheelEl = $("#BhWheel");
    if (!wheelEl || !bhWheelActive || !bhWheelOrigin) {
      return;
    }
    if (typeof GameUI === "undefined" || typeof GameUI.GetCursorPosition !== "function") {
      return;
    }
    var xy = GameUI.GetCursorPosition();
    if (!xy || !isFinite(xy[0]) || !isFinite(xy[1])) {
      return;
    }
    var root = $.GetContextPanel();
    var scaleX = Math.max(0.01, asNum(root && root.actualuiscale_x, 1));
    var scaleY = Math.max(0.01, asNum(root && root.actualuiscale_y, 1));
    var dx = (xy[0] - bhWheelOrigin[0]) / scaleX;
    var dy = (xy[1] - bhWheelOrigin[1]) / scaleY;
    var dzSq = BH_WHEEL_NEUTRAL_RADIUS * BH_WHEEL_NEUTRAL_RADIUS;
    if (dx * dx + dy * dy <= dzSq) {
      bhWheelSector = 0;
      lastQueuedSector = 0;
      needsCenterForSame = false;
      bhWheelNeedsCenterToStart = false;
      bhWheelArmed = true;
    } else {
      var nextSector = dy < -Math.abs(dx) * 0.577 ? 1 : (dx >= 0 ? 2 : 3);
      bhWheelSector = nextSector;
      if (!bhWheelNeedsCenterToStart && (!needsCenterForSame || nextSector !== lastQueuedSector)) {
        sendToServer(EVENTS_LEGACY_C2S.BH_MIX, { part: nextSector });
        lastQueuedSector = nextSector;
        needsCenterForSame = true;
        bhWheelArmed = false;
      }
    }
    updateBhWheelVisuals();
  }

  function bhWheelTick() {
    bhWheelPollScheduled = false;
    if (!bhWheelEnabled && !bhWheelActive && !bhWheelServerOpen) {
      bhKeyDownAt = 0;
      bhKeyBlockedUntilRelease = false;
      return;
    }
    try {
      if (!bhWheelEnabled || !isLocalHeroBountyHunter()) {
        bhKeyDownAt = 0;
        bhKeyBlockedUntilRelease = false;
        if (bhWheelActive || bhWheelServerOpen) {
          closeBhWheel();
        }
        return;
      }
      var nowSec = getNowSec();
      var keyInfo = resolveBhJinadaKey();
      if (keyInfo.label !== bhLastKeyLabel) {
        bhLastKeyLabel = keyInfo.label;
        updateBhHintLabel(bhLastKeyLabel);
      }
      var down = false;
      if (typeof GameUI !== "undefined" && typeof GameUI.IsKeyDown === "function") {
        down = Boolean(GameUI.IsKeyDown(keyInfo.code));
      }
      if (bhWheelActive) {
        if (isGamePausedClient() || isModalOverlayOpen()) {
          closeBhWheel();
          bhKeyDownAt = 0;
          if (down) {
            bhKeyBlockedUntilRelease = true;
          }
        } else if (bhWheelOpenedBy === "key" && !down) {
          closeBhWheel();
          bhKeyDownAt = 0;
          bhKeyBlockedUntilRelease = false;
        } else {
          updateBhWheelCursor();
          if (bhWheelServerOpen && (nowSec - bhWheelLastKeepaliveAt) >= BH_WHEEL_KEEPALIVE_SEC) {
            sendToServer(EVENTS_LEGACY_C2S.BH_WHEEL_STATE, { open: 1 });
            bhWheelLastKeepaliveAt = nowSec;
          }
        }
      } else {
        if (!down) {
          bhKeyDownAt = 0;
          bhKeyBlockedUntilRelease = false;
        } else if (!bhKeyBlockedUntilRelease) {
          if (!canOpenBhWheelByKey()) {
            bhKeyDownAt = 0;
            bhKeyBlockedUntilRelease = true;
          } else if (bhKeyDownAt <= 0) {
            bhKeyDownAt = nowSec;
          } else if ((nowSec - bhKeyDownAt) >= BH_WHEEL_HOLD_DELAY_SEC) {
            bhKeyDownAt = 0;
            openBhWheel("key");
          }
        }
      }
    } catch (err) {
      // Never permanently drop the scheduler while BH G2 is active
    }
    if (bhWheelEnabled || bhWheelActive || bhWheelServerOpen) {
      bhWheelPollScheduled = true;
      $.Schedule(0.03, bhWheelTick);
    }
  }

  function ensureBhWheelPoll() {
    if (bhWheelPollScheduled) {
      return;
    }
    bhWheelPollScheduled = true;
    $.Schedule(0.03, bhWheelTick);
  }

  function openBhWheel(source) {
    if (!bhWheelEnabled || !isLocalHeroBountyHunter() || isGamePausedClient() || isModalOverlayOpen()) {
      return;
    }
    if (bhWheelActive) {
      return;
    }
    var wheelEl = $("#BhWheel");
    if (!wheelEl) {
      return;
    }
    var root = $.GetContextPanel();
    var xy = [0, 0];
    if (typeof GameUI !== "undefined" && typeof GameUI.GetCursorPosition === "function") {
      try {
        var rawXy = GameUI.GetCursorPosition();
        if (rawXy && isFinite(rawXy[0]) && isFinite(rawXy[1])) {
          xy = [rawXy[0], rawXy[1]];
        }
      } catch (err) {
        xy = [0, 0];
      }
    }
    var scaleX = Math.max(0.01, asNum(root && root.actualuiscale_x, 1));
    var scaleY = Math.max(0.01, asNum(root && root.actualuiscale_y, 1));
    // UNVERIFIED_L3: actuallayoutwidth/height & Game.GetScreenWidth/Height DPI scaling
    // across non-16:9 resolutions requires L3/L4 engine confirmation.
    var viewW = asNum(root && root.actuallayoutwidth, 0) / scaleX;
    var viewH = asNum(root && root.actuallayoutheight, 0) / scaleY;
    if (!(viewW > 0)) {
      viewW = (typeof Game !== "undefined" && typeof Game.GetScreenWidth === "function") ? (asNum(Game.GetScreenWidth(), 1920) / scaleX) : 1920;
    }
    if (!(viewH > 0)) {
      viewH = (typeof Game !== "undefined" && typeof Game.GetScreenHeight === "function") ? (asNum(Game.GetScreenHeight(), 1080) / scaleY) : 1080;
    }
    var cx = xy[0] / scaleX;
    var cy = xy[1] / scaleY;
    var rawLeft = cx - BH_WHEEL_HALF_W;
    var rawTop = cy - BH_WHEEL_HALF_H;
    var maxLeft = Math.max(BH_WHEEL_MARGIN_PX, viewW - BH_WHEEL_W - BH_WHEEL_MARGIN_PX);
    var maxTop = Math.max(BH_WHEEL_MARGIN_PX, viewH - BH_WHEEL_H - BH_WHEEL_MARGIN_PX);
    var left = Math.max(BH_WHEEL_MARGIN_PX, Math.min(rawLeft, maxLeft));
    var top = Math.max(BH_WHEEL_MARGIN_PX, Math.min(rawTop, maxTop));
    var centerX = left + BH_WHEEL_HALF_W;
    var centerY = top + BH_WHEEL_HALF_H;
    var dxOpen = cx - centerX;
    var dyOpen = cy - centerY;
    var wasClamped = (Math.abs(left - rawLeft) > 0.5) || (Math.abs(top - rawTop) > 0.5);

    bhWheelOrigin = [centerX * scaleX, centerY * scaleY];
    bhWheelActive = true;
    bhWheelOpenedBy = source || "cmd";
    bhWheelArmed = true;
    bhWheelSector = 0;
    lastQueuedSector = 0;
    needsCenterForSame = false;
    bhWheelNeedsCenterToStart = wasClamped && ((dxOpen * dxOpen + dyOpen * dyOpen) > (BH_WHEEL_NEUTRAL_RADIUS * BH_WHEEL_NEUTRAL_RADIUS));
    wheelEl.style.position = String(left) + "px " + String(top) + "px 0px";
    wheelEl.visible = true;
    setBhOrbGroup("BhWheel", getBhPoisonData().orbs);
    sendToServer(EVENTS_LEGACY_C2S.BH_WHEEL_STATE, { open: 1 });
    bhWheelServerOpen = true;
    bhWheelLastKeepaliveAt = getNowSec();
    updateBhWheelVisuals();
    ensureBhWheelPoll();
  }

  function renderBhPoisonQueue() {
    var data = getBhPoisonData();
    bhWheelEnabled = data.enabled;
    var queueEl = $("#BhPoisonQueue");
    if (queueEl) {
      queueEl.visible = bhWheelEnabled;
    }
    if (!bhWheelEnabled) {
      bhKeyDownAt = 0;
      bhKeyBlockedUntilRelease = false;
      if (bhWheelActive || bhWheelServerOpen) {
        closeBhWheel();
      }
      return;
    }
    setBhOrbGroup("Bh", data.orbs);
    setBhOrbGroup("BhWheel", data.orbs);
    var keyInfo = resolveBhJinadaKey();
    bhLastKeyLabel = keyInfo.label;
    updateBhHintLabel(bhLastKeyLabel);
    updateBhWheelVisuals();
    ensureBhWheelPoll();
  }

  function preview() {
    if (!legacyGifts || !legacyGifts.fan) {
      while (circles.length) {
        var oldFx = circles.pop();
        Particles.DestroyParticleEffect(oldFx, true);
        Particles.ReleaseParticleIndex(oldFx);
      }
      previewing = false;
      return;
    }
    var cfg = legacyGifts.fan;
    var id = Abilities.GetLocalPlayerActiveAbility();
    var cursorPos = (typeof GameUI !== "undefined" && typeof GameUI.GetCursorPosition === "function") ? GameUI.GetCursorPosition() : null;
    var aim = cfg && id >= 0 && Abilities.GetAbilityName(id) === "wc_primal_beast_rock_throw" && cursorPos && GameUI.GetScreenWorldPosition(cursorPos);
    var heroEnt = Players.GetPlayerHeroEntityIndex(Players.GetLocalPlayer());
    var p = (aim && heroEnt >= 0) ? Entities.GetAbsOrigin(heroEnt) : null;
    if (!aim || !p) {
      while (circles.length) {
        var fx = circles.pop();
        Particles.DestroyParticleEffect(fx, true);
        Particles.ReleaseParticleIndex(fx);
      }
    } else {
      var x = aim[0] - p[0];
      var y = aim[1] - p[1];
      var r = Math.min(cfg.range, Math.max(cfg.minRange, Math.sqrt(x * x + y * y)));
      var step = Math.min(cfg.fan * Math.PI / 900, cfg.spacing / r);
      for (var i = 0; i < 6; i++) {
        var angle = Math.atan2(y, x) + (i - 2.5) * step;
        if (i === circles.length) {
          circles.push(Particles.CreateParticle("particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf", ParticleAttachment_t.PATTACH_WORLDORIGIN, -1));
        }
        Particles.SetParticleControl(circles[i], 0, [p[0] + r * Math.cos(angle), p[1] + r * Math.sin(angle), aim[2] + 12]);
        Particles.SetParticleControl(circles[i], 1, [225, 225, 225]);
      }
    }
    if (cfg) {
      $.Schedule(aim ? 0.03 : 0.12, preview);
    } else {
      previewing = false;
    }
  }

  // ------------------------------------------------------------------
  // 10. Wire UI Button Events & Subscriptions
  // ------------------------------------------------------------------
  setPanelVisible("#Board", false);
  setPanelVisible("#Gifts", false);
  setPanelVisible("#Toast", false);
  setPanelVisible("#VoidLoanPanel", false);
  setPanelVisible("#CommonGiftsBar", false);
  setPanelVisible("#LichOverheadBar", false);
  setPanelVisible("#BhPoisonQueue", false);
  setPanelVisible("#BhWheel", false);
  setPanelVisible("#AbilityMetrics", false);
  setPanelVisible("#ShopPanel", false);
  setPanelVisible("#SnowflakesPanel", false);
  setPanelVisible("#ShopFeedback", false);
  setPanelVisible("#SfFeedback", false);
  setPanelVisible("#NpcModalFeedback", false);

  for (var gi = 1; gi <= 5; gi++) {
    bindGiftButton(gi);
  }

  $("#ShopToggle").SetPanelEvent("onactivate", function () {
    shopPanelOpen = !shopPanelOpen;
    if (shopPanelOpen) {
      snowflakesPanelOpen = false;
      closeNpcModalLocal();
      if (bhWheelActive) {
        closeBhWheel();
      }
    }
    renderAll();
  });

  $("#ShopClose").SetPanelEvent("onactivate", function () {
    shopPanelOpen = false;
    sendToServer(EVENTS_C2S.SHOP_OPEN_CLOSE, { open: 0 });
    renderAll();
  });

  $("#SnowflakesToggle").SetPanelEvent("onactivate", function () {
    snowflakesPanelOpen = !snowflakesPanelOpen;
    if (snowflakesPanelOpen) {
      shopPanelOpen = false;
      if (bhWheelActive) {
        closeBhWheel();
      }
    }
    renderAll();
  });

  $("#SnowflakesClose").SetPanelEvent("onactivate", function () {
    snowflakesPanelOpen = false;
    renderAll();
  });

  $("#ShopTargetCycleBtn").SetPanelEvent("onactivate", function () {
    cycleSelectedItem();
  });

  $("#ShopSellSelectedBtn").SetPanelEvent("onactivate", function () {
    var sel = ensureValidSelectedItem();
    if (!sel) {
      showToast(false, "Сначала выберите предмет в «Снежинки и статы»");
      return;
    }
    sendToServer(EVENTS_C2S.SHOP_SELL_ITEM, { itemUid: String(sel.uid) });
  });

  $("#NpcInteractBtn").SetPanelEvent("onactivate", function () {
    if (npcState && npcState.nearbyNpc) {
      sendNpcAction(npcState.nearbyNpc, "open", {});
    }
  });

  $("#NpcModalClose").SetPanelEvent("onactivate", function () {
    npcState.modalOpen = 0;
    npcState.activeNpc = "";
    sendNpcAction("", "close", {});
    renderAll();
  });

  $("#BuyHeartBtn").SetPanelEvent("onactivate", function () {
    var shop = shopState || {};
    var canTransact = shop && typeof shop.canTransact !== "undefined" ? asBool(shop.canTransact) : true;
    if (!canTransact) {
      return;
    }
    sendToServer(EVENTS_C2S.SHOP_BUY_HEART, {});
  });

  $("#RerollBtn").SetPanelEvent("onactivate", function () {
    var shop = shopState || {};
    var cols = toArray(shop.columns);
    var specs = toArray(shop.specials);
    var initialized = shop && typeof shop.initialized !== "undefined" ? asBool(shop.initialized) : (cols.length > 0 || specs.length > 0);
    var canTransact = shop && typeof shop.canTransact !== "undefined" ? asBool(shop.canTransact) : true;
    if (!initialized || !canTransact) {
      return;
    }
    sendToServer(EVENTS_C2S.SHOP_REROLL, {});
  });

  $("#VoidLoanBtn").SetPanelEvent("onactivate", function () {
    sendToServer(EVENTS_C2S.VOID_LOAN_TAKE, {});
  });

  $("#ConsumeRuneBtn").SetPanelEvent("onactivate", function () {
    sendToServer(EVENTS_C2S.COMMON_GIFT_ACTION, { action: "consume_rune" });
  });

  $("#HeritageUpgradeBtn").SetPanelEvent("onactivate", function () {
    var sel = ensureValidSelectedItem();
    if (!sel) {
      showToast(false, "Сначала выберите предмет в «Снежинки и статы»");
      return;
    }
    sendToServer(EVENTS_C2S.COMMON_GIFT_ACTION, {
      action: "heritage_upgrade",
      targetItemUid: String(sel.uid)
    });
  });

  function bindBhOrbTooltip(idx) {
    var orbEl = $("#BhOrb" + String(idx));
    if (!orbEl) {
      return;
    }
    orbEl.SetPanelEvent("onmouseover", function () {
      var tip = bhOrbTips[idx];
      if (tip) {
        $.DispatchEvent("DOTAShowTextTooltip", orbEl, tip);
      }
    });
    orbEl.SetPanelEvent("onmouseout", function () {
      $.DispatchEvent("DOTAHideTextTooltip");
    });
  }
  for (var bi = 0; bi < 3; bi++) {
    bindBhOrbTooltip(bi);
  }

  if (typeof Game !== "undefined" && typeof Game.AddCommand === "function") {
    try {
      Game.AddCommand("+wc_jinada_wheel", function () {
        openBhWheel("cmd");
      }, "", 0);
      Game.AddCommand("-wc_jinada_wheel", function () {
        if (bhWheelOpenedBy === "cmd") {
          closeBhWheel();
        }
      }, "", 0);
    } catch (err) {
      // Ignore if host environment rejects command registration
    }
  }

  // Legacy event subscriptions (preserved)
  GameEvents.Subscribe("winter_state", function (s) {
    boardState = s;
    mergeRunStates();
    renderAll();
  });

  GameEvents.Subscribe("winter_gifts", function (s) {
    legacyGifts = s;
    renderAll();
    if (s && s.fan && !previewing && typeof GameUI !== "undefined") {
      previewing = true;
      preview();
    }
  });

  var lastAimWorldPos = null;
  function sampleAimWorldPos(xy) {
    if (!xy || typeof xy[0] !== "number" || typeof xy[1] !== "number") {
      return lastAimWorldPos;
    }
    var p = null;
    try {
      p = GameUI.GetScreenWorldPosition(xy[0], xy[1]);
    } catch (err2) {
      p = null;
    }
    if (!p || !isFinite(p[0]) || !isFinite(p[1])) {
      try {
        p = GameUI.GetScreenWorldPosition(xy);
      } catch (err1) {
        p = null;
      }
    }
    if (p && isFinite(p[0]) && isFinite(p[1])) {
      lastAimWorldPos = [p[0], p[1]];
    }
    return lastAimWorldPos;
  }

  GameEvents.Subscribe("wc_aim", function (e) {
    if (!e) {
      return;
    }
    if (asNum(e.active, 0) === 1) {
      aiming = e.token;
      aimGen += 1;
      lastAimWorldPos = null;
      var myGen = aimGen;
      var myToken = e.token;
      function sample() {
        if (myGen !== aimGen || !aiming || aiming !== myToken) {
          return;
        }
        if (!isGamePausedClient() && typeof GameUI !== "undefined" &&
            typeof GameUI.GetCursorPosition === "function" &&
            typeof GameUI.GetScreenWorldPosition === "function") {
          var xy = GameUI.GetCursorPosition();
          var p = sampleAimWorldPos(xy);
          if (p && isFinite(p[0]) && isFinite(p[1])) {
            sendToServer("wc_cursor", { token: aiming, x: p[0], y: p[1] });
          }
        }
        $.Schedule(0.05, sample);
      }
      sample();
    } else if (!e.token || aiming === e.token) {
      aiming = null;
      aimGen += 1;
      lastAimWorldPos = null;
    }
  });

  // New S2C feedback event
  GameEvents.Subscribe(EVENTS_S2C.FEEDBACK, function (e) {
    if (!e) {
      return;
    }
    var ok = asBool(e.ok);
    var msg = e.message || e.reason || (ok ? "Готово" : "Ошибка");
    showToast(ok, msg);
    if (e.category === "shop") {
      showInlineFeedback("#ShopFeedback", true, ok, msg);
    } else if (e.category === "snowflake") {
      showInlineFeedback("#SfFeedback", false, ok, msg);
    } else if (e.category === "npc") {
      var nf = $("#NpcModalFeedback");
      if (nf) {
        npcFeedbackGen += 1;
        var myNpcGen = npcFeedbackGen;
        nf.text = String(msg);
        nf.SetHasClass("Ok", ok);
        nf.SetHasClass("Err", !ok);
        nf.visible = true;
        $.Schedule(3.5, function () {
          if (myNpcGen === npcFeedbackGen && nf) {
            nf.visible = false;
          }
        });
      }
    }
  });

  GameEvents.Subscribe(EVENTS_S2C.SHOP_MODAL, function (e) {
    if (!e) {
      return;
    }
    shopPanelOpen = asBool(e.open);
    if (shopPanelOpen) {
      snowflakesPanelOpen = false;
      closeNpcModalLocal();
    }
    renderAll();
  });

  GameEvents.Subscribe(EVENTS_S2C.NPC_STATE, function (e) {
    if (!e) {
      return;
    }
    npcState = {
      nearbyNpc: String(e.nearbyNpc || ""),
      nearbyLabel: String(e.nearbyLabel || ""),
      inShopRange: asNum(e.inShopRange, 0),
      shopId: String(e.shopId || ""),
      modalOpen: asNum(e.modalOpen, 0),
      activeNpc: String(e.activeNpc || ""),
      npcData: e.npcData || {}
    };
    if (asBool(npcState.modalOpen) && shopPanelOpen) {
      shopPanelOpen = false;
      sendToServer(EVENTS_C2S.SHOP_OPEN_CLOSE, { open: 0 });
    }
    renderAll();
  });

  // CustomNetTables lifecycle
  if (typeof CustomNetTables !== "undefined") {
    var pk = playerKey();
    if (typeof CustomNetTables.GetTableValue === "function") {
      runNetState = CustomNetTables.GetTableValue(NET_TABLES.RUN, NET_KEYS.RUN_STATE) || runNetState;
      mergeRunStates();
      hudState = CustomNetTables.GetTableValue(NET_TABLES.HUD, pk) || hudState;
      shopState = CustomNetTables.GetTableValue(NET_TABLES.SHOP, pk) || shopState;
    }
    if (typeof CustomNetTables.SubscribeNetTableListener === "function") {
      CustomNetTables.SubscribeNetTableListener(NET_TABLES.RUN, function (tableName, key, value) {
        if (key === NET_KEYS.RUN_STATE && value) {
          runNetState = value;
          mergeRunStates();
          renderAll();
        }
      });
      CustomNetTables.SubscribeNetTableListener(NET_TABLES.HUD, function (tableName, key, value) {
        if (key === playerKey() && value) {
          hudState = value;
          renderAll();
        }
      });
      CustomNetTables.SubscribeNetTableListener(NET_TABLES.SHOP, function (tableName, key, value) {
        if (key === playerKey() && value) {
          shopState = value;
          renderAll();
        }
      });
    }
  }

  renderAll();
  sendToServer(EVENTS_C2S.UI_REQUEST_SYNC, {});
})();

// Universal Test Tools Panel (#WinterTests) — preserved verbatim protocol, ES5 syntax
(function () {
  var page = $.GetContextPanel();

  function make(type, parent, id, style) {
    var p = $.CreatePanel(type, parent, id);
    var keys = Object.keys(style);
    for (var i = 0; i < keys.length; i++) {
      var k = keys[i];
      p.style[k] = style[k];
    }
    return p;
  }

  function label(parent, text, color) {
    var l = make("Label", parent, "", {
      fontSize: "16px",
      color: color || "#e2f2ff",
      verticalAlign: "center",
      horizontalAlign: "center"
    });
    l.hittest = false;
    l.text = text;
    return l;
  }

  function button(parent, title, width, fn, bg) {
    var b = make("Button", parent, "", {
      width: width + "px",
      height: "34px",
      margin: "2px",
      backgroundColor: bg || "#203e54",
      border: "1px solid #51819a"
    });
    b.SetPanelEvent("onactivate", fn);
    b.SetPanelEvent("onmouseover", function () { b.style.brightness = "1.55"; });
    b.SetPanelEvent("onmouseout", function () { b.style.brightness = "1"; });
    return label(b, title);
  }

  var root, body, toggle, searchEntry, tabs, actions, detail, status, feedback, diag, manifest;
  var state = {};
  var parts = {};
  var category = "heroes";
  var opened = false;
  var query = "";

  function values(x) {
    return Object.keys(x || {}).sort(function (a, b) {
      return Number(a) - Number(b);
    }).map(function (k) {
      return x[k];
    });
  }

  function request(full) {
    GameEvents.SendCustomGameEventToServer("wc_dev_request_state", {
      includeManifest: full ? 1 : 0,
      chunked: 1
    });
  }

  function poll() {
    if (opened) {
      request(!manifest);
    }
    $.Schedule(opened ? 1 : 3, poll);
  }

  function row(parent) {
    return make("Panel", parent, "", { flowChildren: "right" });
  }

  function reset(p) {
    p.RemoveAndDeleteChildren();
  }

  function bindCycle(line, entry, opts) {
    button(line, "›", 44, function () {
      entry.text = String(opts[(opts.indexOf(entry.text) + 1) % opts.length]);
    });
  }

  function choose(a) {
    reset(detail);
    var fields = {};
    var pList = values(a.params);
    for (var i = 0; i < pList.length; i++) {
      var f = pList[i];
      var line = row(detail);
      label(line, f.label + "  ", "#aac9e0").style.width = "124px";
      var entry = make("TextEntry", line, "", {
        width: "202px",
        height: "32px",
        fontSize: "16px",
        color: "#ffffff",
        backgroundColor: "#101c27"
      });
      var opts = values(f.options);
      var key = f.name;
      var bosses = values(state.bosses);
      if (key === "hero") {
        opts = values(manifest.heroes.active).concat(values(manifest.heroes.deferred));
      }
      if (key === "kind") {
        opts = values(manifest.unitCatalog).map(function (u) { return u.kind; });
      }
      if (key === "encounterId") {
        opts = values(manifest.encounters).map(function (u) { return u.id; });
      }
      if (key === "bossId") {
        opts = values(["boss.select", "boss.start"].indexOf(a.id) >= 0 ? manifest.bosses : bosses).map(function (u) { return u.id; });
      }
      if (key === "patternId" || key === "phase") {
        opts = [].concat.apply([], bosses.map(function (b) {
          return values(key === "phase" ? b.phases : b.patterns);
        }));
      }
      if (key === "enabled" || key === "state") {
        opts = ["toggle", "on", "off"];
      }
      if (f.type === "boolean") {
        opts = ["false", "true"];
      }
      if (key === "side") {
        opts = ["enemy", "ally"];
      }
      entry.text = String(f.default !== null && typeof f.default !== "undefined" ? f.default : (opts.length ? opts[0] : (f.min !== null && typeof f.min !== "undefined" ? f.min : "")));
      if (opts.length) {
        bindCycle(line, entry, opts);
      }
      fields[key] = { entry: entry, type: f.type };
    }

    function fire() {
      var params = {};
      for (var k in fields) {
        if (!fields.hasOwnProperty(k)) {
          continue;
        }
        var fld = fields[k];
        var x = fld.entry.text;
        if (x === "") {
          continue;
        }
        if (fld.type === "number" && !isFinite(Number(x))) {
          feedback.text = "Введите число в " + k;
          return;
        }
        params[k] = fld.type === "number" ? Number(x) : x;
      }
      var unit = Players.GetLocalPlayerPortraitUnit();
      var payload = { actionId: a.id, params: params };
      if (unit >= 0 && unit !== Players.GetPlayerHeroEntityIndex(Players.GetLocalPlayer())) {
        payload.targetEntIndex = unit;
      }
      feedback.text = "Выполняется…";
      GameEvents.SendCustomGameEventToServer("wc_dev_action", payload);
    }

    if (Object.keys(fields).length) {
      button(detail, "Выполнить • " + a.label, 380, fire, "#235e55");
    } else {
      fire();
    }
  }

  function bindCategoryBtn(group, cat) {
    button(group, cat.label, 96, function () {
      category = cat.id;
      query = "";
      if (searchEntry) {
        searchEntry.text = "";
      }
      draw();
    }, category === cat.id ? "#87632f" : "#203e54");
  }

  function bindActionBtn(act) {
    button(actions, act.label, 388, function () {
      choose(act);
    });
  }

  function draw() {
    reset(tabs);
    reset(actions);
    reset(detail);
    var group;
    var cats = values(manifest.categories);
    for (var i = 0; i < cats.length; i++) {
      if (i % 4 === 0) {
        group = row(tabs);
      }
      bindCategoryBtn(group, cats[i]);
    }
    var q = String(query || "").toLowerCase();
    var acts = values(manifest.actions);
    for (var j = 0; j < acts.length; j++) {
      var a = acts[j];
      var matchQ = q !== "" && (String(a.label || "").toLowerCase().indexOf(q) >= 0 || String(a.id || "").toLowerCase().indexOf(q) >= 0);
      if (q !== "" ? matchQ : a.category === category) {
        bindActionBtn(a);
      }
    }
  }

  function build() {
    root = make("Panel", page, "WinterTests", {
      flowChildren: "down",
      marginLeft: "16px",
      marginTop: "124px"
    });
    root.hittest = false;
    toggle = button(root, "ТЕСТЫ  +", 104, function () {
      opened = !opened;
      body.visible = opened;
      toggle.text = opened ? "СВЕРНУТЬ" : "ТЕСТЫ  +";
      if (opened) {
        manifest = null;
        parts = {};
        reset(actions);
        reset(detail);
        reset(tabs);
        request(true);
      }
    });
    body = make("Panel", root, "", {
      flowChildren: "down",
      width: "424px",
      maxHeight: "740px",
      padding: "10px",
      backgroundColor: "#0b1926f9",
      border: "1px solid #5685a0"
    });
    body.visible = false;
    status = label(body, "Загрузка…", "#ffc478");
    var sRow = row(body);
    searchEntry = make("TextEntry", sRow, "", {
      width: "328px",
      height: "30px",
      fontSize: "15px",
      color: "#ffffff",
      backgroundColor: "#101c27",
      marginBottom: "4px"
    });
    searchEntry.placeholder = "Поиск действия…";
    button(sRow, "Найти", 64, function () {
      query = searchEntry.text || "";
      if (manifest) {
        draw();
      }
    }, "#23506b");
    tabs = make("Panel", body, "", { flowChildren: "down" });
    actions = make("Panel", body, "", {
      flowChildren: "down",
      width: "100%",
      height: "260px",
      overflow: "squish scroll"
    });
    detail = make("Panel", body, "", {
      flowChildren: "down",
      width: "100%",
      maxHeight: "158px",
      overflow: "squish scroll"
    });
    feedback = label(body, "Для выбора цели выделите юнита", "#b0e8c9");
    diag = label(body, "", "#a9d8fa");
    var wrapList = [diag, feedback, status];
    for (var i = 0; i < wrapList.length; i++) {
      wrapList[i].style.width = "100%";
      wrapList[i].style.maxHeight = "58px";
      wrapList[i].style.whiteSpace = "normal";
    }
    $.Schedule(3, poll);
  }

  GameEvents.Subscribe("winter_state", function (s) {
    if (Number(s.test) !== 1) {
      opened = false;
      if (root) {
        root.visible = false;
      }
      return;
    }
    if (!root) {
      build();
      request(true);
    }
    root.visible = true;
  });

  GameEvents.Subscribe("wc_dev_state", function (e) {
    if (!root) {
      return;
    }
    if (e.section) {
      var arr = parts[e.section] || (parts[e.section] = []);
      var rows = values(e.rows);
      for (var i = 0; i < rows.length; i++) {
        arr[Number(e.offset) - 1 + i] = rows[i];
      }
    }
    if (e.manifest) {
      manifest = e.manifest;
      if (Number(e.chunked)) {
        var pKeys = Object.keys(parts);
        for (var pk = 0; pk < pKeys.length; pk++) {
          manifest[pKeys[pk]] = parts[pKeys[pk]];
        }
      }
      parts = {};
      draw();
      var counts = values(manifest.categories).map(function (c) {
        return c.id + "=" + values(manifest.actions).filter(function (a) {
          return a.category === c.id;
        }).length;
      });
      $.Msg("[WC] Panorama R6 tabs ", counts.join(" "));
    }
    if (e.feedback) {
      feedback.text = e.feedback;
      feedback.style.color = Number(e.success) ? "#adf0cc" : "#ff9984";
    }
    if (e.state) {
      state = e.state;
      var p = (state.providerStates || {}).hero_pudge_junior_tools;
      var ai = (state.providerStates || {}).ai_r6_systems || {};
      var enc = state.encounter;
      status.text = (enc ? enc.title + " • " + enc.enemyCount : "Тестовая арена") + " | " + String(ai.controller || "-") + " (" + String(ai.pacingState || "-") + "/" + String(ai.motif || "-") + ") | Seed " + String(ai.seed || "-");
      var aiLine = "I:" + String(ai.intensity || 0) + "% T:" + String(ai.threat || 0) + "% R:" + String(ai.reserve || 100) + "% • Слоты:" + String(ai.hordeSlots || 0) + " Ток:" + String(ai.hordeTokens || 0) + (Number(ai.evacActive) ? " • Эвак:" + ai.evacRoom + "(" + ai.evacLatched + ")" : "");
      diag.text = p && Number(p.active) ? "Пудж Мл. • " + p.currentAction + " → " + (p.currentTarget || "—") + " | " + aiLine : aiLine;
    }
  });
})();
