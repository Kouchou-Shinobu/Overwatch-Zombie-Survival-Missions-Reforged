// Share the extended weapon damage rate with Carnage and the voting HUD.
const telekinesisExtendedWeaponDamagePct = 75;
let result = `\n  #!define TELEKINESIS_EXTENDED_WEAPON_DAMAGE_PCT ${telekinesisExtendedWeaponDamagePct}\n`;

// This order also indexes the per-hero stat tables.
const zombieSpawnHeroes = [
  "REAPER", "JUNKRAT", "TORBJORN", "ROADHOG", "REINHARDT", "ANRAN",
  "WIDOWMAKER", "MAUGA", "MERCY", "WRECKING_BALL", "MOIRA", "PHARAH",
  "SIGMA", "JUNKER_QUEEN", "ILLARI", "HAZARD", "SYMMETRA", "ANA",
  "WINSTON", "JETPACK_CAT", "SOMBRA", "RAMATTRA", "DOOMFIST", "KIRIKO",
];

// The final two slots are Doomfist and Kiriko, outside the regular Zombie Shuffle pool.
// Sombra uses Anran as a baseline. Ramattra uses the Nanomancer stats from KT6ZY.
const numbers = [
  { // Spawn rates: All Zombies
    spawnMode: 1,
    list: [10.679613, 9.708738, 4.854369, 3.883495, 2.912621, 4.854369, 3.883495, 3.883495, 5.825243, 2.912621, 4.854369, 5.825243, 2.912621, 3.883495, 3.883495, 5.825243, 3.883495, 8.737864, 3.883495, 2.912621, 2.912621, 3.883495, 0, 0],
  },

  { // Spawn rates: New Blood
    spawnMode: 3,
    list: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 20, 8.08, 10, 0, 0],
  },

  { // Spawn rates: Zombie Shuffle
    spawnMode: 5,
    shuffledWeightCount: zombieSpawnHeroes.length - 2,
    list: [50, 25, 15, 10, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
  },

  { // Spawn rates: Dinner Rush
    spawnMode: 6,
    list: [0, 0, 15, 0, 0, 16, 15, 4, 0, 3, 15, 9, 0, 3, 10, 0, 10, 0, 0, 0, 0, 0, 0, 0],
  },

  { // Spawn rates: Ham N Hammer
    spawnMode: 7,
    list: [0, 0, 0, 0, 50, 0, 0, 0, 0, 50, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
  },

  { // Bot health: Insanity
    offset: "NL_BOT_HEALTH_INSANITY_OFFSET",
    len: "NL_BOT_HEALTH_INSANITY_LEN",
    list: [300, 250, 200, 900, 1500, 220, 250, 900, 250, 700, 200, 350, 350, 700, 350, 400, 275, 250, 1000, 220, 220, 350, 0, 0],
  },

  { // Bite damage: Insanity
    offset: "NL_BITE_DAMAGE_INSANITY_OFFSET",
    len: "NL_BITE_DAMAGE_INSANITY_LEN",
    list: [48, 30, 45, 75, 0, 20, 35, 51, 45, 50, 110, 80, 65, 0, 30, 55, 35, 30, 30, 20, 20, 65, 80, 80],
  },

  { // Bite durations: Insanity
    offset: "NL_BITE_DURATIONS_INSANITY_OFFSET",
    len: "NL_BITE_DURATIONS_INSANITY_LEN",
    list: [3, 3, 3, 3, 0, 1.5, 4, 3, 2, 2, 1, 0, 2, 0, 3, 3, 3, 3, 3, 1.5, 1.5, 2, 3, 3],
  },

  { // Damage dealt: INSANITY
    offset: "NL_DAMAGE_DEALT_INSANITY_OFFSET",
    len: "NL_DAMAGE_DEALT_INSANITY_LEN",
    list: [200, 300, 175, 150, 200, 100, 150, 90, 300, 175, 200, 150, 150, 190, 175, 125, 200, 240, 200, 180, 100, 150, 180, 300],
  },

  { // Bot health: 1-4 players
    offset: "NL_BOT_HEALTH_BASE_OFFSET",
    len: "NL_BOT_HEALTH_BASE_LEN",
    list: [225, 170, 125, 900, 2000, 160, 140, 700, 160, 650, 135, 275, 400, 650, 275, 225, 170, 170, 500, 160, 160, 400, 0, 0],
  },

  { // Bite durations: 3+ players
    offset: "NL_BITE_DURATIONS_BASE_OFFSET",
    len: "NL_BITE_DURATIONS_BASE_LEN",
    list: [3, 3, 3, 3, 0, 1.5, 4, 2, 2, 2, 1, 0, 2, 0, 3, 3, 3, 3, 3, 1.5, 1.5, 2, 3, 3],
  },

  { // Bite damage: Normal
    offset: "NL_BITE_DAMAGE_NORMAL_OFFSET",
    len: "NL_BITE_DAMAGE_NORMAL_LEN",
    list: [5, 2.5, 2, 20, 15, 3, 2, 7.5, 5, 10, 10, 30, 10, 15, 5, 5, 5, 2.5, 10, 3, 3, 10, 10, 10],
  },

  { // Bite durations: Normal
    offset: "NL_BITE_DURATIONS_NORMAL_OFFSET",
    len: "NL_BITE_DURATIONS_NORMAL_LEN",
    list: [1, 1, 1.5, 1.5, 0, 0.5, 1.5, 1, 1, 0.5, 0, 0, 1, 0, 1, 1, 1, 1, 1, 0.5, 0.5, 1, 1, 1],
  },

  { // Throttle speeds: NORMAL
    offset: "NL_THROTTLE_SPEEDS_NORMAL_OFFSET",
    len: "NL_THROTTLE_SPEEDS_NORMAL_LEN",
    list: [0.75, 0.8, 0.9, 0.5, 0.6, 0.6, 0.3, 0.65, 0.6, 0.55, 0.8, 0.55, 0.55, 0.65, 0.5, 0.55, 0.5, 0.8, 0.9, 0.7, 0.6, 0.55, 0.6, 0.6],
  },

  { // Damage dealt: NORMAL
    offset: "NL_DAMAGE_DEALT_NORMAL_OFFSET",
    len: "NL_DAMAGE_DEALT_NORMAL_LEN",
    list: [8.5, 7.5, 1, 1, 50, 8, 1, 25, 1, 50, 1, 75, 25, 50, 25, 8.5, 5, 7.5, 50, 25, 8, 25, 50, 50],
  },

  { // Bite damage: Hard
    offset: "NL_BITE_DAMAGE_HARD_OFFSET",
    len: "NL_BITE_DAMAGE_HARD_LEN",
    list: [15, 10, 12, 40, 30, 5, 2, 12, 15, 20, 15, 45, 20, 30, 7, 15, 7, 10, 10, 7, 5, 20, 20, 20],
  },

  { // Bite durations: Hard
    offset: "NL_BITE_DURATIONS_HARD_OFFSET",
    len: "NL_BITE_DURATIONS_HARD_LEN",
    list: [2.5, 2.5, 3, 3, 0, 1.5, 4, 2, 2, 2, 1, 0, 2, 0, 3, 2.5, 3, 2.5, 3, 1.5, 1.5, 2, 3, 3],
  },

  { // Throttle speeds: HARD
    offset: "NL_THROTTLE_SPEEDS_HARD_OFFSET",
    len: "NL_THROTTLE_SPEEDS_HARD_LEN",
    list: [0.85, 0.9, 1, 0.6, 0.7, 0.6, 0.4, 0.75, 0.7, 0.65, 0.9, 0.65, 0.65, 0.75, 0.6, 0.65, 0.6, 0.9, 1, 0.8, 0.6, 0.65, 0.7, 0.7],
  },

  { // Damage dealt: HARD
    offset: "NL_DAMAGE_DEALT_HARD_OFFSET",
    len: "NL_DAMAGE_DEALT_HARD_LEN",
    list: [67, 66, 25, 25, 90, 12, 25, 50, 25, 100, 25, 75, 50, 75, 50, 50, 50, 66, 75, 40, 12, 50, 75, 75],
  },

  { // Bot health: Legendary
    offset: "NL_BOT_HEALTH_LEGENDARY_OFFSET",
    len: "NL_BOT_HEALTH_LEGENDARY_LEN",
    list: [300, 200, 125, 900, 2000, 180, 150, 800, 200, 750, 175, 300, 400, 750, 300, 350, 200, 200, 1100, 180, 180, 400, 0, 0],
  },

  { // Bite damage: Legendary
    offset: "NL_BITE_DAMAGE_LEGENDARY_OFFSET",
    len: "NL_BITE_DAMAGE_LEGENDARY_LEN",
    list: [42, 22, 25, 55, 50, 20, 20, 40, 35, 25, 90, 70, 50, 50, 20, 40, 20, 22, 25, 20, 20, 50, 40, 40],
  },

  { // Throttle speeds: LEGENDARY
    offset: "NL_THROTTLE_SPEEDS_LEGENDARY_OFFSET",
    len: "NL_THROTTLE_SPEEDS_LEGENDARY_LEN",
    list: [0.9, 0.95, 1, 0.75, 0.85, 0.8, 0.7, 0.8, 0.8, 0.75, 0.9, 0.65, 0.85, 0.8, 0.75, 0.9, 0.8, 0.95, 1, 0.9, 0.8, 0.85, 0.9, 0.9],
  },

  { // Damage dealt: LEGENDARY
    offset: "NL_DAMAGE_DEALT_LEGENDARY_OFFSET",
    len: "NL_DAMAGE_DEALT_LEGENDARY_LEN",
    list: [100, 150, 100, 100, 170, 75, 100, 80, 100, 175, 50, 100, 100, 140, 125, 90, 150, 125, 125, 100, 75, 100, 150, 150],
  },

  { // Bite damage: Expert
    offset: "NL_BITE_DAMAGE_EXPERT_OFFSET",
    len: "NL_BITE_DAMAGE_EXPERT_LEN",
    list: [30, 15, 20, 50, 40, 15, 17.5, 30, 30, 20, 40, 60, 40, 40, 10, 40, 10, 15, 15, 15, 15, 40, 20, 20],
  },

  { // Throttle speeds: EXPERT
    offset: "NL_THROTTLE_SPEEDS_EXPERT_OFFSET",
    len: "NL_THROTTLE_SPEEDS_EXPERT_LEN",
    list: [0.85, 0.9, 1, 0.6, 0.7, 0.7, 0.4, 0.75, 0.7, 0.65, 0.9, 0.65, 0.65, 0.75, 0.6, 0.85, 0.7, 0.9, 1, 0.8, 0.7, 0.65, 0.7, 0.7],
  },

  { // Damage dealt: EXPERT
    offset: "NL_DAMAGE_DEALT_EXPERT_OFFSET",
    len: "NL_DAMAGE_DEALT_EXPERT_LEN",
    list: [90, 125, 50, 50, 130, 40, 50, 50, 50, 150, 1, 75, 75, 90, 75, 85, 100, 125, 100, 75, 40, 75, 100, 100],
  },
  { // Telekinesis: [native range, damage, windup, recovery], in TELEKINESIS_MELEE_WEAPON_HEROES order.
    // Append new groups to preserve all earlier offsets. Genji's recovery is a
    // placeholder: compressed() rounds to 3 decimals, so its exact formula stays in OverPy.
    offset: "NL_TELEKINESIS_PROFILE_OFFSET",
    len: "NL_TELEKINESIS_PROFILE_LEN",
    list: [
      [4, 100, 0.4, 0.56], // Reinhardt
      [6, 45, 0.2, 0.4], // Brigitte
      [4, 60, 0.2, 0.456], // D.Mon
      [5, 100, 0.15, 0], // Genji
      [10, 65, 0.15, 0.45], // Ramattra
      [2.5, 70, 0.35, 0.35], // Torbjorn
      [4.3, 45, 0.15, 0.45], // Vendetta
    ].flatMap(([range, damage, windup, recovery]) => [
      range, damage * telekinesisExtendedWeaponDamagePct / 100, windup, recovery,
    ]),
  },
  { // Equal spawn rates: all regular zombies.
    spawnMode: 4,
    list: [...Array(zombieSpawnHeroes.length - 2).fill(5), 0, 0],
  },
  { // Classic ZSMM: All Zombies weights from the 2026-10-30 ZSMM (786TW) snapshot.
    spawnMode: 2,
    list: [11, 10, 5, 4, 3, 5, 4, 4, 6, 3, 5, 6, 3, 4, 4, 6, 4, 9, 4, 0, 0, 0, 0, 0],
  },
];

// Augment IDs index the first eleven colors directly.
const sharedColorPalette = [
  "AQUA", "LIGHT_GRAY", "YELLOW", "SKY_BLUE", "ORANGE", "WHITE",
  "TURQUOISE", "BLUE", "LIME_GREEN", "RED", "PURPLE", "GREEN", "GRAY", "ROSE", null,
];

// Rows follow item ID - 1 or the raw menu selection ID. Keep the gaps in Objective.
const colorPalettes = {
  POWERUP: ["GREEN", "YELLOW", "BLUE", "RED", "ORANGE", "YELLOW", "ORANGE", "BLUE", "RED", "RED", "WHITE"],
  ZOMBIE_MENU: ["AQUA", "ORANGE", "YELLOW", "RED", "PURPLE", "LIME_GREEN", "BLUE", "GRAY"],
  OBJECTIVE_MENU: ["AQUA", "ORANGE", "RED", null, null, "RED", "LIME_GREEN", "TURQUOISE", null, "PURPLE"],
  ENHANCEMENT_MENU: ["AQUA", "GRAY", "LIME_GREEN", "RED", "ORANGE", "GRAY", "WHITE", "BLUE", "SKY_BLUE", "YELLOW", "ROSE", "SKY_BLUE", "GREEN", "TURQUOISE"],
  CHALLENGE_TITLE: ["AQUA", "YELLOW", "LIME_GREEN", "ORANGE", "TURQUOISE", "PURPLE"],
};

for (const [name, palette] of Object.entries(colorPalettes)) {
  const indices = palette.map(color => sharedColorPalette.indexOf(color));
  if (indices.includes(-1)) {
    throw new Error(`Color missing from the shared palette: ${name}`);
  }
  numbers.push({
    offset: `NL_${name}_COLORS_OFFSET`,
    len: `NL_${name}_COLORS_LEN`,
    list: indices,
  });
}

const spawnHeroIndexTables = {
  BOSS_EXCLUDED_HERO: [
    "JUNKRAT", "ANRAN", "WIDOWMAKER", "JUNKER_QUEEN", "SYMMETRA", "ANA",
    "DOOMFIST", "KIRIKO", "MAUGA", "SIGMA", "WRECKING_BALL", "JETPACK_CAT", "SOMBRA", "RAMATTRA",
  ],
  // Ham N' Hammer draws from the first two entries only.
  MINIBOSS_HERO: [
    "REINHARDT", "WRECKING_BALL", "JUNKER_QUEEN", "DOOMFIST",
    "KIRIKO", "MAUGA", "HAZARD", "REAPER",
  ],
};

for (const [name, heroes] of Object.entries(spawnHeroIndexTables)) {
  const indices = heroes.map(hero => {
    const index = zombieSpawnHeroes.indexOf(hero);
    if (index === -1) {
      throw new Error(`Hero missing from zombie spawn list for ${name}: ${hero}`);
    }
    return index;
  });
  numbers.push({ offset: `NL_${name}_OFFSET`, len: `NL_${name}_LEN`, list: indices });
}

// Base magazines. Use Kunai for Kiriko and Thorn Volley for Lifeweaver.
// Zero skips heroes without magazines, Orisa's heat and D.Mon (Set Ammo breaks fire).
const ammoPackMagazines = {
  ANA: 15, ANRAN: 20, ASHE: 12, BAPTISTE: 36, BASTION: 25, BRIGITTE: 0,
  CASSIDY: 6, DMON: 0, DOCTRINE: 18, DOMINA: 100, DOOMFIST: 4, DVA: 20,
  ECHO: 12, EMRE: 36, FREJA: 15, GENJI: 30, HANZO: 0, HAZARD: 8,
  HUDSON: 10, ILLARI: 14, JETPACK_CAT: 24, JUNKER_QUEEN: 8, JUNKRAT: 5, JUNO: 180, KIRIKO: 15,
  LIFEWEAVER: 100, LUCIO: 20, MAUGA: 300, MEI: 140, MERCY: 25, MIZUKI: 15,
  MOIRA: 0, ORISA: 0, PHARAH: 6, RAMATTRA: 125, REAPER: 8, REINHARDT: 0,
  ROADHOG: 12, SHION: 18, SIERRA: 80, SIGMA: 0, SOJOURN: 45, SOLDIER: 30,
  SOMBRA: 60, SYMMETRA: 100, TORBJORN: 18, TRACER: 40, VENDETTA: 0, VENTURE: 8,
  WIDOWMAKER: 35, WINSTON: 120, WRECKING_BALL: 80, WUYANG: 20, ZARYA: 100, ZENYATTA: 25,
};
const ammoPackCapacityMultiplier = 2;
numbers.push({
  offset: "NL_AMMO_PACK_OFFSET",
  list: [0, ...Object.values(ammoPackMagazines).map(capacity => capacity * ammoPackCapacityMultiplier)],
});

const spawnModeOffsets = [0];
const spawnModeWeightTotals = [0];
let numberIndex = 0;
numbers.forEach(group => {
  result += "\n";
  if (group.spawnMode) {
    if (group.list.length !== zombieSpawnHeroes.length) {
      throw new Error(`Zombie spawn mode ${group.spawnMode} has ${group.list.length} weights for ${zombieSpawnHeroes.length} heroes`);
    }
    spawnModeOffsets[group.spawnMode] = numberIndex;
    // Match compressed() by rounding each weight to three decimal places before summing.
    const totalInThousandths = group.list.reduce((sum, weight) => sum + Math.round(weight * 1000), 0);
    spawnModeWeightTotals[group.spawnMode] = totalInThousandths / 1000;
  }
  if (group.shuffledWeightCount) {
    const fixedWeights = group.list.slice(group.shuffledWeightCount);
    result += `  #!define NL_ZOMBIE_SHUFFLE_WEIGHT_COUNT ${group.shuffledWeightCount}\n`;
    result += `  #!define NL_ZOMBIE_SHUFFLE_FIXED_WEIGHTS [${fixedWeights.join(", ")}]\n`;
  }
  if (group.offset) {
    result += `  #!define ${group.offset} ${numberIndex}\n`;
  }
  group.list.forEach(number => {
    result += `  ${number},\n`;
    numberIndex++;
  });
  if (group.len) {
    result += `  #!define ${group.len} ${group.list.length}\n`;
  }
});

result += `  #!define ZOMBIE_SPAWN_HEROES [${zombieSpawnHeroes.map(hero => "Hero." + hero).join(", ")}]\n`;
result += `  #!define AMMO_PACK_HEROES [${Object.keys(ammoPackMagazines).map(hero => "Hero." + hero).join(", ")}]\n`;
result += `  #!define AMMO_PACK_CAPACITY_MULTIPLIER ${ammoPackCapacityMultiplier}\n`;
result += `  #!define ZOMBIE_SPAWN_HERO_COUNT ${zombieSpawnHeroes.length}\n`;
result += `  #!define NL_SPAWN_MODE_OFFSETS [${spawnModeOffsets.join(", ")}]\n`;
result += `  #!define NL_SPAWN_MODE_WEIGHT_TOTALS [${spawnModeWeightTotals.join(", ")}]\n`;
result += `  #!define SHARED_COLOR_PALETTE [${sharedColorPalette.map(color => color === null ? "null" : "Color." + color).join(", ")}]\n`;

result
