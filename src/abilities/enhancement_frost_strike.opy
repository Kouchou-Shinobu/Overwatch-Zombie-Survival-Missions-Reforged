#!mainFile "../../main.opy"


macro useFrostStrike():
    if getTotalTimeElapsed() < eventPlayer.enhancementFrostStrikeReadyAt:
        return

    # The shared selector returns the living zombie closest to the crosshair.
    # All scratch is consumed before the beam's unconditional cleanup wait.
    #!define frostStrikeTarget tmp0
    #!define frostStrikeSplashTargets tmp1
    pullAimMode = PullAimMode.FROST_STRIKE
    selectPullAimTarget()
    if not frostStrikeTarget:
        return
    eventPlayer.enhancementFrostStrikeReadyAt = getTotalTimeElapsed() + FROST_STRIKE_COOLDOWN

    # Snapshot the splash before the primary can die, and both beam endpoints
    # before damage or cleanup. Player collision does not block the splash.
    frostStrikeSplashTargets = getPlayersInRadius(frostStrikeTarget, FROST_STRIKE_SPLASH_RADIUS, Team.2, LosCheck.SURFACES).filter(lambda target: target != frostStrikeTarget and target.isAlive() and target.isDummy() and not target.botIsTeleporting and not target.botIsInitializing)
    # Capture the audience for the static beam and both immediate effects before damage.
    #!define frostStrikeAudience tmp2
    frostStrikeAudience = getAllPlayers()
    createBeam(frostStrikeAudience, Beam.GOOD, augmentGrapnelCenter(eventPlayer), augmentGrapnelCenter(frostStrikeTarget), Color.SKY_BLUE, EffectReeval.NONE)
    eventPlayer.enhancementAttackBeamEntity = getLastCreatedEntity()
    playEffect(frostStrikeAudience, DynamicEffect.RING_EXPLOSION, Color.YELLOW, frostStrikeTarget, FROST_STRIKE_WAVE_RADIUS)
    # Play the cue near the caster so a distant target does not muffle it.
    playEffect(frostStrikeAudience, DynamicEffect.RING_EXPLOSION_SOUND, null, eventPlayer.getEyePosition() + eventPlayer.getFacingDirection(), 100)
    # The audience is consumed. Reuse its slot for the full set of hit targets.
    #!define frostStrikeHitTargets tmp2
    frostStrikeHitTargets = frostStrikeSplashTargets.concat(frostStrikeTarget)
    if missionBossActor in frostStrikeHitTargets:
        missionBossActor.setStatusEffect(eventPlayer, Status.FROZEN, FROST_STRIKE_BOSS_FREEZE_DURATION)
        frostStrikeHitTargets = frostStrikeHitTargets.exclude(missionBossActor)
    frostStrikeHitTargets.setStatusEffect(eventPlayer, Status.FROZEN, FROST_STRIKE_FREEZE_DURATION)
    damage(frostStrikeTarget, eventPlayer, FROST_STRIKE_DAMAGE)
    damage(frostStrikeSplashTargets, eventPlayer, FROST_STRIKE_SPLASH_DAMAGE)

    wait(FROST_STRIKE_BEAM_DURATION, Wait.IGNORE_CONDITION)
    clearEnhancementAttackBeam()
