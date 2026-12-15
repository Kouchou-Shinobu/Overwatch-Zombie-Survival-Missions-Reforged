#!mainFile "../../main.opy"


macro initializePlagueDoctorMacro():
    # enhancementPlagueCureTotal: accumulated infection levels removed, including cure bonuses, displayed in the HUD.
    eventPlayer.setHealingDealt(100 + PLAGUE_DOCTOR_HEAL_BONUS_PCT)
    eventPlayer.enhancementPlagueCureTotal = 0
    createEnhancementHud(
        Enhancement.PLAGUE_DOCTOR, EnhancementIcon.PLAGUE_DOCTOR,
        f"Infection removed: {round(eventPlayer.enhancementPlagueCureTotal)}",
        Color.WHITE, HudReeval.STRING
    )


macro applyPlagueDoctorHealingMacro():
    # On Team 1, Hitchhiker owns the attachment flag. Self-heals also go through the recipient branch.
    if not eventPlayer.hitchhikerAttached and eventPlayer.isInfected:
        eventPlayer.infectionLevel -= eventHealing / 500
        eventPlayer.enhancementPlagueCureTotal += eventHealing / 500
    if healee.infectionLevel >= 1 and healee.enhancementId != Enhancement.ZOMBIE_HYBRID and (not eventPlayer.hitchhikerAttached or healee not in [eventPlayer, eventPlayer.hitchhikerCarrier]):
        healee.infectionLevel -= eventHealing / 275
        eventPlayer.enhancementPlagueCureTotal += eventHealing / 275
        if healee.infectionLevel < 1:
            healee.infectionLevel -= 0.5
            eventPlayer.enhancementPlagueCureTotal += 0.5
            playEffect(eventPlayer, DynamicEffect.GOOD_PICKUP_EFFECT, Color.GREEN, healee, 1)
            smallMessage(eventPlayer, "You cured yourself!" if healee == eventPlayer else "You cured {0} {1}!".format(healee, heroIcon(healee.getHero())))
