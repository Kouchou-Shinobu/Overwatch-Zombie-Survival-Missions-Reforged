#!mainFile "../../main.opy"

subroutine checkGrapnelCaster

# Synchronous result, consumed before the pull origin reuses tmp1.
#!define grapnelCasterCanMove tmp1

def checkGrapnelCaster():
    grapnelCasterCanMove = (
        eventPlayer.hasSpawned()
        and eventPlayer.isAlive()
        and not survivorMovementBlocked
        and eventPlayer.getHero() == eventPlayer.enhancementGrapnelLaunchHero
    )


macro initializeGrapnelLauncherMacro():
    createEnhancementHud(
        Enhancement.GRAPNEL_LAUNCHER, EnhancementIcon.GRAPNEL_LAUNCHER,
        f"Grapple: {ceil(eventPlayer.enhancementGrapnelReadyAt - getTotalTimeElapsed())}s CD" if getTotalTimeElapsed() < eventPlayer.enhancementGrapnelReadyAt else
        f"2x [{inputBindingString(Button.CROUCH)}]: grapple | {iconString(Icon.CHECKMARK)}",
        Color.RED if getTotalTimeElapsed() < eventPlayer.enhancementGrapnelReadyAt else Color.GREEN,
        HudReeval.STRING_AND_COLOR
    )


macro grapnelAnchorPosition(caster, target):
    playerBodyCenter(target) if target else caster.enhancementGrapnelSurface


macro useGrapnelLauncher():
    # Double Crouch already gates activation on a living player with Grapnel selected.
    # A miss does not consume the cooldown.
    if survivorMovementBlocked or getTotalTimeElapsed() < eventPlayer.enhancementGrapnelReadyAt:
        return
    # Zombies and allies are both valid anchors; the candidate closest in the
    # aim cone to the crosshair wins.
    # botIsTeleporting shares its slot with Team 1 votes/Rescue paths; only
    # interpret that slot as a teleport flag on Team 2, including during travel.
    # Shared selection consumes scratch synchronously; persist/capture its result before waits.
    pullAimMode = PullAimMode.GRAPNEL
    selectPullAimTarget()
    eventPlayer.enhancementGrapnelTarget = pullAimTarget
    if not pullAimTarget:
        # Cast past the limit so a miss fails the range check. The selector's
        # eye position is still in tmp3, and its player result has been consumed.
        #!define grapnelSurfaceDirection tmp0
        #!define grapnelSurfaceDistance tmp1
        #!define grapnelSurfaceHit tmp2
        grapnelSurfaceDirection = eventPlayer.getFacingDirection()
        grapnelSurfaceHit = raycastHitPosition(
            pullAimEyePosition, pullAimEyePosition + grapnelSurfaceDirection * (GRAPNEL_RANGE + 1),
            null, null, false
        )
        grapnelSurfaceDistance = distance(pullAimEyePosition, grapnelSurfaceHit)
        if grapnelSurfaceDistance < GRAPNEL_SURFACE_MIN_RANGE or grapnelSurfaceDistance > GRAPNEL_RANGE:
            return
        # Place the anchor just short of the geometry.
        eventPlayer.enhancementGrapnelSurface = grapnelSurfaceHit - 0.2 * grapnelSurfaceDirection

    eventPlayer.enhancementGrapnelReadyAt = getTotalTimeElapsed() + GRAPNEL_COOLDOWN
    # Both beam endpoints read the player-owned anchors across waits.
    createBeam(getPlayers(Team.1), Beam.GRAPPLE, playerBodyCenter(eventPlayer), grapnelAnchorPosition(eventPlayer, eventPlayer.enhancementGrapnelTarget), Color.WHITE, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    eventPlayer.enhancementGrapnelLaunchHero = eventPlayer.getHero()
    eventPlayer.enhancementAttackBeamEntity = getLastCreatedEntity()
    playEffect(getPlayers(Team.1), DynamicEffect.DEBUFF_IMPACT_SOUND, null, eventPlayer, 25)
    # Keep world/player collisions and attack inputs intact. Only an active pull
    # updates movement; every exit reaches cleanup.
    # Teams are fixed for the match, so the locked target's team cannot change.
    while (
        isGameplayActive
        and not eventPlayer.isHoldingButton(Button.JUMP)
        and getTotalTimeElapsed() < eventPlayer.enhancementGrapnelReadyAt - (GRAPNEL_COOLDOWN - GRAPNEL_TIMEOUT)
    ):
        checkGrapnelCaster()
        # The target slot remains owned by this pull across its waits.
        #!define currentGrapnelTarget tmp0
        currentGrapnelTarget = eventPlayer.enhancementGrapnelTarget
        if not grapnelCasterCanMove or (
            eventPlayer.enhancementGrapnelSurface == null
            and (not currentGrapnelTarget.isAlive() or (currentGrapnelTarget.getTeam() != Team.1 and currentGrapnelTarget.botIsTeleporting))
        ):
            break
        # These endpoints are used only in this iteration, before damage or a wait.
        #!define grapnelPullOrigin tmp1
        #!define grapnelPullAnchor tmp2
        grapnelPullOrigin = playerBodyCenter(eventPlayer)
        grapnelPullAnchor = grapnelAnchorPosition(eventPlayer, currentGrapnelTarget)
        if distance(grapnelPullOrigin, grapnelPullAnchor) <= 1.5 * eventPlayer.sizeScale + (0.5 * currentGrapnelTarget.sizeScale if currentGrapnelTarget else 0):
            # Keep the launch speed through the wave and cleanup, without a wait.
            #!define grapnelExitUpSpeed tmp3
            grapnelExitUpSpeed = GRAPNEL_JUMP_IMPULSE if eventPlayer.isHoldingButton(Button.CROUCH) else 0
            goto grapnelCleanup
        # Give the first impulse time to take effect. Check arrival before treating low speed as a stall.
        if getTotalTimeElapsed() >= eventPlayer.enhancementGrapnelReadyAt - (GRAPNEL_COOLDOWN - GRAPNEL_UPDATE_INTERVAL) and eventPlayer.getSpeed() < GRAPNEL_MIN_PULL_SPEED:
            break
        # Synchronous scratch: correct current velocity to the desired velocity,
        # with one corrective impulse per pull update. Consumed before wait.
        #!define grapnelVelocityDelta tmp0
        grapnelVelocityDelta = directionTowards(grapnelPullOrigin, grapnelPullAnchor) * GRAPNEL_SPEED - eventPlayer.getVelocity()
        applyVelocityImpulse()
        wait(GRAPNEL_UPDATE_INTERVAL, Wait.IGNORE_CONDITION)
    grapnelExitUpSpeed = 0
    grapnelCleanup:
    clearEnhancementAttackBeam()
    if isGameplayActive and eventPlayer.isAlive():
        augmentPushRingCenter = playerBodyCenter(eventPlayer)
        playAugmentPushRing()
        # The ring center is consumed. Reuse the pull scratch for wave targets.
        #!define grapnelWaveTargets tmp0
        #!define grapnelWaveTargetIndex tmp1
        #!define grapnelWaveTarget tmp2
        grapnelWaveTargets = getPlayersInRadius(eventPlayer, GRAPNEL_PUSH_RADIUS, Team.2, LosCheck.SURFACES).filter(lambda zombie: zombie.isAlive() and not zombie.botIsTeleporting and not zombie.botIsAttached)
        for grapnelWaveTargetIndex in range(len(grapnelWaveTargets)):
            grapnelWaveTarget = grapnelWaveTargets[grapnelWaveTargetIndex]
            if grapnelWaveTarget.botKnockbackScale and not grapnelWaveTarget.isMissionBoss:
                grapnelWaveTarget.applyImpulse(directionFromAngles(horizontalAngleOfDirection(grapnelWaveTarget - eventPlayer), -15), GRAPNEL_PUSH_IMPULSE * grapnelWaveTarget.botKnockbackScale, Relativity.TO_WORLD, Impulse.CANCEL_CONTRARY_MOTION)
                grapnelWaveTarget.setEnvironmentalKillCreditor(eventPlayer)
        grapnelWaveTargets.setStatusEffect(eventPlayer, Status.KNOCKED_DOWN, GRAPNEL_KNOCKDOWN_DURATION)
        damage(grapnelWaveTargets, eventPlayer, GRAPNEL_PUSH_DAMAGE)
    # Like Dash, subtract all current velocity to reach the desired velocity in one impulse.
    # Preserve movement after a hero swap, native crowd control, or attachment.
    checkGrapnelCaster()
    if grapnelCasterCanMove:
        grapnelVelocityDelta = vect(0, grapnelExitUpSpeed, 0) - eventPlayer.getVelocity()
        applyVelocityImpulse()
    eventPlayer.enhancementGrapnelTarget = null
    eventPlayer.enhancementGrapnelSurface = null
    eventPlayer.enhancementGrapnelLaunchHero = null
