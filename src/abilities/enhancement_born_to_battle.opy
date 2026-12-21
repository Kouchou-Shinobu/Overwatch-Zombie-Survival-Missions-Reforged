#!mainFile "../../main.opy"

#!define ABILITY_BUTTONS [Button.SECONDARY_FIRE, Button.ABILITY_1, Button.ABILITY_2, Button.CROUCH, Button.JUMP]

# Only the tracker writes these player slots, including during the retry waits.
macro battleOwner():
    eventPlayer.enhancementBattleConfig[5]


macro battleTrigger():
    eventPlayer.enhancementBattleButtons[eventPlayer.enhancementBattleButtonIndex]


# Synchronous scratch. Never read the old snapshot or the trigger across a wait.
#!define battlePrevious tmp1
#!define battleResetButton tmp0

# Only released keys have positive states. Missing entries on entry or swap
# cannot trigger a press. Use numbers throughout, never mix booleans and IDs.
#!define BATTLE_LOCKED -1
#!define BATTLE_HELD -2
#!define BATTLE_ARMED 2
#!define BATTLE_IDLE 3

# Holding a key consumes its edge even when the cast is rejected. Keep the
# Piledriver lock through windup and flight, including releases before landing.
macro battleButtonState(button, i):
    BATTLE_LOCKED if eventPlayer.enhancementBattleResetReady[i] == BATTLE_LOCKED and not eventPlayer.isOnGround() else (
        BATTLE_HELD if eventPlayer.isHoldingButton(button) else BATTLE_ARMED if (
            (eventPlayer.getAbilityCooldown(button) > 0.5 or eventPlayer.enhancementBattleConfig[i])
            and eventPlayer.getAbilityCharge(button) == 0
            and not [
                button == Button.SECONDARY_FIRE and eventPlayer.isFiringSecondaryFire(),
                eventPlayer.isUsingAbility1(), eventPlayer.isUsingAbility2(), false,
                eventPlayer.isOnGround() and eventPlayer.getHero() in [Hero.HANZO, Hero.LIFEWEAVER]
            ][i]
        ) else BATTLE_IDLE
    )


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
    eventPlayer.carriedSnowballSlot == 0 and not eventPlayer.isCrowdControlled and not eventPlayer.isDead() and not eventPlayer.hasStatus(Status.HACKED)


macro useBattleReset():
    # Read the trigger into scratch only for the current synchronous section.
    battleResetButton = battleTrigger()
    if eventPlayer.getHero() == Hero.DOCTRINE:
        if eventPlayer.isHoldingButton(Button.SECONDARY_FIRE):
            # A cooling base ability can use the standard path only with Infuse active.
            if eventPlayer.enhancementBattleButtonIndex and eventPlayer.getAbilityCooldown(battleResetButton) > 0:
                if not eventPlayer.isFiringSecondaryFire():
                    goto battleWait
            else:
                if eventPlayer.isFiringSecondaryFire():
                    goto battleWait
                goto battleRetry
        elif not eventPlayer.enhancementBattleButtonIndex:
            goto battleWait

    if eventPlayer.enhancementBattleButtonIndex == eventPlayer.enhancementBattleConfig[6]:
        goto battleRetry
    if battlePrevious[eventPlayer.enhancementBattleButtonIndex] != BATTLE_ARMED or eventPlayer.getAbilityCharge(battleResetButton):
        goto battleWait
    if eventPlayer.enhancementBattleConfig[eventPlayer.enhancementBattleButtonIndex]:
        eventPlayer.setAbilityCharge(battleResetButton, 1)
        if not eventPlayer.getAbilityCharge(battleResetButton):
            goto battleWait
    else:
        if eventPlayer.getAbilityCooldown(battleResetButton) <= 0.5:
            goto battleWait
        if eventPlayer.enhancementBattleButtonIndex >= 3 or battleResetButton == Button.PRIMARY_FIRE:
            if eventPlayer.isAttached or eventPlayer.hasStatus(Status.ROOTED):
                goto battleWait
            if eventPlayer.isOnGround() and eventPlayer.getHero() == Hero.HANZO:
                goto battleWait
        if battleResetButton == Button.PRIMARY_FIRE:
            # A strike may lower the shield. Check it before clearing the cooldown.
            if not eventPlayer.isFiringSecondaryFire() or (eventPlayer.getHero() == Hero.DMON and eventPlayer.isInAlternateForm()):
                goto battleWait
            eventPlayer.setAbilityCooldown(Button.PRIMARY_FIRE, 0)
            if eventPlayer.getAbilityCooldown(Button.PRIMARY_FIRE) > 0.5:
                goto battleWait
            eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)
        elif eventPlayer.getHero() == Hero.WRECKING_BALL and battleResetButton == Button.CROUCH:
            if eventPlayer.getAltitude() < 3.0:
                goto battleWait
            eventPlayer.enhancementBattleResetReady[3] = BATTLE_LOCKED
            eventPlayer.setAbilityCooldown(Button.CROUCH, 0)
            eventPlayer.forceButtonPress(Button.CROUCH)
        elif eventPlayer.getHero() == Hero.SIERRA and battleResetButton == Button.ABILITY_1:
            goto battleRetry
        elif eventPlayer.getHero() == Hero.REAPER and battleResetButton == Button.ABILITY_2:
            # Reopen targeting without writing a charge or confirming a destination.
            eventPlayer.setAbilityCooldown(Button.ABILITY_2, 0)
            eventPlayer.forceButtonPress(Button.ABILITY_2)
        else:
            eventPlayer.setAbilityCharge(battleResetButton, 1)
            if not eventPlayer.getAbilityCharge(battleResetButton):
                eventPlayer.setAbilityCooldown(battleResetButton, 0)
    goto battleSpend

    battleRetry:
    # Reload scratch after giving the native cast one tick.
    wait(0.016)
    if not ruleCondition:
        return
    battleResetButton = battleTrigger()
    # Once the button is captured, index 3 selects primary cast activity for Infuse.
    if battleResetButton == Button.PRIMARY_FIRE:
        eventPlayer.enhancementBattleButtonIndex = 3
    if eventPlayer.getHero() != battleOwner() or not battleCanCast():
        goto battleWait
    if not eventPlayer.isHoldingButton(battleResetButton) or battleCastActive():
        goto battleWait
    # Ejecting changes form without changing the cached hero. Check at replay.
    if eventPlayer.getHero() == Hero.DVA and eventPlayer.isInAlternateForm():
        goto battleWait
    if eventPlayer.getHero() == Hero.SIERRA:
        if eventPlayer.getAbilityCooldown(Button.ABILITY_1) <= 0.5:
            goto battleWait
        eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
        goto battleSpend
    if eventPlayer.getHero() == Hero.RAMATTRA:
        if eventPlayer.isUsingAbility1() or eventPlayer.isUsingUltimate() or hasNemesisArmor():
            goto battleWait
    if eventPlayer.getHero() == Hero.DOCTRINE:
        if not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE) or eventPlayer.isFiringSecondaryFire():
            goto battleWait
        eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
    else:
        eventPlayer.setAbilityCooldown(battleResetButton, 0)
    eventPlayer.forceButtonPress(battleResetButton)
    if eventPlayer.getHero() not in [Hero.REINHARDT, Hero.BAPTISTE]:
        waitUntil(battleRetryConfirmed(), 0.064)
        if not ruleCondition:
            return
        if eventPlayer.getHero() != battleOwner() or not battleRetryConfirmed():
            goto battleWait
    battleSpend:
    spendBornToBattleReset()


rule "BORN TO BATTLE TRACK RELEASED ABILITIES":
    @Event eachPlayer
    @Team 1
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE)

    # The rule stays alive across zero-to-positive transitions. No button
    # scans or cooldown queries while waiting for the next final blow.
    if not eventPlayer.enhancementBattleResetCharges:
        goto battleWait

    # Recheck the owner before sampling, including after a swap at zero reserve.
    if battleOwner() != eventPlayer.getHero():
        eventPlayer.enhancementBattleButtons = (
            [Button.PRIMARY_FIRE, Button.ABILITY_1, Button.ABILITY_2] if eventPlayer.getHero() in [Hero.DMON, Hero.BRIGITTE, Hero.DOCTRINE]
            else [Button.SECONDARY_FIRE, Button.ABILITY_1] if eventPlayer.getHero() == Hero.ZARYA else ABILITY_BUTTONS
        )
        # Five charge-only flags, owner, then the single native retry index (-1 if none).
        eventPlayer.enhancementBattleConfig = [
            eventPlayer.getHero() == Hero.TRACER, eventPlayer.getHero() in [Hero.TRACER, Hero.JUNKRAT], eventPlayer.getHero() == Hero.BRIGITTE,
            false, false, eventPlayer.getHero(),
            [
                eventPlayer.getHero() in [Hero.SOLDIER, Hero.RAMATTRA],
                eventPlayer.getHero() in [Hero.ZARYA, Hero.GENJI, Hero.ANRAN, Hero.FREJA, Hero.SOJOURN],
                eventPlayer.getHero() in [Hero.REINHARDT, Hero.BAPTISTE, Hero.TRACER, Hero.DVA]
            ].index(true)
        ]
        eventPlayer.enhancementBattleResetReady = []

    # Select from the actual buttons. Every key tests its own previous slot,
    # independent of Secondary/Primary and the truth value of the array.
    battlePrevious = eventPlayer.enhancementBattleResetReady
    eventPlayer.enhancementBattleButtonIndex = eventPlayer.enhancementBattleButtons.map(
        lambda button, i: battlePrevious[i] > 0 and eventPlayer.isHoldingButton(button)
    ).index(true)
    # Commit simultaneous edges before any branch can wait or reject a cast.
    eventPlayer.enhancementBattleResetReady = eventPlayer.enhancementBattleButtons.map(lambda button, i: battleButtonState(button, i))
    if eventPlayer.enhancementBattleButtonIndex < 0:
        goto battleWait
    if not battleCanCast():
        goto battleWait
    useBattleReset()

    # A change of reserve never ends the rule. Both waits return through
    # the same phase/loadout gate even if a wakeup is missed.
    battleWait:
    if eventPlayer.enhancementBattleResetCharges:
        waitUntil(
            not isGameplayActive or eventPlayer.enhancementId != Enhancement.BORN_TO_BATTLE
            or battleOwner() != eventPlayer.getHero()
            or eventPlayer.enhancementBattleButtons.any(lambda button, i: battleButtonState(button, i) != eventPlayer.enhancementBattleResetReady[i]),
            1
        )
    else:
        # Only a wakeup signal. The loop checks ownership before any slot is used.
        waitUntil(eventPlayer.enhancementBattleResetCharges > 0, 1)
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
