# Changelog

## Unreleased

### Fixes

- **Born to Battle** now reopens Shadow Step targeting when Reaper resets it, so you can choose a destination without pressing Ability 2 again. Wraith Form uses the standard reset behavior.
- **Born to Battle** now keeps tracking after the last reset is spent, so the next reset works without switching heroes or reselecting the enhancement.
- **Born to Battle** now rechecks released buttons and refreshes the new hero’s abilities after a swap, so a stuck input or hero change no longer requires earning another reset.
- **Born to Battle** now retries D.Va’s Micro Missiles in mech form even when the cooldown reads zero. A failed retry costs no reset.
- **Born to Battle** now checks each new press independently, including Echo’s Flight and Focusing Beam, Kiriko’s Swift Step and Protection Suzu, and Doctrine’s Shrouded Momentum. Echo can reset Flight while gliding. Pressing multiple buttons together can spend at most one reset.
- **Born to Battle** now tries to reset Brigitte’s Shield Bash and D.Mon’s Surging Strike when you press Primary Fire with the shield up. Doctrine can request an Infuse retry by holding Secondary Fire and pressing Primary Fire, Ability 1 or Ability 2. Holding Secondary Fire alone costs nothing.
- **Born to Battle** now tries to reset and recast Inferno Rush, Quick Dash and Power Slide even when Workshop cannot read their charges. The retry costs a reset only if Workshop detects a cast.
- **Born to Battle** now retries Genji's Swift Strike, Soldier: 76's Helix Rockets, Tracer's Recall and Ramattra's Void Barrier when their cooldowns read zero. A reset is spent only if Workshop detects the retry. Ramattra's Block is excluded.
- **Born to Battle** can restore one charge of Blink, Concussion Mine or Repair Pack after the last charge is spent, even when the cooldown reads zero. A failed charge refill no longer costs a reset for these abilities.
- **Born to Battle** restores a Blink charge without automatically using it. Press Blink again to move. Piledriver requires at least 3 m of height and can only spend one reset before landing.
- **Born to Battle** no longer arms Hanzo's Lunge reset on the ground. Release Jump in midair and press it again to reset Lunge.
- **Born to Battle** gives Anchor Drone time to cast normally. Projected Barrier no longer uses resets.
- **Born to Battle** now ignores reset requests while dead, hacked or under hard crowd control. Canceling an active ability and pressing Jump or Crouch on the ground for aerial abilities are less likely to waste a reset.
- **Born to Battle** now clears the cooldown and retries the cast for Reinhardt's Fire Strike, Baptiste's Immortality Field, and Zarya's Particle Barrier. Particle Barrier spends a reset only when the retry registers and grants no extra charge.
- **Born to Battle** no longer spends a reset on the same press that casts an instant ability. Release and press again while the ability is on cooldown and out of charges to spend a reset.
- In **Snowball Run**, you can now collect a power-up or **Extra Hero** with the same **Interact** press that picks up or drops a snowball.

## 5.0 - 2026-12-17

### New

- **Snowball Run** is a new game mode enabled by default in objective voting and Mixed Objectives.
- **Extra Hero** is a new item that grants **2 charges** to switch to the hero shown on the item. If your ultimate charge is below **100%**, press **Ultimate** to switch to that hero for **20 seconds** with a fully charged ultimate.
- Lobby hosts can enable Auto Restart Match in Workshop Settings to restart the match 2.5 seconds after victory or defeat is declared and skip Play of the Game. The option is off by default.
- Lobby hosts can set the voting and preparation durations separately in Workshop Settings. Each defaults to 30 seconds and can be set from 15 to 60 seconds.
- Hudson's Lights Out makes zombies lose their current target and prevents them from picking a target by sight for 3 seconds after each hit.

### Changes

- Made numerous optimizations to reduce server load and minimize FPS drops.
- **Dash** lets you pass through zombies for the full **1.7 seconds** of protection. The blue mist now has a **0.6 m** radius and is visible only to you.
- Players can now vote directly for **Biomorphing** and **Survivor Rescue**. Both are enabled by default. Hosts can disable either vote in **Available Objective Types** without changing the **Mixed Objectives** pool.
- Nanomancer (Ramattra) no longer spawns in any zombie mode. New Blood now features only Carrion (Jetpack Cat) and Sombra as regular zombies.
- Barrier knockback is now always enabled. The Workshop Settings toggle has been removed.
- The Control rotation previously included only Antarctic Peninsula (Morning), Oasis, and Samoa. It now uses the default Control map pool with four exclusions: Ilios, Lijiang Tower, Lijiang Tower Lunar New Year, and Nepal.
- Watchpoint: Gibraltar returns to Escort, and Eichenwalde and Paraíso return to Hybrid. Busan Downtown Lunar New Year is disabled in Capture the Flag.
- **Grapnel Launcher** is now an Enhancement listed after Auspex Scan. Double-tap Crouch to grapple to an ally or zombie within 15° of your facing direction. If there’s no target, the hook can attach to a surface under the crosshair. You can now grapple targets closer than 7 m. Maximum range for all targets is 35 m, down from 45 m.
  The pull now moves you at 37.5 m/s, down from 50 m/s, and continues if the target goes out of sight. Press Jump to cancel early. After the first impulse, the pull also ends if your speed drops below 3 m/s. Hold Crouch until arrival to launch upward at 15 m/s.
  When the pull ends, the wave deals 120 damage and knocks down zombies within 10 m for 2 seconds, including the grapple target and objective boss. The wave no longer pushes zombies back. The cooldown increased from 12 to 16 seconds.
- Bolt Strike was removed from the Enhancement menu and the random selection pool.
- Updated the pickup and HUD colors for five power-ups: Ultimate Charger is rose, No Cooldowns is light red, Cloaking Device is sky blue, Sentry Turret is light purple, and Revive is lime green.

### Fixes

- The pregame menu on **Throne of Anubis** now uses its fixed camera position again.
- Zombies no longer fire barrier-breaking orbs for **4.5 seconds** after each hit from Domina's **Panopticon**. They can still damage barriers with regular attacks and abilities.
- When spectating a teammate, the Enhancement and Augment HUD now shows that player's cooldowns, charges, and ability status.
- Spectators now see the power-up carried by the teammate they are watching.
- When spectating either player in a Hitchhiker pair, the HUD now shows the other player's name and hero.
- Ammo Pack gives Hudson 20 rounds after reloading or activating Lights Out.
- The standard third-person and 3P HM cameras pause when a survivor goes down and resume after revival.

### Balance

#### Buffs

- Born to Battle now grants half a charge per final blow while holding one ability reset. Earning the second reset takes two more final blows, down from three.
- Cure++ grants 100 temporary HP per use. The bonus stacks and is depleted by damage.
- Kevlar now grants 80 recoverable armor, up from 75.
- Wrestler's throw now deals 150 damage to the thrown zombie, up from 100. Its wave deals 75 damage to each zombie it hits, up from 40.
- Objective bosses take 15% less damage on Hard, 25% less on Expert, and 35% less on Legendary. The Zombie Egg takes 15% less damage on Normal, 30% less on Hard, 40% less on Expert, and 50% less on Legendary. In every challenge, these reductions use the player-count difficulty when the targets spawn and stay fixed if survivors join or leave.

#### Nerfs

- Super Nano now increases damage dealt to zombies by 75%, down from 100%.
- Vital Charge deals 80% less bonus damage to objective bosses and the Zombie Egg. A 100-energy charge deals 20 bonus damage per hit against those targets.
- Zombie Sombra must wait 5 seconds after releasing a survivor before she can hack anyone again, even if the hack was interrupted.

## 4.2 - 2026-12-11

### New

- Workshop Island is now in the Team Deathmatch map rotation.

### Fixes

- Fixed a Samoa map pool entry that could block Workshop preset imports with an “Invalid map settings” error.

## 4.1 - 2026-12-05

### New

- Reload + Crouch + Jump cycles through first-person, standard third-person, and the new 3P HM camera. A small message confirms the selected mode.
- Removed the Glacial zombie mutation, including its freeze on hit and freezing death burst.

### Fixes

- The support enhancement that turns healing and assists into bonus damage is now called **Vital Charge**.
- Survivor Sombra now drops out of zombie targeting after a confirmed Translocator activation, for up to 6.8 seconds instead of 6.5.

### Balance

#### Buffs

- Domina's Barrier Array panels have at least 175% of their normal health. Bulking Season stacks can make them stronger.
- Vital Charge now gains 1 energy per 2.6 HP healed, including health packs, down from 2.7 HP.

- Survivor Widowmaker now deals 110% of base damage, up from 94%.
- Telekinesis's push cooldown is now 13 seconds, down from 14.
- Telekinesis now extends quick melee reach to 5× its normal range, up from 3×.
- Wrestler's throw now pushes nearby zombies within 12 meters, up from 10.

#### Nerfs

- Survivor tanks now deal 80% of base damage, down from 86%.
- Auspex Scan now increases damage taken by marked zombies, including minibosses, by 40%, down from 50%. Removed the caster's extra ultimate charge from bonus damage dealt by allies.
- Objective bosses take damage from Telekinesis without being knocked back. Telekinesis still pushes minibosses.
- Wrestler now holds regular zombies for 3.5 seconds, down from 4, and minibosses for 0.7 seconds, down from 1. Bosses and minibosses now have the same grab duration.

## 4.0 - 2026-12-03

### New

- Heroes’ built-in barriers now knock zombies back and take damage on contact. Collisions can release bursts of hot plasma that hurt players. Fast zombies and bosses can slip through barriers. Turn off **Barrier Knockback** under **Workshop Settings → General** to disable this zombie interaction. This may reduce server load.
- The new zombie mode **Classic ZSMM** appears after All Zombies in the vote. It uses the original 786TW spawn roster and weights.
- **New Blood** spawns only Carrion (Jetpack Cat), Sombra, and Nanomancer (Ramattra) as regular zombies.
- The new zombie **Nanomancer (Ramattra)** is part of the regular spawn pool in **All Zombies**, **New Blood**, and **What'll it be?**. He can also be selected for the rotating **Zombie Shuffle** roster. He stops to fire slow nanites at survivors within 25 m. A purple aura warns of his Nemesis transformation. In Nemesis form, he heals into a temporary health pool and pummels nearby survivors. A red ring marks the area where he can stay enraged.
- The new zombie **Sombra** is part of the regular spawn pool in **All Zombies**, **New Blood**, and **What'll it be?**. She can also be selected for the rotating **Zombie Shuffle** roster. She hops diagonally before throwing a Translocator 20° above visible survivors and 15° to either side. Her melee hits root and hack survivors for up to six seconds. A red beam links Sombra to the survivor she is holding. Damage Sombra, interrupt her with crowd control, or break her line of sight to release the survivor.
- **Glacial** is a new zombie mutation. Quick melee, Reinhardt's hammer swings, and direct hits from Junker Queen's axe can freeze survivors. A sky-blue sphere marks the 4 m blast radius for one second after death. The burst deals 100 damage and freezes survivors for 1.25 seconds. Walls and barriers block the burst.
- Hold Jump when the Highrise launch reaches its apex to glide at 10% gravity for up to 1.7 seconds while the damage bonus lasts. Zombie gravity effects can override the glide.

### UI

- The current challenge and bot modes appear in orange in the in-game HUD below the third-person camera shortcut.
- Removed the separate “Challenge round!” message from the in-game HUD.

### Fixes

- Players are less likely to fall into pits during the Pregame menu.
- Five seconds after the match timer starts, dead players are moved to their nearest walkable ground and revived together. The match is protected from a team wipe for the first six seconds.
- Ammo Pack now refills Cassidy's expanded magazine after Combat Roll, just as it does after a regular reload.
- Players who leave their Augment on Random always receive Kevlar in Swarm Shootout and Pandora's Box. Players can still choose any Augment manually.

### Balance

#### Buffs

- Bolt Strike's cooldown is now 17 seconds, down from 20.
- Touching a charged Charge Battery now grants 17% ultimate charge, up from 15%.
- Telekinesis fires forward even with no targets, pushes minibosses and bosses, reaches 25 m (up from 20 m), and deals 40 damage per target (up from 35).
- The wave from Wrestler's throw deals 40 damage per target, up from 35.
- Highrise launch impulse increased by 5%.
- Auspex Scan now has a 13-second cooldown, down from 15, and increases damage taken by marked zombies, including minibosses, by 50%, up from 40%. Objective bosses and the Egg still take 20% bonus damage.
- Laser Barricade is now 7 m wide, up from 6 m, and has a 23-second placement cooldown, down from 25 seconds.

#### Nerfs

- Wrestler can hold bosses for 0.7 seconds, down from 1 second.
- Plague Doctor now grants +35% healing to all targets, down from +50% on uninfected targets and +87.5% on infected targets.
- While attached as Hitchhiker, Plague Doctor loses the ability to reduce their own or their carrier's infection.
- Soldier: 76's Tactical Visor loses its +50% damage bonus.
- Tank heroes now deal 86% of their base damage, down from 88%.
- Survivalist now heals for 10% of damage dealt, down from 12%.

## 3.0 - 2026-11-28

### New

- Ammo Pack now also refills the magazine when the player activates their Ultimate.
- Hitchhiker moves to the Augment slot and can be paired with any Enhancement. Press Crouch + Jump to attach to a nearby ally or detach.
- Reaching an ally or zombie with Grapnel Launcher sends out a wave that knocks back nearby zombies and deals 30 damage to each. Wave hits can trigger on-hit Enhancements.
- Telekinesis pushes zombies in a 20-meter cone around the crosshair. Each hit deals 35 damage and pushes forward with the same strength at any range. The push plays the Grapnel Launcher wave sound and has a 14-second cooldown, down from 15.
- Throwing a zombie with Wrestler now pushes other zombies within 10 meters and up to 90° off the crosshair, dealing 35 damage to each.

### Fixes

- Players who die in the first 10 seconds of a match automatically revive after going down. A team wipe during those 10 seconds does not end the match.
- Ammo Pack now works correctly for most heroes, except Wuyang, Mauga, Jetpack Cat, and D.Mon (Pilot Form).
- Downfallen (Sigma) gives players 1.25 seconds to interrupt its grab with crowd control or a hack. An interrupted grab releases the player without a throw or knockdown.
- Beacon of Healing now uses a yellow smoke aura on the player, matching the size of Super Nano and Dash, because the previous effect obscured players' view.
- If No Cooldowns is already active at ultimate start, Charge Battery refreshes it to 8 seconds when less time remains.
- The third-person camera temporarily gives way to the native view during emotes and the ultimates of Bastion, Junkrat, and Doomfist.
- Laser Barricade counts only the HP it loses on contact toward knockdown. A zombie needs to remove at least 4,900 HP to be knocked down.

### Balance

- **Buff** — Zarya's Particle Barrier and Projected Barrier each recharge 1 second faster, with cooldowns of 11 and 8 seconds respectively.
- **Buff** — Grapnel Launcher's cooldown is now 12 seconds, down from 14.
- **Buff** — Grapnel Launcher pulls the player 25% faster (50 m/s, up from 40 m/s).
- **Buff** — Highrise now grants +80% damage, up from +55%, until landing or for up to 4 seconds, down from 5, plus the 0.1-second grace period.
- **Buff** — Bulking Season now loses 40% of its stacks on death, down from 50%. Remaining stacks are rounded down.
- **Buff** — Bulking Season now grants +0.75% max health per stack, up from +0.5%, and caps the bonus at +150%, up from +100%.
- **Buff** — Engineer gains 4% ultimate charge each time they give armor to an ally.
- **Buff** — Engineer can now hold up to 700 scrap, up from 500.
- **Buff** — Zombie deaths now grant Engineer scrap and can trigger Scavenger powerups from up to 20 meters away, up from 15.
- **Buff** — Auspex Scan now increases damage taken by minibosses by 40%, up from 20%.
- **Buff** — Charge Battery now grants 8 seconds of No Cooldowns at ultimate start, up from 7.
- **Buff** — Vital Charge now gains 1 energy per 2.7 HP healed, including health packs, down from 3 HP.
- **Buff** — Plague Doctor now grants +50% healing, up from +40%. The total bonus on infected targets is now +87.5%, up from +75%.
- **Nerf** — Born to Battle grants the first ability reset on a final blow. Earn the second with three more final blows before spending the first. Spending a reset clears any partial progress toward the second.
- **Nerf** — Wrestler no longer reduces damage taken while holding a zombie.
- **Nerf** — Tank heroes now deal 88% of their base damage, down from 90%.
- **Nerf** — Damage heroes now deal 94% of their base damage, down from 95%.
- **Nerf** — Jetpack Cat cannot use Frenetic Flight while holding a zombie with Wrestler.
- **Nerf** — Grapnel Launcher direct hits now deal 75 damage, down from 100.
- **Nerf** — Laser Barricade now knocks down large bosses for at most 1 second per contact.
- **Nerf** — Nearby zombie deaths now have a 3% chance to yield a powerup for Scavenger, down from 5%.
