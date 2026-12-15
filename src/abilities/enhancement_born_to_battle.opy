#!mainFile "../../main.opy"


macro spendBornToBattleReset():
    # Only a full reserve leaves one reset after spending.
    eventPlayer.enhancementBattleResetCharges = floor(eventPlayer.enhancementBattleResetCharges / BORN_TO_BATTLE_MAX_RESETS)


rule "BORN TO BATTLE PLAYER USES ABILITY CHARGE":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE
    @Condition eventPlayer.enhancementBattleResetCharges >= 1
    @Condition eventPlayer.carriedSnowballSlot == 0
    @Condition [Button.SECONDARY_FIRE, Button.ABILITY_1, Button.ABILITY_2, Button.CROUCH, Button.JUMP].any(lambda x: eventPlayer.isHoldingButton(x)) == true

    # Retain button priority and fall back to the previous choice if all buttons were released.
    eventPlayer.enhancementBattleAbilityButton = (
        [Button.SECONDARY_FIRE, Button.ABILITY_1, Button.ABILITY_2, Button.CROUCH, Button.JUMP]
        .filter(lambda button: eventPlayer.isHoldingButton(button))
        .concat(eventPlayer.enhancementBattleAbilityButton)
    )[0]
    # Retain the native skill checks for Rein and Zarya before granting a charge.
    if eventPlayer.getHero() in [Hero.REINHARDT, Hero.ZARYA] and eventPlayer.enhancementBattleAbilityButton == Button.ABILITY_2:
        waitUntil(eventPlayer.isUsingAbility2(), 0.016)
        if eventPlayer.isUsingAbility2():
            return
    elif eventPlayer.getHero() == Hero.ZARYA and eventPlayer.enhancementBattleAbilityButton == Button.ABILITY_1:
        waitUntil(eventPlayer.isUsingAbility1(), 0.016)
        if eventPlayer.isUsingAbility1():
            return
    else:
        if eventPlayer.getHero() != Hero.REAPER:
            eventPlayer.setAbilityCharge(eventPlayer.enhancementBattleAbilityButton, eventPlayer.getAbilityCharge(eventPlayer.enhancementBattleAbilityButton) + 1)
        if not eventPlayer.getAbilityCharge(eventPlayer.enhancementBattleAbilityButton):
            if eventPlayer.getAbilityCooldown(eventPlayer.enhancementBattleAbilityButton) <= 0.5:
                return
            eventPlayer.setAbilityCooldown(eventPlayer.enhancementBattleAbilityButton, 0)
        goto bornToBattleSpendReset
    eventPlayer.setAbilityCharge(eventPlayer.enhancementBattleAbilityButton, 1)
    bornToBattleSpendReset:
    spendBornToBattleReset()


macro initializeBornToBattleMacro():
    #Enhancement: Born to Battle
    # enhancementBattleAbilityButton: selected ability button, retained through waits to reset its charge or cooldown.
    eventPlayer.enhancementBattleResetCharges = 0
    createEnhancementHud(
        Enhancement.BORN_TO_BATTLE, EnhancementIcon.BORN_TO_BATTLE,
        f"Ability resets: {eventPlayer.enhancementBattleResetCharges}/{BORN_TO_BATTLE_MAX_RESETS}",
        [Color.WHITE, Color.SKY_BLUE, Color.GREEN][floor(eventPlayer.enhancementBattleResetCharges)],
        HudReeval.STRING_AND_COLOR
    )


macro creditBornToBattleFinalBlowMacro():
    eventPlayer.enhancementBattleResetCharges = (
        1 if eventPlayer.enhancementBattleResetCharges < 1 else
        min(BORN_TO_BATTLE_MAX_RESETS, eventPlayer.enhancementBattleResetCharges + BORN_TO_BATTLE_SECOND_RESET_PER_FINAL_BLOW)
    )
