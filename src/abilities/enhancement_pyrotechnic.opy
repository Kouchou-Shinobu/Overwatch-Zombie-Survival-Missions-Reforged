#!mainFile "../../main.opy"


macro initializePyrotechnicMacro():
    eventPlayer.enhancementPyroHitList = []
    createEnhancementHud(
        Enhancement.PYROTECHNIC, EnhancementIcon.PYROTECHNIC,
        f"Hits in {PYROTECHNIC_IGNITE_RANGE}m ignite zombies",
        Color.WHITE, HudReeval.NONE
    )


macro applyPyrotechnicHitMacro(hitTarget):
    if distance(eventPlayer, hitTarget) < PYROTECHNIC_IGNITE_RANGE:
        hitTarget.setStatusEffect(eventPlayer, Status.BURNING, PYROTECHNIC_BURN_DURATION)
        # Count repeated hits in the damage rule to keep this event path cheap.
        eventPlayer.enhancementPyroHitList.append(hitTarget)


rule "PYROTECHNIC APPLIES DAMAGE":
    @Event eachPlayer
    @Team 1
    # Keep the phase and enhancement ID in one Workshop Condition.
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.PYROTECHNIC)
    # The slot can still be unset before the player's enhancement initializes.
    @Condition eventPlayer.enhancementPyroHitList != false

    #!define pyroBurnTarget tmp0
    #!define pyroBurnDamagePerSecond tmp1
    while eventPlayer.enhancementPyroHitList:
        pyroBurnTarget = eventPlayer.enhancementPyroHitList[0]
        if pyroBurnTarget.isAlive():
            pyroBurnDamagePerSecond = min(4 * len(eventPlayer.enhancementPyroHitList.filter(lambda x: x == pyroBurnTarget)), 30)
            if pyroBurnTarget.isMissionBoss:
                pyroBurnDamagePerSecond /= 2
            pyroBurnTarget.startDamageOverTime(eventPlayer, PYROTECHNIC_BURN_DURATION, pyroBurnDamagePerSecond)
        eventPlayer.enhancementPyroHitList.remove(pyroBurnTarget)
    waitHalfSecond()
    if ruleCondition:
        loop()
