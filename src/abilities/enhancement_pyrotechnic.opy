#!mainFile "../../main.opy"


macro initializePyrotechnicMacro():
    eventPlayer.pyroHitsBySlot = []
    createEnhancementHud(
        Enhancement.PYROTECHNIC, EnhancementIcon.PYROTECHNIC,
        f"Hits in {PYROTECHNIC_IGNITE_RANGE}m ignite zombies",
        Color.WHITE, HudReeval.NONE
    )


macro applyPyrotechnicHitMacro(hitTarget):
    if distance(eventPlayer, hitTarget) < PYROTECHNIC_IGNITE_RANGE:
        hitTarget.setStatusEffect(eventPlayer, Status.BURNING, PYROTECHNIC_BURN_DURATION)
        eventPlayer.pyroHitsBySlot[hitTarget.getSlot()] += 1


rule "PYROTECHNIC APPLIES DAMAGE":
    @Event eachPlayer
    @Team 1
    # Keep the phase and enhancement ID in one Workshop Condition.
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.PYROTECHNIC)
    # Ignore both the uninitialized slot and an empty batch.
    @Condition eventPlayer.pyroHitsBySlot != false

    # Consume the living roster and per-target scratch synchronously before the wait.
    #!define pyroBurnTarget tmp0
    #!define pyroHitCount tmp1
    #!define pyroTargetIndex tmp2
    #!define pyroLivingTargets tmp3
    pyroLivingTargets = getLivingPlayers(Team.2)
    for pyroTargetIndex in range(len(pyroLivingTargets)):
        pyroBurnTarget = pyroLivingTargets[pyroTargetIndex]
        pyroHitCount = eventPlayer.pyroHitsBySlot[pyroBurnTarget.getSlot()]
        if pyroHitCount:
            pyroBurnTarget.startDamageOverTime(
                eventPlayer, PYROTECHNIC_BURN_DURATION,
                min(4 * pyroHitCount, 30) / (2 if pyroBurnTarget.isMissionBoss else 1)
            )
    # Drop dead bots' pending hits too. An empty array lets the rule idle until the next hit.
    eventPlayer.pyroHitsBySlot = []
    waitHalfSecond()
    if ruleCondition:
        loop()
