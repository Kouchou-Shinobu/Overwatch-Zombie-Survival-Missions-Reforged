#!mainFile "../../main.opy"

#!define ABILITY_BUTTONS [Button.SECONDARY_FIRE, Button.ABILITY_1, Button.ABILITY_2, Button.CROUCH, Button.JUMP]

# Only the tracker writes these player slots, including during the retry waits.
macro battleOwner():
    eventPlayer.enhancementBattleConfig[5]


macro battleTrigger():
    eventPlayer.enhancementBattleButtons[eventPlayer.enhancementBattleButtonIndex]


# One synchronous sample. Dispatch reuses tmp2 after the blockers are consumed.
#!define battleNext tmp3
#!define battleBlocks tmp2
#!define battleRoute tmp2
#!define battlePrevious tmp1
#!define battleResetButton tmp0

# Only released keys have positive states. Missing entries on entry or swap
# cannot trigger a press. Use numbers throughout, never mix booleans and IDs.
#!define BATTLE_LOCKED -1
#!define BATTLE_HELD -2
#!define BATTLE_ARMED 2
#!define BATTLE_IDLE 3

# The generator assigns zero exclusively to charge-only slots. Every tracked
# slot has a numeric route, including the two movement slots.
macro battleChargeOnly(route):
    not route


# Holding a key consumes its edge even when the cast is rejected.
macro battleButtonState(button, i):
    BATTLE_HELD if eventPlayer.isHoldingButton(button) else BATTLE_ARMED if (
        (eventPlayer.getAbilityCooldown(button) > 0.5 or battleChargeOnly(eventPlayer.enhancementBattleConfig[i]))
        and eventPlayer.getAbilityCharge(button) == 0
        and not battleBlocks[i]
    ) else BATTLE_IDLE


macro spendBornToBattleReset():
    # Only a full reserve leaves one reset after spending.
    eventPlayer.enhancementBattleResetCharges = floor(eventPlayer.enhancementBattleResetCharges / BORN_TO_BATTLE_MAX_RESETS)
    # Keep the hero configuration. A refill must sample held keys from scratch.
    if not eventPlayer.enhancementBattleResetCharges:
        eventPlayer.enhancementBattleResetReady = []


# Cast indices 0–2 follow the ordinary buttons. Index 3 is Infused Primary.
macro battleCastActive():
    [
        eventPlayer.isFiringSecondaryFire(), eventPlayer.isUsingAbility1(),
        eventPlayer.isUsingAbility2(), eventPlayer.isFiringPrimaryFire()
    ][eventPlayer.enhancementBattleButtonIndex]


# Either signal can arrive first for Infuse. Give both the full confirmation window.
macro battleRetryConfirmed():
    battleCastActive() and (eventPlayer.getHero() != Hero.DOCTRINE or eventPlayer.isFiringSecondaryFire())


macro battleCanCast():
    # The snowball slot is numeric. Both a carried slot and a pending negative drop block casts.
    not (eventPlayer.carriedSnowballSlot or eventPlayer.isCrowdControlled or eventPlayer.isDead() or eventPlayer.hasStatus(Status.HACKED))


macro useBattleReset():
    # Read the trigger into scratch only for the current synchronous section.
    battleResetButton = battleTrigger()
    if eventPlayer.getHero() == Hero.DOCTRINE:
        if eventPlayer.isHoldingButton(Button.SECONDARY_FIRE):
            # Both true means a cooling base skill with Infuse active. Both
            # false means Primary or a ready skill needs an Infuse retry.
            if (eventPlayer.enhancementBattleButtonIndex and eventPlayer.getAbilityCooldown(battleResetButton) > 0) != eventPlayer.isFiringSecondaryFire():
                goto battleWait
            if not eventPlayer.isFiringSecondaryFire():
                goto battleRetry
        elif not eventPlayer.enhancementBattleButtonIndex:
            goto battleWait

    # Read the cached route once. No scratch values survive battleRetry.
    battleRoute = eventPlayer.enhancementBattleConfig[eventPlayer.enhancementBattleButtonIndex]
    if battleRoute == BATTLE_RETRY:
        goto battleRetry
    if battlePrevious[eventPlayer.enhancementBattleButtonIndex] != BATTLE_ARMED:
        goto battleWait
    if eventPlayer.getAbilityCharge(battleResetButton):
        goto battleWait
    # Every nonzero route requires a cooldown after the retry bypass.
    if battleRoute:
        if eventPlayer.getAbilityCooldown(battleResetButton) <= 0.5:
            goto battleWait
        if battleRoute == BATTLE_ANCHOR:
            goto battleRetry
        if battleRoute == BATTLE_SHADOW_STEP:
            # Reopen targeting once, without restoring a charge or confirming a destination.
            goto battleReplay
        if battleRoute == BATTLE_MOVEMENT:
            if eventPlayer.isAttached or eventPlayer.hasStatus(Status.ROOTED):
                goto battleWait
            if eventPlayer.isOnGround() and eventPlayer.getHero() == Hero.HANZO:
                goto battleWait
            if battleResetButton == Button.PRIMARY_FIRE:
                # A strike can lower the shield. Check it before clearing the cooldown.
                if not eventPlayer.isFiringSecondaryFire() or (eventPlayer.getHero() == Hero.DMON and eventPlayer.isInAlternateForm()):
                    goto battleWait
                eventPlayer.setAbilityCooldown(Button.PRIMARY_FIRE, 0)
                if eventPlayer.getAbilityCooldown(Button.PRIMARY_FIRE) > 0.5:
                    goto battleWait
                goto battlePress
            if eventPlayer.getHero() == Hero.WRECKING_BALL and battleResetButton == Button.CROUCH:
                if eventPlayer.getAltitude() < 3.0:
                    goto battleWait
                eventPlayer.enhancementBattleResetReady[3] = BATTLE_LOCKED
                goto battleReplay

    # Both paths try one charge. Only ordinary abilities can fall back to cooldown.
    eventPlayer.setAbilityCharge(battleResetButton, 1)
    if not eventPlayer.getAbilityCharge(battleResetButton):
        if battleChargeOnly(battleRoute):
            goto battleWait
        eventPlayer.setAbilityCooldown(battleResetButton, 0)
    goto battleSpend

    battleReplay:
    eventPlayer.setAbilityCooldown(battleResetButton, 0)
    battlePress:
    eventPlayer.forceButtonPress(battleResetButton)
    goto battleSpend

    battleRetry:
    # Reload scratch after giving the native cast one tick.
    wait(0.016)
    if not ruleCondition:
        return
    if eventPlayer.getHero() != battleOwner():
        goto battleResume
    if not battleCanCast():
        goto battleResume
    battleResetButton = battleTrigger()
    if not eventPlayer.isHoldingButton(battleResetButton):
        goto battleResume
    # Once the button is captured, index 3 selects primary cast activity for Infuse.
    if battleResetButton == Button.PRIMARY_FIRE:
        eventPlayer.enhancementBattleButtonIndex = 3
    if battleCastActive():
        goto battleResume
    # Ejecting changes form without changing the cached hero. Check at replay.
    if eventPlayer.getHero() == Hero.DVA and eventPlayer.isInAlternateForm():
        goto battleResume
    if eventPlayer.getHero() == Hero.SIERRA:
        if eventPlayer.getAbilityCooldown(Button.ABILITY_1) <= 0.5:
            goto battleResume
        eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
        goto battleSpend
    if eventPlayer.getHero() == Hero.RAMATTRA:
        if eventPlayer.isUsingAbility1() or eventPlayer.isUsingUltimate() or hasNemesisArmor():
            goto battleResume
    if eventPlayer.getHero() == Hero.DOCTRINE:
        if not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE) or eventPlayer.isFiringSecondaryFire():
            goto battleResume
        eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
    else:
        eventPlayer.setAbilityCooldown(battleResetButton, 0)
    eventPlayer.forceButtonPress(battleResetButton)
    if eventPlayer.getHero() not in [Hero.REINHARDT, Hero.BAPTISTE]:
        waitUntil(battleRetryConfirmed(), 0.064)
        if not ruleCondition:
            return
        if eventPlayer.getHero() != battleOwner():
            goto battleResume
        if not battleRetryConfirmed():
            goto battleResume
    battleSpend:
    spendBornToBattleReset()
    goto battleResume


# The sparse table uses catalog indices. A missing profile at index -1
# selects the leading standard row. Append the movement routes and owner.
macro battleHeroConfig():
    numbersList.slice(
        NL_BATTLE_PROFILE_OFFSET + 3 + 3 * numbersList.slice(
            NL_BATTLE_HERO_OFFSET, NL_BATTLE_HERO_LEN
        ).index(heroCatalogConst.index(eventPlayer.getHero())),
        3
    ).concat([BATTLE_MOVEMENT, BATTLE_MOVEMENT, eventPlayer.getHero()])


rule "BORN TO BATTLE TRACK RELEASED ABILITIES":
    @Event eachPlayer
    @Team 1
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE)

    # The rule stays alive across zero-to-positive transitions. No button
    # scans or cooldown queries while waiting for the next final blow.
    if not eventPlayer.enhancementBattleResetCharges:
        waitUntil(eventPlayer.enhancementBattleResetCharges > 0, 1)
        goto battleResume

    # Recheck the owner before sampling, including after a swap at zero reserve.
    if battleOwner() != eventPlayer.getHero():
        eventPlayer.enhancementBattleConfig = battleHeroConfig()
        eventPlayer.enhancementBattleButtons = (
            [Button.PRIMARY_FIRE, Button.ABILITY_1, Button.ABILITY_2] if eventPlayer.enhancementBattleConfig[0] == BATTLE_MOVEMENT
            else [Button.SECONDARY_FIRE, Button.ABILITY_1] if eventPlayer.getHero() == Hero.ZARYA else ABILITY_BUTTONS
        )
        eventPlayer.enhancementBattleResetReady = []

    # Sample activity once per scan. A shield or Infuse never blocks Primary arming.
    battleBlocks = [
        eventPlayer.enhancementBattleButtons[0] == Button.SECONDARY_FIRE and eventPlayer.isFiringSecondaryFire(),
        eventPlayer.isUsingAbility1(), eventPlayer.isUsingAbility2(), false,
        eventPlayer.isOnGround() and eventPlayer.getHero() in [Hero.HANZO, Hero.LIFEWEAVER]
    ]
    battleNext = eventPlayer.enhancementBattleButtons.map(lambda button, i: battleButtonState(button, i))
    # Only Piledriver writes a lock. Preserve it through releases until landing.
    if eventPlayer.enhancementBattleResetReady[3] == BATTLE_LOCKED:
        if not eventPlayer.isOnGround():
            battleNext[3] = BATTLE_LOCKED
    if battleNext == eventPlayer.enhancementBattleResetReady:
        goto battleWait

    # Commit all simultaneous presses, including rejected ones. A missing
    # previous slot on first credit or hero change cannot pass the positive test.
    battlePrevious = eventPlayer.enhancementBattleResetReady
    eventPlayer.enhancementBattleResetReady = battleNext
    eventPlayer.enhancementBattleButtonIndex = battleNext.map(
        lambda state, i: state == BATTLE_HELD and battlePrevious[i] > 0
    ).index(true)
    if eventPlayer.enhancementBattleButtonIndex < 0:
        goto battleWait
    if not battleCanCast():
        goto battleWait
    useBattleReset()

    # Unchanged or rejected samples yield one tick. After a cast wait, resume
    # immediately to pick up releases, simultaneous changes or a hero swap.
    battleWait:
    wait(0.016)
    battleResume:
    if ruleCondition:
        loop()


macro initializeBornToBattleMacro():
    #Enhancement: Born to Battle
    eventPlayer.enhancementBattleResetCharges = 0
    eventPlayer.enhancementBattleConfig = []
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
