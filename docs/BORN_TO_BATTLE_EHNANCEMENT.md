# Born to Battle Enhancement Design

Final blows earn ability resets. Pressing an ability button again while the ability is on cooldown can spend one reset to use it immediately. The enhancement tracks two things separately. **Reserve** measures how many resets the player has earned. **Eligibility** determines whether a particular hero and button can use one now.

Update the relevant sections and regression checks whenever Born to Battle changes. The [implementation](../src/abilities/enhancement_born_to_battle.opy) contains eight macros, two rules and two `#!define` directives.

## How a reset works

1. On selection, `initializeBornToBattleMacro()` clears the reserve and eligibility records and creates the HUD.
2. Each final blow calls `creditBornToBattleFinalBlowMacro()` to increase the reserve.
3. While the reserve is nonzero, `BORN TO BATTLE TRACK RELEASED ABILITIES` tracks eligibility for each button.
4. On input, `BORN TO BATTLE PLAYER USES ABILITY CHARGE` selects the highest-priority held button. Specific hero and button combinations take the native retry path. All others take the standard path.
5. Both paths converge at `battleSpend`, which calls `spendBornToBattleReset()`. Early returns leave the reserve untouched.

## Reserve and HUD

The integer part of `enhancementBattleResetCharges` counts available resets. The fractional part tracks progress toward the second reset. The [constants](../src/core/constants.opy) set `BORN_TO_BATTLE_MAX_RESETS` to 2 and `BORN_TO_BATTLE_SECOND_RESET_PER_FINAL_BLOW` to 0.5.

| Current reserve | After another final blow | After spending one reset | Current HUD color |
| --- | --- | --- | --- |
| 0 | 1 | Unavailable | White |
| 1 | 1.5 | 0 | Sky blue |
| 1.5 | 2 | 0 | Sky blue |
| 2 | 2 | 1 | Green |

### `initializeBornToBattleMacro()`

[Enhancement initialization](../src/abilities/enhancements.opy) calls this macro to zero the reserve and clear `enhancementBattleResetReady` so previous eligibility cannot carry over. The HUD displays `Ability resets: {reserve}/{maximum}` including fractional progress. The reserve rounded down indexes the color array. `HudReeval.STRING_AND_COLOR` updates both automatically.

### `creditBornToBattleFinalBlowMacro()`

The [final blow rule](../src/abilities/player_events.opy) awards credit to Team 1 players with this enhancement before checking the objective type. The formula `min(2, max(1, reserve + 0.5))` guarantees a full reset on the first final blow and caps the reserve at two. Starting from zero, three consecutive final blows yield 1, 1.5 and 2.

### `spendBornToBattleReset()`

The formula `floor(reserve / 2)` leaves one reset only when spending from a full reserve. Spending at 1.5 clears the half reset. Simply subtracting one would leave an unusable 0.5 and keep rules gated on a nonzero reserve active.

Revisit the formula if the cap changes. With a cap and divisor of 3, spending from full would leave only one reset. Also check the HUD color array and [selection menu description](../src/start_menu/start_menu_enhancements_hud.opy).

## Eligibility tracking rule

For Team 1 players with a nonzero reserve who pass the phase and enhancement checks in `uiPhaseAndId`, the rule builds the button and charge arrays. The file-level `#!define ABILITY_BUTTONS` sets both slot order and input priority. Zarya uses only slots 0 and 1 to exclude Projected Barrier. She has no crouch or jump cooldowns.

| Slot | Button | When `battleResetBlocked(i)` is true | Abilities for which `battleNeedsCharge(i)` is true |
| --- | --- | --- | --- |
| 0 | Secondary fire | Firing secondary fire | Tracer’s Blink |
| 1 | Ability 1 | Using Ability 1 | Tracer’s Blink, Junkrat’s Concussion Mine |
| 2 | Ability 2 | Using Ability 2 | Brigitte’s Repair Pack |
| 3 | Crouch | Never | None |
| 4 | Jump | Hanzo or Lifeweaver is on the ground | None |

### `battleResetBlocked(i)`

Some abilities start cooling down during their cast. This predicate prevents them from becoming eligible while still active. Hanzo and Lifeweaver must release Jump in midair so an ordinary ground jump cannot arm an aerial reset.

### `battleNeedsCharge(i)`

Reads `enhancementBattleChargeSlots[i]`. With zero charges, the listed abilities bypass the requirement for more than 0.5 seconds of cooldown. The standard path restores one charge and checks the result. Blink occupies two slots because it has two inputs.

The rule caches hero comparisons outside the per-button wait predicate. Slot 5 records the hero who owns the cache. This lets Extra Hero swaps trigger a refresh even without loadout initialization. Slot 5 has no corresponding button.

### `battleReadyHero(button, i)`

Computes the next value of `enhancementBattleResetReady[i]`. The first matching row wins.

| Condition | Return value | Purpose |
| --- | --- | --- |
| Previous value is `-1` and the player is still airborne | `-1` | Lock Wrecking Ball’s Piledriver from windup until landing |
| Eligibility requirements fail | `null` | Clear eligibility |
| Eligible and button held | Previous value | Preserve existing ownership without granting it on the same press |
| Eligible and button released | Current hero | Record the hero who earned eligibility |

Eligibility requires zero charges, a false result from `battleResetBlocked(i)`, and either more than 0.5 seconds of cooldown or a true result from `battleNeedsCharge(i)`.

For example, a ready ability starts with a `null` record. Even if the first press starts its cooldown instantly, holding the button preserves `null`. Once the cast ends and the button is released, the slot records the hero. The next press preserves that owner for the execution rule to check. Swapping heroes while holding the button cannot transfer the old hero’s eligibility.

The rule refreshes all slots together with `map`. It then uses `waitUntil` to detect an empty reserve, a different enhancement or hero, or a change in any computed slot. The wait predicate still runs during the wait. If the rule conditions hold, the rule loops and rebuilds the arrays. Otherwise it clears eligibility only if the player still owns Born to Battle, protecting shared storage used by another enhancement.

## Input execution rule

The rule requires a Team 1 player with Born to Battle, a nonzero reserve, no carried snowball and at least one tracked button held. It exits early if the player is crowd-controlled, dead or hacked. It selects the first held button in array order and returns if no valid index remains. If that button fails a check, the rule does not try lower-priority buttons on the same invocation.

### Native retry path

The combinations below branch before the standard eligibility check. Some abilities report unreliable cooldowns or charges. The rule gives the game time to cast normally before clearing the cooldown and forcing another press. It skips the extra charge write to avoid restoring multiple charges at once.

| Button | Hero constants | Check after retry |
| --- | --- | --- |
| Secondary fire | `SOLDIER`, `RAMATTRA`, `DOCTRINE` | Firing secondary fire |
| Ability 1 | `ZARYA`, `GENJI`, `ANRAN`, `FREJA`, `SOJOURN` | Using Ability 1 |
| Ability 2 | `TRACER` | Using Ability 2 |
| Ability 2 | `REINHARDT`, `BAPTISTE` | Skip cast confirmation and check ownership directly |

Ramattra may retry only Void Barrier. The rule exits if Ability 1 or the ultimate is active, or if Nemesis armor is present, because Block shares the same input.

#### `checkBattleNativeCast(active)`

Stores the current hero and waits up to 16 ms for the cast state represented by `active`. It then rechecks the rule conditions. If they fail, the native cast has started, or the hero has changed, the rule exits without spending. Otherwise the caller clears the cooldown and forces the button press.

#### `confirmBattleRetry(active)`

Waits up to 64 ms after the forced press. If the cast is still inactive, the rule exits without spending. The cooldown can read zero both before and after a failed write, so the macro checks actual cast activity. A `return` in either macro exits the entire calling rule.

All native retry branches verify the enhancement and hero again before spending. Players may release the button during confirmation because a cast can register after release. Reinhardt and Baptiste can spend a reset without confirmation that the retry succeeded.

### Standard path

The recorded owner must match the current hero. Crouch and Jump also reject attached or rooted players. Grounded Hanzo gets an additional early return here. Lifeweaver’s ground restriction applies during eligibility tracking.

The rule checks the selected button again and exits if any charges remain. It then handles the following cases in order.

1. **Charge-only abilities** receive one charge. If the readback is still zero, the rule exits. All remaining cases require more than 0.5 seconds of cooldown.
2. **`SIERRA` Ability 1** waits 16 ms, then rechecks the rule conditions, hero, cast state and cooldown before clearing the cooldown.
3. **Wrecking Ball’s Crouch** requires at least 3.5 meters of altitude. The rule writes `-1` to the slot before clearing the cooldown and forcing Crouch.
4. **Other abilities** first receive an attempted one-charge refill, except for Reaper, who skips that write. If the charge count is still zero, the rule clears the cooldown.

The standard path jumps directly to `battleSpend`, bypassing the hero check specific to native retries. Cast confirmation varies by path. When investigating an unexpected deduction, identify the branch that ran first.

## Variable lifetimes and maintenance

See the shared storage contracts in [variables.opy](../src/core/variables.opy).

- `enhancementBattleButtonIndex` and `enhancementBattleRetryHero` both alias the player variable `actorTeamSlot23`. Once a native retry branch has been selected, the index is no longer needed. The branch can safely overwrite it with the hero and retain that value across waits. The standard path must not read the slot as a retry hero.
- The local `#!define battleResetButton tmp0` names a shared temporary slot to avoid repeated array indexing during synchronous work. Its contents may change across a wait, so the `SIERRA` branch uses the literal `Button.ABILITY_1` afterward.
- When reordering buttons, review the blocking and charge arrays, the cached hero marker, Zarya’s shortened list, branch indices, the special hero lookup and the Piledriver lock index together.

## Regression checks after changes

These are verification steps, not recorded test results. For code changes, compile only `main.opy` with standard settings and inspect the generated Workshop conditions and array predicates. Verify cast timing in game.

- Earn three final blows from zero and check HUD values and colors. Spending from 1, 1.5 and 2 should leave 0, 0 and 1 respectively.
- Hold a standard ability through its first cast and verify no deduction. Release and press again to reset. Test exactly 0.5 seconds remaining and a nonzero charge count.
- Verify both Blink inputs, Concussion Mine and Repair Pack restore only one charge. Confirm Zarya’s Projected Barrier cannot trigger a reset.
- Check midair Jump release for Hanzo and Lifeweaver, Wrecking Ball’s altitude threshold and landing unlock, and Ramattra’s Block exclusion.
- Verify a successful native cast costs nothing. Where confirmation applies, a failed retry should cost nothing and a cast registered after release should spend exactly once. Check the two heroes that skip confirmation separately.
- Swap heroes while holding a button and during a retry wait. Verify that eligibility and retries cannot transfer to the new hero. Switch enhancements and check that the previous rule leaves reused storage intact.
