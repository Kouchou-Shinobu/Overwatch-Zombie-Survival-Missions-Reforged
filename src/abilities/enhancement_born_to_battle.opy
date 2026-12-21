#!mainFile "../../main.opy"

#!define ABILITY_BUTTONS [Button.SECONDARY_FIRE, Button.ABILITY_1, Button.ABILITY_2, Button.CROUCH, Button.JUMP]

# e.g. Hanzo and Lifeweaver must release Jump in midair before a reset can arm.
macro battleResetBlocked(i):
    [
        eventPlayer.isFiringSecondaryFire(), eventPlayer.isUsingAbility1(), eventPlayer.isUsingAbility2(),
        false, eventPlayer.isOnGround() and eventPlayer.getHero() in [Hero.HANZO, Hero.LIFEWEAVER]
    ][i]


# Blink has two inputs. The other charge-only slots are Mine (1) and Repair Pack (2).
macro battleNeedsCharge(i):
    eventPlayer.enhancementBattleChargeSlots[i]


# Only a released, inactive skill can arm. Holding it preserves the previous owner,
# so neither rule order nor an instant cast can grant eligibility on that same press.
# Piledriver marks its slot -1 until landing, including during its windup.
macro battleReadyHero(button, i):
    -1 if eventPlayer.enhancementBattleResetReady[i] == -1 and not eventPlayer.isOnGround() else (
        eventPlayer.enhancementBattleResetReady[i] if eventPlayer.isHoldingButton(button) else eventPlayer.getHero()
    ) if (
        (eventPlayer.getAbilityCooldown(button) > 0.5 or battleNeedsCharge(i))
        and eventPlayer.getAbilityCharge(button) == 0
        and not battleResetBlocked(i)
    ) else null


rule "BORN TO BATTLE TRACK RELEASED ABILITIES":
    @Event eachPlayer
    @Team 1
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE)
    @Condition eventPlayer.enhancementBattleResetCharges != 0

    # Omit Projected Barrier entirely. Zarya has no Jump or Crouch cooldowns.
    eventPlayer.enhancementBattleButtons = [Button.SECONDARY_FIRE, Button.ABILITY_1] if eventPlayer.getHero() == Hero.ZARYA else ABILITY_BUTTONS
    # Cache charge-only slots outside the per-button wait predicate. The final entry
    # records the owner so Extra Hero can refresh this even without loadout initialization.
    eventPlayer.enhancementBattleChargeSlots = [
        eventPlayer.getHero() == Hero.TRACER,
        eventPlayer.getHero() in [Hero.TRACER, Hero.JUNKRAT],
        eventPlayer.getHero() == Hero.BRIGITTE,
        false, false, eventPlayer.getHero()
    ]
    # Refresh all changed slots together. Never clear another enhancement's shared slot.
    eventPlayer.enhancementBattleResetReady = eventPlayer.enhancementBattleButtons.map(lambda button, i: battleReadyHero(button, i))
    waitUntil(
        not eventPlayer.enhancementBattleResetCharges
        or eventPlayer.enhancementId != Enhancement.BORN_TO_BATTLE
        or eventPlayer.enhancementBattleChargeSlots[5] != eventPlayer.getHero()
        or eventPlayer.enhancementBattleButtons.any(lambda button, i: battleReadyHero(button, i) != eventPlayer.enhancementBattleResetReady[i]),
        Math.INFINITY
    )
    if ruleCondition:
        loop()
    if eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE:
        eventPlayer.enhancementBattleResetReady = []


macro spendBornToBattleReset():
    # Only a full reserve leaves one reset after spending.
    eventPlayer.enhancementBattleResetCharges = floor(eventPlayer.enhancementBattleResetCharges / BORN_TO_BATTLE_MAX_RESETS)


# Called after selecting the branch. The selected index is dead here; keep the
# original hero in its slot so an Extra Hero swap cannot redirect the retry.
macro checkBattleNativeCast(active):
    eventPlayer.enhancementBattleRetryHero = eventPlayer.getHero()
    waitUntil(active, 0.016)
    if not ruleCondition:
        return
    if active or eventPlayer.getHero() != eventPlayer.enhancementBattleRetryHero:
        return


# These cooldowns can read zero both before and after a failed write. Look for
# an actual cast instead. Releasing the button after the retry is allowed.
macro confirmBattleRetry(active):
    waitUntil(active, 0.064)
    if not active:
        return


rule "BORN TO BATTLE PLAYER USES ABILITY CHARGE":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE
    @Condition eventPlayer.enhancementBattleResetCharges != 0
    @Condition eventPlayer.carriedSnowballSlot == 0
    @Condition eventPlayer.enhancementBattleButtons.any(lambda x: eventPlayer.isHoldingButton(x)) == true

    if eventPlayer.isCrowdControlled or eventPlayer.isDead() or eventPlayer.hasStatus(Status.HACKED):
        return

    # Keep ABILITY_BUTTONS priority. The native retry branches reuse this slot.
    eventPlayer.enhancementBattleButtonIndex = eventPlayer.enhancementBattleButtons.map(lambda b: eventPlayer.isHoldingButton(b)).index(true)

    if eventPlayer.enhancementBattleButtonIndex < 0:
        return
    # Infuse, Inferno Rush, Quick Dash and Power Slide have unreliable charge
    # and cooldown reads. Try CD zero alone so a second write cannot refill twice.
    if eventPlayer.enhancementBattleButtonIndex == 0 and eventPlayer.getHero() in [Hero.SOLDIER, Hero.RAMATTRA]:
        checkBattleNativeCast(eventPlayer.isFiringSecondaryFire())
        if eventPlayer.getHero() == Hero.RAMATTRA:
            # Void Barrier only. Block shares the button in Nemesis Form.
            if eventPlayer.isUsingAbility1() or eventPlayer.isUsingUltimate() or hasNemesisArmor():
                return
        eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
        eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
        confirmBattleRetry(eventPlayer.isFiringSecondaryFire())
    elif eventPlayer.enhancementBattleButtonIndex == 2 and eventPlayer.getHero() in [Hero.REINHARDT, Hero.BAPTISTE, Hero.TRACER]:
        checkBattleNativeCast(eventPlayer.isUsingAbility2())
        # Writing another charge here could refill both Fire Strikes.
        eventPlayer.setAbilityCooldown(Button.ABILITY_2, 0)
        eventPlayer.forceButtonPress(Button.ABILITY_2)
        if eventPlayer.getHero() == Hero.TRACER:
            confirmBattleRetry(eventPlayer.isUsingAbility2())
    elif eventPlayer.enhancementBattleButtonIndex == 1 and eventPlayer.getHero() in [Hero.ZARYA, Hero.GENJI, Hero.ANRAN, Hero.FREJA, Hero.SOJOURN]:
        checkBattleNativeCast(eventPlayer.isUsingAbility1())
        eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
        eventPlayer.forceButtonPress(Button.ABILITY_1)
        confirmBattleRetry(eventPlayer.isUsingAbility1())
    else:
        if eventPlayer.enhancementBattleResetReady[eventPlayer.enhancementBattleButtonIndex] != eventPlayer.getHero():
            return
        # Grounded movement inputs must not spend an aerial skill reset.
        if eventPlayer.enhancementBattleButtonIndex >= 3:
            if eventPlayer.isAttached or eventPlayer.hasStatus(Status.ROOTED):
                return
            if eventPlayer.isOnGround() and eventPlayer.getHero() == Hero.HANZO:
                return
        # Synchronous only. Use literal buttons after any subsequent wait.
        #!define battleResetButton tmp0
        battleResetButton = eventPlayer.enhancementBattleButtons[eventPlayer.enhancementBattleButtonIndex]
        if eventPlayer.getAbilityCharge(battleResetButton):
            return
        if battleNeedsCharge(eventPlayer.enhancementBattleButtonIndex):
            eventPlayer.setAbilityCharge(battleResetButton, 1)
            if not eventPlayer.getAbilityCharge(battleResetButton):
                return
        else:
            if eventPlayer.getAbilityCooldown(battleResetButton) <= 0.5:
                return
            # Only these hero/button pairs bypass the normal charge write.
            if [null, Hero.SIERRA, null, Hero.WRECKING_BALL, null][eventPlayer.enhancementBattleButtonIndex] == eventPlayer.getHero():
                if eventPlayer.getHero() == Hero.SIERRA:
                    wait(0.016)
                    if not ruleCondition:
                        return
                    if eventPlayer.isUsingAbility1() or eventPlayer.getHero() != Hero.SIERRA:
                        return
                    if eventPlayer.getAbilityCooldown(Button.ABILITY_1) <= 0.5:
                        return
                    eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
                else:
                    if eventPlayer.getAltitude() < 3.5:
                        return
                    eventPlayer.enhancementBattleResetReady[3] = -1
                    eventPlayer.setAbilityCooldown(Button.CROUCH, 0)
                    eventPlayer.forceButtonPress(Button.CROUCH)
            else:
                if eventPlayer.getHero() != Hero.REAPER:
                    eventPlayer.setAbilityCharge(battleResetButton, 1)
                if not eventPlayer.getAbilityCharge(battleResetButton):
                    eventPlayer.setAbilityCooldown(battleResetButton, 0)

        goto battleSpend

    # Native casts can register after key-up. Verify ownership without requiring the key.
    if eventPlayer.enhancementId != Enhancement.BORN_TO_BATTLE or eventPlayer.getHero() != eventPlayer.enhancementBattleRetryHero:
        return
    battleSpend:
    spendBornToBattleReset()


macro initializeBornToBattleMacro():
    #Enhancement: Born to Battle
    eventPlayer.enhancementBattleResetCharges = 0
    eventPlayer.enhancementBattleResetReady = []
    createEnhancementHud(
        Enhancement.BORN_TO_BATTLE, EnhancementIcon.BORN_TO_BATTLE,
        f"Ability resets: {eventPlayer.enhancementBattleResetCharges}/{BORN_TO_BATTLE_MAX_RESETS}",
        [Color.WHITE, Color.SKY_BLUE, Color.GREEN][floor(eventPlayer.enhancementBattleResetCharges)],
        HudReeval.STRING_AND_COLOR
    )


macro creditBornToBattleFinalBlowMacro():
    eventPlayer.enhancementBattleResetCharges = min(
        BORN_TO_BATTLE_MAX_RESETS,
        max(1, eventPlayer.enhancementBattleResetCharges + BORN_TO_BATTLE_SECOND_RESET_PER_FINAL_BLOW)
    )
