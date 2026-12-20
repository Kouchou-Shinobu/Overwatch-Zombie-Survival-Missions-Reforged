#!mainFile "../../main.opy"

#!define ABILITY_BUTTONS [Button.SECONDARY_FIRE, Button.ABILITY_1, Button.ABILITY_2, Button.CROUCH, Button.JUMP]

# The first final blow grants a full reset. Only the second can be partial,
# so a nonzero reserve (1, 1.5 or 2) always covers a reset.

macro needsAbilityReset(button):
    eventPlayer.getAbilityCooldown(button) > 0.5 and eventPlayer.getAbilityCharge(button) == 0


macro isBattleResetArmed(button):
    eventPlayer.enhancementBattleResetReady[eventPlayer.enhancementBattleButtons.index(button)] == eventPlayer.getHero()


macro isProjectedBarrier(button):
    eventPlayer.getHero() == Hero.ZARYA and button == Button.ABILITY_2


macro trackAbilityReset(button, slotIndex):
    # The button was released during cooldown. Keep the next press out of
    # the expiration test so it cannot clear eligibility before the spend rule.
    eventPlayer.enhancementBattleResetReady[slotIndex] = eventPlayer.getHero()
    waitUntil(
        eventPlayer.getAbilityCooldown(button) <= 0.5
        or eventPlayer.getAbilityCharge(button)
        or not eventPlayer.enhancementBattleResetCharges,
        Math.INFINITY
    )
    eventPlayer.enhancementBattleResetReady[slotIndex] = null


rule "BORN TO BATTLE TRACK SECONDARY FIRE":
    @Event eachPlayer
    @Team 1
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE)
    @Condition eventPlayer.enhancementBattleResetCharges != 0
    @Condition needsAbilityReset(Button.SECONDARY_FIRE)
    @Condition eventPlayer.isHoldingButton(Button.SECONDARY_FIRE) == false

    trackAbilityReset(Button.SECONDARY_FIRE, 0)


rule "BORN TO BATTLE TRACK ABILITY 1":
    @Event eachPlayer
    @Team 1
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE)
    @Condition eventPlayer.enhancementBattleResetCharges != 0
    @Condition needsAbilityReset(Button.ABILITY_1)
    @Condition eventPlayer.isHoldingButton(Button.ABILITY_1) == false

    trackAbilityReset(Button.ABILITY_1, 1)


rule "BORN TO BATTLE TRACK ABILITY 2":
    @Event eachPlayer
    @Team 1
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE)
    @Condition eventPlayer.enhancementBattleResetCharges != 0
    @Condition needsAbilityReset(Button.ABILITY_2)
    @Condition eventPlayer.isHoldingButton(Button.ABILITY_2) == false

    trackAbilityReset(Button.ABILITY_2, 2)


rule "BORN TO BATTLE TRACK CROUCH":
    @Event eachPlayer
    @Team 1
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE)
    @Condition eventPlayer.enhancementBattleResetCharges != 0
    @Condition needsAbilityReset(Button.CROUCH)
    @Condition eventPlayer.isHoldingButton(Button.CROUCH) == false

    trackAbilityReset(Button.CROUCH, 3)


rule "BORN TO BATTLE TRACK JUMP":
    @Event eachPlayer
    @Team 1
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE)
    @Condition eventPlayer.enhancementBattleResetCharges != 0
    @Condition needsAbilityReset(Button.JUMP)
    @Condition eventPlayer.isHoldingButton(Button.JUMP) == false

    trackAbilityReset(Button.JUMP, 4)


macro spendBornToBattleReset():
    # Only a full reserve leaves one reset after spending.
    eventPlayer.enhancementBattleResetCharges = floor(eventPlayer.enhancementBattleResetCharges / BORN_TO_BATTLE_MAX_RESETS)


rule "BORN TO BATTLE PLAYER USES ABILITY CHARGE":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE
    @Condition eventPlayer.enhancementBattleResetCharges != 0
    @Condition eventPlayer.carriedSnowballSlot == 0
    @Condition eventPlayer.enhancementBattleButtons.any(lambda x: eventPlayer.isHoldingButton(x)) == true

    # Retain button priority and fall back to the previous choice if all buttons were released.
    eventPlayer.enhancementBattleAbilityButton = (
        eventPlayer.enhancementBattleButtons
        .filter(lambda button: eventPlayer.isHoldingButton(button))
        .concat(eventPlayer.enhancementBattleAbilityButton)
    )[0]

    # Allow time for Fire Strike, Projected Barrier or Immortality Field to register a native cast.
    if eventPlayer.getHero() in [Hero.REINHARDT, Hero.ZARYA, Hero.BAPTISTE] and eventPlayer.enhancementBattleAbilityButton == Button.ABILITY_2:
        waitUntil(eventPlayer.isUsingAbility2(), 0.016)
        if eventPlayer.isUsingAbility2():
            return

    # Workshop reports zero cooldown for Fire Strike, Immortality Field and Particle Barrier.
    if eventPlayer.getHero() in [Hero.REINHARDT, Hero.BAPTISTE] and eventPlayer.enhancementBattleAbilityButton == Button.ABILITY_2:
        # Writing a charge after resetting Fire Strike can restore both charges.
        eventPlayer.setAbilityCooldown(Button.ABILITY_2, 0)
        eventPlayer.forceButtonPress(Button.ABILITY_2)
    elif eventPlayer.getHero() == Hero.ZARYA and eventPlayer.enhancementBattleAbilityButton == Button.ABILITY_1:
        waitUntil(eventPlayer.isUsingAbility1(), 0.016)
        if eventPlayer.isUsingAbility1():
            return
        # Retry before writing the charge. A charge alone can leave Barrier locked.
        eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
        eventPlayer.forceButtonPress(Button.ABILITY_1)
        eventPlayer.setAbilityCharge(Button.ABILITY_1, 1)
    else:
        # Extra Hero swaps retain the enhancement. A charge can recover before the tracker clears.
        if not isBattleResetArmed(eventPlayer.enhancementBattleAbilityButton):
            return
        if eventPlayer.getAbilityCooldown(eventPlayer.enhancementBattleAbilityButton) <= 0.5:
            return
        if eventPlayer.getAbilityCharge(eventPlayer.enhancementBattleAbilityButton):
            return

        if eventPlayer.getHero() != Hero.REAPER:
            eventPlayer.setAbilityCharge(eventPlayer.enhancementBattleAbilityButton, 1)
        # Projected Barrier only receives a charge, even if the readback is zero.
        if not isProjectedBarrier(eventPlayer.enhancementBattleAbilityButton) and not eventPlayer.getAbilityCharge(eventPlayer.enhancementBattleAbilityButton):
            eventPlayer.setAbilityCooldown(eventPlayer.enhancementBattleAbilityButton, 0)

    spendBornToBattleReset()


macro initializeBornToBattleMacro():
    #Enhancement: Born to Battle
    # enhancementBattleAbilityButton: selected ability button, retained through waits to reset its charge or cooldown.
    eventPlayer.enhancementBattleResetCharges = 0
    eventPlayer.enhancementBattleResetReady = []
    eventPlayer.enhancementBattleButtons = ABILITY_BUTTONS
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
