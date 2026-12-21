# Born to Battle Enhancement Design

Final blows earn ability resets. Pressing an ability button again while the ability is on cooldown can spend one reset to use it immediately. The enhancement tracks two things separately. **Reserve** measures how many resets the player has earned. **Eligibility** determines whether a particular hero and button can use one now.

Update the relevant sections and regression checks whenever Born to Battle changes. The [implementation](../src/abilities/enhancement_born_to_battle.opy) uses one ongoing rule for both tracking and dispatch.

## How a reset works

1. On selection, `initializeBornToBattleMacro()` clears the reserve and creates the HUD.
2. Each final blow calls `creditBornToBattleFinalBlowMacro()` to increase the reserve.
3. While the reserve is nonzero, `BORN TO BATTLE TRACK RELEASED ABILITIES` tracks eligibility for each button.
4. The tracker compares the new snapshot with the previous one and calls `useBattleReset()` for the first newly pressed key. It records every simultaneous press before dispatch.
5. Successful branches reach `battleSpend` and call `spendBornToBattleReset()`. A rejected initial press yields one tick at `battleWait`. A retry that has already waited returns through `battleResume` immediately. Losing the rule conditions ends tracking.

## Reserve and HUD

The integer part of `enhancementBattleResetCharges` counts available resets. The fractional part tracks progress toward the second reset. The [constants](../src/core/constants.opy) set `BORN_TO_BATTLE_MAX_RESETS` to 2 and `BORN_TO_BATTLE_SECOND_RESET_PER_FINAL_BLOW` to 0.5.

| Current reserve | After another final blow | After spending one reset | Current HUD color |
| --- | --- | --- | --- |
| 0 | 1 | Unavailable | White |
| 1 | 1.5 | 0 | Sky blue |
| 1.5 | 2 | 0 | Sky blue |
| 2 | 2 | 1 | Green |

### `initializeBornToBattleMacro()`

[Enhancement initialization](../src/abilities/enhancements.opy) calls this macro to zero the reserve and clear `enhancementBattleConfig`. The tracker seeds a fresh snapshot when the reserve becomes usable. The HUD displays `Ability resets: {reserve}/{maximum}` including fractional progress. The reserve rounded down indexes the color array. `HudReeval.STRING_AND_COLOR` updates both automatically.

### `creditBornToBattleFinalBlowMacro()`

The [final blow rule](../src/abilities/player_events.opy) awards credit to Team 1 players with this enhancement before checking the objective type. The formula `min(2, max(1, reserve + 0.5))` guarantees a full reset on the first final blow and caps the reserve at two. Starting from zero, three consecutive final blows yield 1, 1.5 and 2.

### `spendBornToBattleReset()`

The formula `floor(reserve / 2)` leaves one reset only when spending from a full reserve. Spending at 1.5 clears the half reset. Simply subtracting one would leave an unusable 0.5 and keep the tracker scanning buttons.

Spending the last reset immediately clears the button snapshot and keeps the cached hero, triggers and retry settings. The next credit seeds held keys without dispatch, even when it arrives on the same tick. Spending from two preserves the current hero’s held keys and Piledriver lock.

Revisit the formula if the cap changes. With a cap and divisor of 3, spending from full would leave only one reset. Also check the HUD color array and [selection menu description](../src/start_menu/start_menu_enhancements_hud.opy).

## Ability types encountered so far

Use these cases to classify a new ability before adding a hero exception. Start with the input that requests a reset, then identify what Workshop can reliably observe after the write. A single ability can fit several rows. For example, Micro Missiles needs both a cast check and a mech check.

### Input and timing

| Ability type | Cases handled | Failure to prevent |
| --- | --- | --- |
| Instant cast | A ready skill that enters cooldown on the first press | That press could spend a reset on its own cooldown. Use the previous released state for standard eligibility. |
| Sustained or cancelable cast | Reaper’s Wraith Form, Echo’s Focusing Beam | A cancel press could spend a reset. Block arming while the skill is active. |
| Independent inputs while another key stays held | Echo’s Flight while gliding, Kiriko’s Swift Step and Protection Suzu, Doctrine’s Shrouded Momentum | One held key could hide later presses. Track release and press separately for each button. |
| Airborne action on a movement key | Hanzo’s Lunge, Lifeweaver’s jump ability, Wrecking Ball’s Piledriver | Ordinary movement could consume credit. Require a midair Jump release for the first two. For Piledriver, require 3 m of height and lock further resets until landing. |
| Shield plus attack | Brigitte’s Shield Bash, D.Mon’s Surging Strike | Raising the shield alone must cost nothing. Check the shield when Primary is pressed and allow the strike to miss. |
| Modifier plus several possible triggers | Doctrine’s Infuse | The base skill and modifier have different cooldowns. Select one to clear and preserve the original trigger for replay. |
| Form-dependent or excluded input | Ramattra’s Void Barrier vs. Block, D.Va’s Micro Missiles, Zarya’s Projected Barrier | The same hero ID can expose different actions. Check the current form before replay. Omit Projected Barrier from the button list entirely. |

### What a successful reset means

| Ability type | Cases handled | Action and spending rule |
| --- | --- | --- |
| Standard cooldown | Wraith Form | Try restoring one charge, then clear cooldown if charges still read zero. Spend after the write without forcing a cast. |
| Stored charges with unreliable cooldown | Blink, Concussion Mine, Repair Pack | Restore one charge only when empty. Require positive charge readback. Blink’s two inputs share this behavior. Press again to move. |
| Delayed native cast | Sierra’s Anchor Drone | Allow 16 ms for a normal cast. If still eligible, clear cooldown and spend without replaying the input. |
| Retry with observable cast activity | Helix Rockets, Swift Strike, Recall, Void Barrier, Micro Missiles, Particle Barrier, Inferno Rush, Quick Dash, Power Slide | A zero cooldown can be inconclusive. Clear cooldown and replay without adding a charge. Spend only on confirmed activity. |
| Retry without post-replay confirmation | Fire Strike, Immortality Field | Allow the native cast first, then clear cooldown and replay. These two exceptions can spend without observing a successful retry. A separate charge write risks restoring both Fire Strikes. |
| Shield strike with cooldown readback | Shield Bash, Surging Strike | Reject a cooldown still above 0.5 seconds after clearing. Otherwise replay Primary and spend without requiring a damage event. |
| Modifier with two cast signals | Infuse | Require the selected cast and Secondary activity to overlap during confirmation. Either signal alone is insufficient. |
| Target selection followed by a separate commitment | Reaper’s Shadow Step | Reopen targeting with one forced press and spend immediately. Choosing or canceling the destination is a later player decision. |

These cases summarize the [gameplay change history](../changelog.md) and the current implementation. Earlier fixes introduced release tracking and retries (`975c730`, `892af74`), followed by independent presses and combinations (`86f688e`). The sections below specify the current checks. For a new case, record the observed failure, the signal used to decide whether to spend and a regression check.

## Independent button presses

The tracker runs on Team 1 while the phase and enhancement pass `uiPhaseAndId`. It samples buttons only with a positive reserve. It builds the button list and hero configuration on first credit and refreshes them for a different hero. Zarya uses slots 0 and 1 only, excluding Projected Barrier. Brigitte, D.Mon and Doctrine use Primary in slot 0 and stop at slot 2. Secondary acts as a modifier for these three heroes.

| Priority | Default trigger | What prevents arming on release | Charge-only abilities |
| --- | --- | --- | --- |
| 0 | Secondary | Firing Secondary, except when the trigger is Primary | Tracer’s Blink |
| 1 | Ability 1 | Using Ability 1 | Tracer’s Blink and Junkrat’s Concussion Mine |
| 2 | Ability 2 | Using Ability 2 | Brigitte’s Repair Pack |
| 3 | Crouch | Piledriver lock | None |
| 4 | Jump | Hanzo or Lifeweaver on the ground | None |

### `battleHeroConfig()`

[The numeric table generator](../src/tools/create%20numbers.js) stores three routes per exceptional hero in fire, Ability 1, Ability 2 order. The lookup uses `heroCatalogConst` and the list of exceptional hero indices in `numbersList`. A missing index of −1 selects the leading three standard routes. The tracker appends two movement routes and the hero. It does both searches only when rebuilding the cache.

| Route | Meaning |
| --- | --- |
| `CHARGE` (0) | Restore one charge. `battleChargeOnly()` tests for the only zero route. |
| `RETRY` (2) | Give the native cast a tick before replay, bypassing standard arming. |
| `ANCHOR` (3) | Require standard arming, then check for a native cast before clearing cooldown. |
| `SHADOW_STEP` (4) | Clear cooldown and reopen targeting with one press. |
| `STANDARD` (5) | Try a charge first and fall back to clearing cooldown. |
| `MOVEMENT` (6) | Apply movement restrictions. In slot 0 this also selects the three-button Primary layout. Doctrine resolves Primary through the modifier checks before movement dispatch. |

The numeric values are internal to the route table. Keep every used slot populated. An absent entry could look like a charge-only route. The hero catalog keeps the zombie prefix and Ammo Pack order, with zero-capacity entries for additional heroes. Check the generator's 1,000-entry limit before extending the shared table.

### `battleButtonState(button, i)`

Each slot in `enhancementBattleResetReady` encodes both input history and eligibility. The first matching state wins.

| Value | Meaning |
| --- | --- |
| `-1` | A Piledriver reset has locked Crouch and the player is still airborne. |
| `-2` | The button is held. Another press requires a release first. |
| `2` (armed) | The released button has zero charges, passes the table’s restrictions and has over 0.5 seconds of cooldown or is charge-only. |
| `3` (idle) | The released button is ineligible for a standard reset. |

Sample the release blockers once into `battleBlocks`. Map the physical buttons into `battleNext`, then preserve a previous Piledriver lock in slot 3 while airborne. If the numeric snapshots compare equal, skip index selection and all player-slot writes.

On change, save the previous snapshot and commit the new one before dispatch. Select the first `HELD` state whose own previous slot was positive. Both released states admit a new press. Only `2` qualifies for the standard reset path. A cooldown that starts on the same press cannot grant its own reset. Missing entries on first credit or after an Extra Hero swap cannot pass the positive-slot check. Never use an array's truth value to decide whether to accept a press.

For example, Echo can hold Jump throughout Flight, release Ability 1 after the cast and press it again. Jump stays at `-2` and only Ability 1 has a new press. On simultaneous presses, array order decides priority. Rejection of the first press consumes the other edges in that snapshot too.

### Tracker recovery

Keep the reserve out of the ongoing rule conditions. Otherwise the last spend can end the rule, leaving its next activation dependent on Workshop observing a transition through zero. A timeout inside a stopped rule cannot restart it. Check the cached owner before sampling input. On mismatch, rebuild the configuration and clear the snapshot. This covers swaps during an empty reserve or a retry. The retry itself checks the old owner before writing or charging.

All paths pass through `battleResume` and its `Loop If Condition Is True` to recheck phase and enhancement ownership before the next sample.

- At zero, wait for an explicit `reserve > 0`. The wait only signals a wakeup. The rule does no button scans, cooldown reads or snapshot writes while waiting. A change of enhancement can leave the wait pending for up to one second, but the loop gate prevents writes to another enhancement’s slots.
- With credit, unchanged snapshots, releases and rejected initial presses yield 16 ms at `battleWait`. The same sample handles change detection and dispatch. This removes the second copy of the button map from the wait predicate and evaluates the activity array once per scan. It adds loop actions and two synchronous scratch writes per idle tick. Check server load with several players holding credit.
- After a spend or retry wait, resume immediately. A hero swap, release or second press during the wait must be visible at the first opportunity. Previously committed held states prevent duplicate spending. A last spend goes straight back to the credit wait.

The tracker serializes dispatch through the short cast waits below. A tap entirely inside a cast wait can go unseen. No delayed key presses are queued.

## Dispatch and combinations

`battleCanCast()` rejects snowball carriers, dead, hacked or crowd-controlled players. `useBattleReset()` applies the following routes. Only one route can spend per snapshot.

### Shield strikes

For Brigitte and mech D.Mon, raise the shield and press Primary. Only Primary must be released to rearm. The standard eligibility and movement checks apply. The shield must be active before the write, since D.Mon can lower it during the strike. Clear the Primary cooldown, reject a readback still above 0.5 seconds, then replay Primary and spend once. A miss is allowed. The damage event in [hero tuning](../src/abilities/hero_tuning.opy) does not establish the cooldown slot. Verify Primary reads and writes separately in game, especially for D.Mon. This route assumes the default Primary binding for Surging Strike.

### Doctrine’s Infuse

A new Primary, Ability 1 or Ability 2 press samples the Secondary modifier. Without it, Primary is ignored and both abilities retain their normal resets. Holding Secondary by itself cannot spend.

| With Secondary held | Action |
| --- | --- |
| Ability 1 or 2 has positive cooldown | Only consider a standard base reset when Secondary activity is visible. The normal eligibility and 0.5-second threshold still apply. |
| Primary or a ready base ability, Secondary already active | Let the native cast proceed without spending. |
| Primary or a ready base ability, Secondary inactive | Try the shared retry below. Clear only Secondary and replay the original trigger while Secondary is still held. |

Infuse cooldown and charge reads are unreliable. During the 64 ms confirmation window, `battleRetryConfirmed()` accepts either signal arriving first but requires both the selected cast and Secondary activity to overlap. A normal cast detected before the retry prevents a second cast. If the signals do not overlap, a successful cooldown write may go uncharged. Verify what Secondary activity represents with zero, one and two charges. A single request never clears both cooldowns.

### Shared retry

The tracker uses the selected slot's `RETRY` route. These pairs bypass standard arming because their cooldown or charge reads can be unreliable.

| Trigger | Heroes | Confirmation |
| --- | --- | --- |
| Secondary | Soldier: 76, Ramattra | Firing Secondary |
| Ability 1 | Zarya, Genji, Anran, Freja, Sojourn | Using Ability 1 |
| Ability 2 | Tracer, D.Va in mech | Using Ability 2 |
| Ability 2 | Reinhardt, Baptiste | No confirmation after replay |

`battleRetry` waits 16 ms, then rechecks rule conditions, hero, cast restrictions, the **selected** key and `battleCastActive()`. Holding a different key cannot keep a released request alive. A native cast costs nothing. Ramattra can retry only Void Barrier. Ability 1, ultimate activity or Nemesis armor excludes Block.

Clear the cooldown and replay the trigger without writing a charge. Except for Reinhardt and Baptiste, wait up to 64 ms for the selected cast, then verify ownership and activity. Release during this confirmation is allowed. Infuse additionally checks Secondary as described above. Sierra shares the initial wait only.

Micro Missiles can report zero cooldown during recovery. D.Va keeps the same hero ID when ejected, so check pilot form after the initial wait, before writing Ability 2. Keep the retry route cached across ejection and remeching. [Workshop compatibility reports](https://workshop.codes/wiki/articles/ow2-workshop-changesbugs#setting-ability-cooldown) also flag failed cooldown writes. If Ability 2 stays inactive, the retry costs nothing.

### Standard path

Require the selected slot to have been armed and recheck that charges are empty. Charge-only slots get one charge, with a positive readback required to spend. All other slots must still have over 0.5 seconds of cooldown. Crouch, Jump and shield strikes reject attached or rooted players. Hanzo gets an additional ground check at execution.

- Sierra’s Ability 1 must pass the initial retry wait and cooldown recheck. Clear its cooldown without forcing a press.
- Wrecking Ball needs at least 3 m altitude. Lock slot 3 before clearing its cooldown and forcing Crouch.
- Shield strikes use the Primary route above. Wraith Form and other standard abilities try one charge and clear the cooldown if charges still read zero.
- For Reaper’s Shadow Step, clear the cooldown, press Ability 2 once to reopen targeting and spend once immediately. The player chooses or cancels the destination. Skip the charge write because a playtest with it enabled showed a reset without a visible deduction.

## Variable lifetimes and maintenance

See the [shared storage contracts](../src/core/variables.opy). One rule owns these player slots throughout tracking and retry waits. It leaves them untouched after losing the enhancement and reseeds them on reentry.

- `enhancementBattleButtons` (actorTeamSlot25) holds triggers. `enhancementBattleConfig` (actorAbilitySlot2) stores numeric routes at 0–4 and the owner at 5. `battleOwner()` reads the owner across waits.
- `enhancementBattleResetReady` (actorTeamSlot24) holds the committed snapshot. `battleNext` (tmp3) and `battlePrevious` (tmp1) are synchronous. After mapping, `battleRoute` reuses `battleBlocks` (tmp2). No scratch value survives a wait.
- `enhancementBattleButtonIndex` (actorTeamSlot23) is written on a changed sample and preserves the selected slot through the initial wait. `battleTrigger()` reloads `battleResetButton` (tmp0) after that wait. For Infuse on Primary, the index then becomes 3 for `battleCastActive()` only. Never use it to index the trigger list after that conversion.
- Review trigger order, blocking, routes, cast signals, shortened lists and the Piledriver lock together when changing slots. A local practice harness must include `src/core/compressed numbers.opy` after the variable declarations to get the same profiles.

## Local practice HUD

In the local `analysis/debug_born_to_battle.opy` harness, `showDebugAbilityStats()` creates the right-side HUD once. Compare live cooldowns, charges, firing, ability use and altitude with the tracker's last committed snapshot. `practiceBattleState(i)` maps −2 to HELD, −1 to LOCK, 2 to ARMED and 3 to IDLE. Missing slots show a dash. Keep this lookup aligned with the state constants. The HUD reads no shared scratch and hides the snapshot at zero reserve or during an owner mismatch.

The Input row reads A1 and A2 directly from `isHoldingButton`. Compare it with HELD to distinguish live input from a stale snapshot. “Tracker waiting for hero” means the reserve is positive and the cache is empty or belongs to another hero. This can happen briefly before the first sample without a hero change. “Tracker inactive” means the reserve is empty and the rule is waiting for credit. Check that Zarya shows a dash for A2 and that switching to Brigitte changes the first tracked button to Primary. Cast gate shows only `battleCanCast()`. An open gate and ARMED state still leave hero-specific checks to pass.

## Regression checks after changes

These are verification steps, not recorded test results. For code changes, compile only `main.opy` with standard settings and inspect the generated Workshop conditions and array predicates. Verify cast timing in game.

- Earn three final blows from zero and check HUD values and colors. Spending from 1, 1.5 and 2 should leave 0, 0 and 1 respectively.
- Stay on one hero through repeated spends from 1 and 1.5. Restore credit immediately, one tick later and after several seconds without restarting the rule in the test harness. Verify the owner stays valid and the next fresh press resets. Repeat after swapping heroes at zero and after a missed credit wakeup.
- Hold a standard ability through its first cast and verify no deduction. Release and press again to reset. Test exactly 0.5 seconds remaining and a nonzero charge count.
- For Reaper, disable No Cooldowns and avoid final blows. Cancel targeting on a ready Shadow Step and verify no reset is spent. Complete a teleport, then release and press Ability 2 with more than 0.5 seconds left. Check that targeting reopens on that press without confirming a destination and the HUD drops from 1 to 0 or 2 to 1. Holding the key or cancelling targeting must cost nothing extra. At zero, complete the next teleport and verify another press cannot bypass its cooldown. Check Wraith Form separately after it ends.
- Verify both Blink inputs, Concussion Mine and Repair Pack restore only one charge. Confirm Zarya’s Projected Barrier cannot trigger a reset.
- Check midair Jump release for Hanzo and Lifeweaver, Wrecking Ball’s altitude threshold and landing unlock, and Ramattra’s Block exclusion.
- Verify a successful native cast costs nothing. Where confirmation applies, a failed retry should cost nothing and a cast registered after release should spend exactly once. Check the two heroes that skip confirmation separately.
- As D.Va, test a ready salvo, pressing again during a salvo, and a new press during cooldown while holding Defense Matrix. Compare actual missile launches, Using Ability 2 and the reserve. Check a failed write, pilot input, ejection during the first wait, and a fresh press after remeching. Verify Boosters still use standard eligibility.
- Swap heroes while holding a button and during a retry wait. Verify that eligibility and retries cannot transfer to the new hero. Switch enhancements and check that the previous rule leaves reused storage intact.
- With credit remaining, press Ability 1 while ready, release it during the cast and leave all keys up. Verify HELD clears without another input. Repeat after a blocked press and a failed retry. Hold a key for several seconds and verify no extra spending or repeated snapshot writes. Check that a change in slot 1 or 2 alone wakes dispatch.
- Cycle through Echo, Brigitte and Zarya with credit remaining, including a swap with Ability 1 held. Verify the owner and slot layout refresh without a kill. Spend the last reset and regain one immediately while holding a different key. Check that it requires a new press.
- As Echo, hold Jump through a Flight cast and cooldown. Release and press Ability 1 twice without releasing Jump. Test the reverse priority with a held Secondary and a new Ability 1 press. Check simultaneous inputs, held keys on first credit and failed requests that stay held after a hack ends.
- Start with slot 0 ready and untouched. Test Echo Flight and Focusing Beam, Kiriko Swift Step and Protection Suzu, and Doctrine’s unmodified Ability 1. Let the first cast end, release the trigger and press it again with over 0.5 seconds remaining. Check the reserve and cooldown separately. Repeat with slot 0 held. Inspect the compiled maps for one `Is Button Held` per button in the sample and a per-slot HELD/positive-previous test in the index calculation.
- Check a default hero and every generated profile. Verify Brigitte and D.Mon still get zero Ammo Pack capacity, the zombie prefix is unchanged and all existing numeric tables decode correctly. Compare idle server load at zero reserve and with credit under the same match conditions.
- Test Shield Bash and Surging Strike with shield down, raised, broken and during recovery. Include a miss, D.Mon pilot form, held Primary, and a second press without releasing Secondary. Record Primary cooldown before and after the write. Check that Repair Pack still restores one charge.
- For all three Infuse triggers, test Secondary alone, a native cast, no charges, a missing target, a cooling base ability, both unavailable and release during each wait. Check actual enhanced effects, remaining charges, cast count and reserve. Check that an unmodified Primary never spends.
