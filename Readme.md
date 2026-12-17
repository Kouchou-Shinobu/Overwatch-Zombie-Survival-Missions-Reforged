# Zombie Survival Missions Reforged 2.0

[**ZSM Reforged**](https://workshop.codes/45N5D) is an Overwatch Workshop mod that reworks [**Zombie Survival Missions Modded (ZSMM)**](https://workshop.codes/786tw). It is based on the **786TW** snapshot from **October 30, 2026**.

## ZSM Reforged gameplay changes from ZSMM (**786TW**)

### Choosing abilities before the match

- Each survivor now has two independent ability slots. Press **Quick Melee** to choose an **Enhancement** and **Interact** to choose an **Augment**. There are **13 Enhancements and 10 Augments**.
- Leave a slot on **No Preference** to get a random ability. This also applies when joining a match in progress.
- Players are less likely to fall into pits during the Pregame menu.

### Enhancements

| Enhancement | Changes |
| --- | --- |
| **Zombie Hybrid** | Zombie bites can infect you even when temporary health or armor puts you above your normal health. Double-tap **Crouch** to detonate. Only tanks can roll this Enhancement at random. |
| **Bulking Season** | Each elimination adds **0.75% max health** and **0.75% size**, up to **2.5× health** and **2.5× size**. Your voice deepens as you grow. On death, 60% of stacks remain, rounded down. Double-tap **Crouch** to toggle the size and voice effects. You keep the health bonus either way. Only tanks can roll this Enhancement at random. |
| **Pyrotechnic** | Burn mechanics are the same as in the original. Damaging hits at **less than 15 m** ignite zombies for **3 seconds**. Each hit adds **4 burn damage per second**, capped at **30 per second per batch**. Bosses take half burn damage. |
| **Born to Battle** | The first final blow grants one ability cooldown reset. Three more final blows before spending it grant a second. Spending a reset clears partial progress toward the second. As in the original mod, most abilities can be reset, with a few exceptions due to Workshop bugs. |
| **Charge Battery** | Starting your ultimate grants **No Cooldowns for 8 seconds** or refreshes the timer to 8 seconds if less time remains. |
| **Wrestler** | Press **Interact** to grab a stunned, sleeping, frozen, or knocked-down zombie within **5 m**. Hold a regular zombie for up to **4 seconds**, or a boss or miniboss for up to **1 second**. Press **Interact** again to throw it for **100 damage**. The throw pushes other zombies within **10 m** and up to **90° off the crosshair**, dealing **40 damage** to each. Double-tap **Crouch** to pull a zombie from up to **20 m** away, deal **75 damage**, and knock it down for **2 seconds**. Bosses and minibosses take the damage and fall in place. The pull has a **16-second cooldown**. Jetpack Cat cannot use **Frenetic Flight** while holding a zombie. |
| **Engineer** | Gain **10 scrap** when a zombie dies within **20 m**, **15** per assist, and **1 per second** while alive. You can hold up to **700 scrap**. Double-tap **Crouch** to grant up to **75 armor** for **35 scrap** to an ally or **70 scrap** to yourself, capped at **200 armor per player**. Hold **Melee** for **0.25 seconds** to deploy a turret for **350 scrap**. Your turrets, including those from supply drops, have about a **4.8% chance per hit** to freeze a target for **2 seconds**. |
| **Auspex Scan** | Aim at a surface or zombie within **30 m** and double-tap **Crouch**. The pulse passes through walls in an **8 m radius**, marking and hacking zombies for **6 seconds**. The objective boss is marked without being hacked. Survivors deal **40% more damage** to marked targets, including minibosses, or **20% more** to objective bosses and the Zombie Egg. **13-second cooldown.** |
| **Grapnel Launcher** | Double-tap **Crouch** to grapple to an ally or zombie. If neither is available, the hook attaches to the surface under the crosshair. Range is up to **35 m**. Press **Jump** to cancel the pull. After the first impulse, the pull also ends if your speed falls below **3 m/s**. When the pull ends, zombies within **12 m** take **120 damage** and are knocked down for **2 seconds**. Hold **Crouch** until arrival to launch upward. **16-second cooldown.** |
| **Plague Doctor** | Heal for **35% more**. Restoring health reduces your own infection if you're infected. It also reduces infection in recipients who are infected and don't have **Zombie Hybrid**. While attached as **Hitchhiker**, you lose the ability to reduce your own or your carrier's infection. **Beacon of Healing** stacks with **Plague Doctor** and **Vital Charge**. Only supports can roll this Enhancement at random. |
| **Vital Charge** | New Enhancement. Increases healing dealt by **15%**. Gain 1 energy per 2.6 HP healed, including health packs, and 10 energy per assist. Double-tap **Crouch** to spend up to 100 energy on bonus damage. Your next hit opens a **0.3-second** window in which the bonus applies to every hit. Objective bosses and the Zombie Egg take **80% less** bonus damage (20 per hit from a 100-energy charge). Minibosses take the full bonus. Unspent energy stays available. Only supports can roll this Enhancement at random. |

#### Pyrotechnic limitations

A Workshop bug prevents some attacks from igniting zombies, including **Venture's primary fire** and **D.Va's mech cannons**. [Workshop bug report](https://us.forums.blizzard.com/en/overwatch/t/event-ability-in-workshop-is-bugged-for-certain-heroes/920440)

#### Born to Battle limitations

Known cooldown reset issues affect **D.Va's Micro Missiles**, **Ramattra's Void Barrier**, **Genji's Swift Strike**, **Soldier: 76's Helix Rockets**, **Tracer's Recall**, **Baptiste's Immortality Field**, and **Lifeweaver's Rejuvenating Dash**. Born to Battle also can't refill **Roadhog's Take a Breather**. [Workshop bug report](https://us.forums.blizzard.com/en/overwatch/t/workshop-ability-cooldown-showing-incorrect-values/854487)

### Augments

| Augment | Effect |
| --- | --- |
| **Kevlar** | Moved to the Augment slot. Grants **75 recoverable armor** and **50% knockback resistance**. After a qualifying nonlethal hit from a zombie's weapon or ability, you regain **50% of the damage taken**. |
| **Dash** | Double-tap **Jump** to dash in your movement direction. Stores **two charges** and restores one every **14 seconds**. For **1.7 seconds**, you can pass through zombies and have **100% damage resistance** and immunity to regular knockback. Zombie bites can't add infection stacks or apply damage over time, and zombie attacks can't ignite you. Existing effects stay active. Only you see the blue mist during protection and hear the sound when it ends. |
| **Highrise** | Double-tap **Jump** to launch upward from the ground or in midair. Deal **75% more damage** until you land or **4 seconds** pass, plus **0.1 seconds** afterward. **14-second cooldown.** |
| **Telekinesis** | Extends quick melee reach to **5×** and melee weapon reach and Carnage reach to **3×**. Weapon hits at extended range deal **75% of normal damage**. **Crouch + Jump** deals **40 damage** to visible zombies, minibosses, and bosses in a **25 m** cone. Regular zombies and minibosses are knocked back. **13-second cooldown.** |
| **Ammo Pack** | Doubles magazine capacity. Reloading or activating your Ultimate refills the magazine. |
| **Laser Barricade** | Moved to the Augment slot. Hold **Crouch + Interact** to aim, then release **Interact** to place the wall. Width increased from **5 to 7 m**, cooldown reduced from **30 to 23 seconds**, and contact damage to zombies increased from **10 to 20**. For every **4,900 damage** a zombie deals to the wall on contact, it is knocked down for **1 second**. |
| **Scavenger** | Gives you two extra power-up slots. When a zombie dies within **20 m**, you have a **5% chance** to receive a power-up. Loot fills your active slot first, then your backpack. **Crouch + Interact** stows a power-up or cycles your slots. Death or a manual drop empties your inventory onto the ground. |
| **Survivalist** | Grants **50 recoverable health** and heals you for **10% of damage dealt**, including damage from power-ups and Enhancements. Lifesteal benefits from **Plague Doctor** healing bonuses. |
| **Hitchhiker** | Press **Crouch + Jump** to ride a nearby eligible ally closest to your aim or to dismount. Each player can belong to one pair. While attached, both players gain bonus HP equal to their partner's base max HP and share a health percentage. The bonus HP pools expire on detach. Reattaching has a **1.5-second cooldown**. Mei's **Cryo-Freeze** is disabled while she rides. Select Hitchhiker manually. |

#### Ammo Pack limitations

Workshop bugs prevent **Ammo Pack** from working for **Wuyang**, **Mauga**, **Jetpack Cat**, **Doctrine**, and **D.Mon in Pilot Form**. For some other heroes, including **Hudson**, Workshop cannot increase magazine capacity, so Ammo Pack adds rounds beyond the default capacity when you reload. [Set Ammo and Set Max Ammo bugs on the Workshop Wiki](https://workshop.codes/wiki/articles/ow2-workshop-changesbugs#setting-ammo-max-ammo)

### Combat and zombies

- **Take 35% less damage while using your ultimate.** Zombie bites can't add infection stacks or apply damage over time, and zombie attacks can't ignite you. Existing effects stay active.
- Tanks deal **86%** of their base damage, and Damage heroes deal **94%**.
- **Heroes’ built-in barriers** knock zombies back and take damage on contact only if the zombie can see its target through the barrier. Otherwise, the zombie ignores the barrier. Each knockback triggers a plasma shot that deals **75 damage** if it hits the barrier. Zombies can also shoot or melee barriers. Plasma bursts can hurt players. Fast zombies and objective bosses can slip through.
- The default zombie count increased from **6 to 7**.

### Power-ups

- **Bounce Pad** has been removed from the power-up pool.
- Supply drops now contain **6 power-ups instead of 5** by default.

The color identifies the ground orb and the carried item in the HUD.

| Power-up | Color | Effect |
| --- | --- | --- |
| **Extra Hero** | Purple | Grants **2 charges** to switch to the hero shown on the item. If your ultimate charge is below **100%**, press **Ultimate** to switch to that hero for **20 seconds** with a fully charged ultimate. You gain no new infection stacks as the temporary hero. If you die during the swap, you immediately revive as your original hero with **10% of their maximum health**. Drops only from a completed snowman. |
| **Cure++** | Green | Combines Cure and Vaccine. Clears active infection or grants **1.5 levels of protection** against future bites if you're uninfected. Each use adds **100 temporary HP** that stack and are depleted by damage. You phase out for **1 second** and heal for **20 HP/s for 5 seconds**. |
| **Revive** | Lime green | Aim toward a fallen teammate within **5 m** to revive them with **5 seconds** of invulnerability. |
| **Force Field** | Blue | Places a field at your position that pushes zombies outward in a **7.5 m radius** for **10 seconds**. |
| **No Cooldowns** | Light red | For **15 seconds**, resets supported cooldowns every **0.096 seconds** and restores supported abilities to **2 charges**. |
| **Air Strike** | Orange | Aim at a surface within **40 m**. After **2 seconds**, **50 explosions** land **0.125 seconds** apart at random points within **10 m** of the target. Each deals **150 damage** to zombies within **5 m** of its impact and sets their respawn delay to **10 seconds**. |
| **Beacon of Healing** | Yellow | Places a beacon for **30 seconds**. Every second, it grants allies within **10 m** a heal-over-time effect with a base rate of **30 HP/s for 2 seconds**. While active, it also adds **50 percentage points** to your healing dealt, stacking with Plague Doctor or Vital Charge. |
| **Sentry Turret** | Light purple | Deploys a turret for **30 seconds** that deals **20 damage per hit** and checks for targets every **0.125 seconds**. Among targets it can see, the turret prioritizes the one closest to its owner's crosshair. Engineers also have a **1 in 21** chance per hit to freeze the target for **2 seconds**. |
| **Cloaking Device** | Sky blue | Hides you from zombie targeting and increases movement speed by **50%** for **25 seconds**. Hold **Crouch + Interact** to cancel after **3 seconds**. |
| **Super Nano** | Red | Heals you for **100 HP** on activation. For **20 seconds**, move **50% faster** and deal **75% more damage** to zombies. Incoming player damage is normally reduced by **75%** through two multiplicative **50%** reductions. Reactivating refreshes the timer. The original **ZSMM (786TW)** gives **100%** bonus damage to zombies. |
| **Ultimate Charger** | Rose | Adds **4 percentage points** of ultimate charge every **0.25 seconds** for **20 seconds**, up to **100%** charge. |
| **Stun** | White | Aim within **45°** of a zombie within **15 m** at normal size. The beam chains to zombies within **15 m** of each hit, up to **50 hits**. Each hit stuns for **1.5 seconds**, or **0.5 seconds** against objective bosses. If the chain runs out of targets early, the last non-boss target can be stunned for up to about **6 seconds**. |

### New zombies

Sombra and Carrion appear in **All Zombies**, **What'll it be?**, and the rotating **Zombie Shuffle** roster. They make up the entire regular roster in **New Blood**. In **Zombie Shuffle**, **Carrion (Jetpack Cat)** can also appear as a miniboss when a Reaper Contestor transforms.

#### Sombra

| Ability | Effect |
| --- | --- |
| **Translocator** | Spots a survivor, hops diagonally to either side, and throws 20° above the target with a random 15° offset to the left or right. At least 7.5 seconds between throws. |
| **Melee hack** | A melee hit roots the survivor and disables their abilities for up to 6 seconds. A red beam links them to Sombra. Damage or disable Sombra to break the hold. It also ends if a wall or barrier blocks the beam, or if the survivor gets 11 m away. |

#### Carrion (Jetpack Cat)

| Ability | Effect |
| --- | --- |
| **Aerial attack** | Attacks from the air when a survivor enters the 4–15 m range at normal zombie size. |
| **Catnapper** | Has a 40% chance to use its ultimate when starting an aerial attack. It dives, knocks down nearby survivors, and can tether one of them. |
| **Lifeline** | Other zombies can request a ride, letting **Carrion (Jetpack Cat)** carry them toward survivors. |

### Zombie mutations

The five mutations work as they did in the original ZSMM (786TW).

| Mutation | Effect |
| --- | --- |
| **Speed (SPEED)** | Increases movement speed by 50%. |
| **Size Growth (XL)** | Increases size and max HP by 50%. |
| **Size Reduction (XS)** | Reduces size and max HP by 40%. |
| **Radioactive** | Bite damage over time lasts 50% longer, and bites apply twice as much infection. |
| **Heavy** | Doubles max HP and halves movement speed and knockback received. |

### Hero changes

- **Cassidy** stuns targets hit by Flashbang for **0.8 seconds**.
- **Brigitte** stuns targets hit by Shield Bash for **0.8 seconds**.
- **Reinhardt** stuns targets for **0.6 seconds** when he damages them with his shield raised.
- **D.Mon** stuns targets for **0.6 seconds** when Surging Strike deals damage.

### Objectives and extraction

- **Five seconds after the match timer starts, all dead players are moved to their nearest walkable ground and revived together.** A team wipe cannot end the match in the first six seconds.
- **Completing an objective gives the team more time to rescue downed players.** It adds the full current rescue allowance, between **30 and 60 seconds**, to each downed player's active timer. For example, **12 seconds** remaining with a **60-second** allowance becomes **72 seconds**.

#### Snowball Run

In this new game mode, your team builds a snowman that freezes zombies. **Snowball Run** is enabled by default in objective voting and **Mixed Objectives**.

1. Follow the white snowflake icons to find **three snowballs** scattered around the map. Move within **2 m** of a snowball's edge, look toward its center and press **Interact** to pick it up. You can't pick up snowballs while invisible.
2. Roll the snowball to the **white ring**. While you move, its radius grows by **0.025 m every 0.5 seconds**, from **0.3 m** up to **5 m**. You move **30% slower**. Primary and secondary fire remain available except for Jetpack Cat's **Frenetic Flight**. Quick melee and abilities are disabled.
3. Enter the ring to place the snowball automatically. Bring the snowballs in any order. They stack from largest at the bottom to smallest at the top.

Once you've held snowballs for more than **2 minutes 30 seconds** in total, any snowball you hold turns red. A teammate can take it using the same pickup controls and range. Time spent standing still counts. Each player's timer resets at the start of each Snowball Run objective.

If your hero stays more than **1 m** above the ground for **1–1.5 seconds**, you automatically drop the snowball.

For **20 seconds**, the finished snowman sends out a white wave every second. Players within **20 m** see white snowflakes on their screens. Each wave plays the placement sound and freezes zombies in line of sight of the bottom snowball's center for **1.5 seconds**.

As soon as the last snowball lands, the snowman drops one **Extra Hero** per player plus one more for the team. The items land on the side facing the player who finished the snowman. A hero is chosen at random for each item.

#### Objective boss and Zombie Egg damage resistance

| Difficulty | Objective boss | Zombie Egg |
| --- | ---: | ---: |
| Normal | 0% | 15% |
| Hard | 15% | 30% |
| Expert | 25% | 40% |
| Legendary | 35% | 50% |

Resistance is set when the boss or Egg spawns, based on the difficulty for the current number of survivors. The same table applies in every challenge, including **Insanity** and **Pandora’s Box**. Players joining or leaving after the spawn do not change that target’s resistance.

### Camera and HUD

- **Reload + Crouch + Jump** cycles through **1P**, **3P**, and **3P HM**. A small message confirms the selected mode. Third-person camera distance scales with hero size. Aiming temporarily restores first-person view for **Ana, Ashe, Widowmaker, Emre, and Freja**.
- The team HUD now shows each player's Enhancement and Augment icons.
- The redesigned ability HUD shows charges, cooldown timers, and control hints. Ability names change color to show their current status.
- The selected **Challenge** and **Zombie Mod** are displayed during the match.

## Resources

You can freely use and modify the source code as you see fit under the [MIT License](LICENSE). [Source code on GitHub](https://github.com/sanykey/Overwatch-Zombie-Survival-Missions-Reforged)

The [workshop-snapshots](workshop-snapshots/) directory contains exports of ZSMM and other mods, along with their OverPy decompilations. These snapshots are used for comparison and as reference material.

## Using the mod code

Compile the source into Workshop code using [OverPy](https://github.com/Zezombye/overpy). Its repository also provides documentation for the language. The compilation entry point is `main.opy` in the project root. The easiest way is to use the OverPy extension for Visual Studio Code.

1. Install Visual Studio Code and the OverPy extension by following the [installation instructions](https://github.com/Zezombye/overpy#installation).
2. Open the project folder in VS Code, then open the root `main.opy` file.
3. Save `main.opy` (`Ctrl+S`). The extension starts compilation; on success, the compiled code is copied to the clipboard and written to `main.ws.txt` in the project root.
4. In Overwatch, create a custom game, open its settings, and import the compiled code from the clipboard.

After changing the source, save the root `main.opy` again to compile the updated mod.

### Passive regeneration issue

Passive health regeneration for the zombie team is disabled under **Settings → Heroes → General → Team 2**. However, importing the source code into Workshop resets this setting, apparently due to a Workshop bug. **Manually disable passive regeneration for Team 2 after every code import**, before sharing the mod's short code.

### Map pool import issue

Workshop skips some map rotation settings during import, so **Samoa** may stay disabled. After importing, open **Settings → Maps → Control** and manually set **Samoa** to **On**.

## Acknowledgments

These mods inspired ZSM Reforged.

- [Zombie Survival Missions Modded (**786TW**)](https://workshop.codes/786tw) is the basis for ZSM Reforged.
- The original [Zombie Survival Missions (MPJFR)](https://workshop.codes/MPJFR) is the basis for ZSMM.
- Zombie Survival Missions Chaos (A3YV07)
- Lordy's Zombie Survival Missions (KT6ZY)
- Zombie Survival Missions Modded Remixed (QZD5F)
- [Heat Street PvE Talents (KFVAY)](https://workshop.codes/KFVAY)
- [Ladies from Hades (WZSM07)](https://workshop.codes/WZSM07)
- [Jazzy's New Abilities (WMYB0)](https://workshop.codes/WMYB0)
- [The Endless Dungeon (TWT38)](https://workshop.codes/TWT38)

A big thank you to the developers of these mods. You did fantastic work!
