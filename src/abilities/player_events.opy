#!mainFile "../../main.opy"

def applyHitEnhancements():
    @Name "applyHitEnhancements"

    # Both callers verify positive damage. Keep tmp0/tmp1 intact for Telekinesis.
    if eventPlayer.enhancementId == Enhancement.PYROTECHNIC:
        applyPyrotechnicHitMacro(enhancementHitVictim)
    elif eventPlayer.enhancementId == Enhancement.VITAL_CHARGE:
        applyVitalChargeHitMacro(enhancementHitVictim)


def applyDamageReceivedModifier():
    @Name "applyDamageReceivedModifier"
    # The only Team 1 Set Damage Received writers are the Dash protection
    # window, the Super Nano power-up and the ultimate resist. Every state
    # edge calls this recompute; the strongest (lowest) intake wins and the
    # resists never stack. SWARM SHOOTOUT lowers intake through Start Damage
    # Modification, which multiplies on top and stays outside this recompute.
    # Synchronous tmp3 scratch. Dash activation retains its direction in tmp0.
    #!define isDashResistActive tmp3
    isDashResistActive = dashProtectionActive()
    # Cache the DoT gate for the bite, rocket, Molten Core, gas and explosion rules.
    eventPlayer.isDotProtected = eventPlayer.isUsingUltimate() or isDashResistActive
    # After Dash is handled, isDotProtected reflects the ultimate state.
    eventPlayer.setDamageReceived(0 if isDashResistActive else 50 if eventPlayer.powerUpSuperNanoAuraId else 65 if eventPlayer.isDotProtected else 100)


rule "CROWD CONTROL STATUS":
    @Event eachPlayer
    @Condition eventPlayerHasHardCrowdControl == true

    eventPlayer.isCrowdControlled = true
    waitUntil(not ruleCondition, Math.INFINITY)
    eventPlayer.isCrowdControlled = false


rule "PLAYER STARTS ULTIMATE":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.isUsingUltimate() == true

    # Refresh No Cooldowns only if Charge Battery extends the remaining time.
    if eventPlayer.enhancementId == Enhancement.CHARGE_BATTERY and eventPlayer.noCooldownsEndTime < getTotalTimeElapsed() + CHARGE_BATTERY_NO_COOLDOWNS_DURATION:
        noCooldownsDuration = CHARGE_BATTERY_NO_COOLDOWNS_DURATION
        noCooldowns()
    if eventPlayer.augmentId == Augment.AMMO_PACK:
        ammoPackApplyCapacity = false
        refillAmmoPack()


rule "PLAYER DEALT FINAL BLOW":
    @Event playerDealtFinalBlow
    @Team 1

    if eventPlayer.enhancementId == Enhancement.BORN_TO_BATTLE:
        creditBornToBattleFinalBlowMacro()

    if currentObjectiveType != ObjectiveType.KILL_ZONE:
        return
    # Reuse the victim's zone check for scoring and moving the center. Both reads are synchronous.
    #!define killZoneVictimInside tmp0
    killZoneVictimInside = distance(victim, killZoneCenter) < objectiveRad
    if killZoneVictimInside or playerTargetList.any(lambda x: distance(x, killZoneCenter) < objectiveRad):
        if killZoneVictimInside or distance(eventPlayer, killZoneCenter) < objectiveRad:
            victim.botRespawnDelay = 2
            killZoneEliminationScore += ceil(victim.botBaseHealth / 280)
            if killZoneEliminationScore >= ELIMINATIONS_NEEDED_PER_OBJECTIVE:
                markObjectiveComplete()
                #Give all bots a long respawn time
                delayObjectiveZombieRespawns()
        #Adjust Kill Zone Positions
        killZoneCenter += 0.5 * directionTowards(killZoneCenter, victim)


rule "PLAYER EARNED ELIMINATION":
    @Event playerEarnedElimination
    @Team 1

    if eventPlayer.enhancementId == Enhancement.BULKING_SEASON:
        creditBulkingSeasonEliminationMacro()


rule "PLAYER DIED":
    @Event playerDied
    @Team 1
    if eventPlayer.enhancementId == Enhancement.BULKING_SEASON:
        applyBulkingSeasonDeathMacro()
    elif eventPlayer.enhancementId == Enhancement.ENGINEER and eventPlayer.enhancementScrapBeamEntity:
        clearEngineerBeamOnDeathMacro()

    clearDashProtectionOnDeath()
    # Death ends the ultimate resist with the ultimate itself, and Super Nano
    # cleans up on its own thread (~1.25s, always before any respawn), so the
    # recompute restores the normal intake for the next life.
    applyDamageReceivedModifier()
    # Health pools vanish with death, so any player's scrap-armor stacks must
    # go with them, whatever their enhancement or augment.
    if eventPlayer.scrapArmorAmount:
        eventPlayer.scrapArmorAmount = 0


rule "PLAYER DEALT HEALING":
    @Event playerDealtHealing
    @Team 1

    if eventPlayer.enhancementId == Enhancement.PLAGUE_DOCTOR:
        applyPlagueDoctorHealingMacro()


rule "PLAYER DEALT DAMAGE":
    @Event playerDealtDamage
    @Team 1
    @Condition victim != attacker
    @Condition eventDamage > 0

    # Include damage from the hero, primary enhancement and scripted powerups.
    applySurvivalistLifesteal(eventPlayer, eventDamage)

    if eventPlayer.enhancementId == Enhancement.BRAIN_KILLER and eventWasCriticalHit == true:
        applyBrainKillerCritMacro()

    # Scripted Damage has no Event Ability, keeping both bonuses from triggering themselves.
    if eventAbility == null:
        return

    if eventPlayer.enhancementId in [Enhancement.PYROTECHNIC, Enhancement.VITAL_CHARGE]:
        enhancementHitVictim = victim
        applyHitEnhancements()


rule "AUSPEX MARK CLEARS ON DEATH":
    @Event playerDied
    @Team 2
    @Condition eventPlayer.botAuspexExpiry > 0

    eventPlayer.botBlasterResistPct = 0
    clearAuspexMark()


rule "PLAYER PICKS UP HEALTH PACK":
    @Event playerReceivedHealing
    @Team 1

    # Event eligibility stays synchronous; WORKSHOP_NATIVE_UI_CORRUPTION.md.
    if (eventWasHealthPack == true):
        eventPlayer.startHealingOverTime(null, 5, 20)
        creditVitalChargeHealthPackMacro()
        # Keep discovered packs for the normal cure indicators.
        if healthpackPositionList.all(lambda x: distance(x, eventPlayer) > 5):
            healthpackPositionList.append(eventPlayer.getPosition())
        if healthpacksCureNormally:
            eventPlayer.stopAllDamageOverTime()
            eventPlayer.clearStatusEffect(Status.BURNING)
            if eventPlayer.infectionLevel > 0:
                eventPlayer.isInfected = false
                eventPlayer.infectionLevel = 0
        elif eventPlayer.isInfected:
            smallMessage(eventPlayer, "Health packs no longer cure infection.")
