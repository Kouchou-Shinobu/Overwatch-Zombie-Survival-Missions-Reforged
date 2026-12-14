#!mainFile "../../main.opy"


def deploySentryTurret():
    @Name "deploySentryTurret"

    # Both the Engineer and the item move the same turret and refresh its expiry.
    eventPlayer.powerUpTurretPosition = (eventPlayer.getPosition() if eventPlayer.isOnGround() else nearestWalkablePosition(eventPlayer.getPosition())) + Vector.UP
    eventPlayer.powerUpTurretDirection = null
    eventPlayer.powerUpTurretEndsAt = getTotalTimeElapsed() + 30
    playEffect(getPlayers(Team.1), DynamicEffect.GOOD_EXPLOSION, Color.ORANGE, eventPlayer.powerUpTurretPosition, 5)
    playEffect(getPlayers(Team.1), DynamicEffect.DEBUFF_IMPACT_SOUND, null, eventPlayer.powerUpTurretPosition, 50)
    startRule(sentryTurret, StartRuleBehavior.NOOP)


def sentryTurret():
    @Name "sentryTurret (50-59)"

    createEffect(getPlayers(Team.1), Effect.SPHERE, Color.ORANGE, eventPlayer.powerUpTurretPosition, 0.15, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.SENTRY_TURRET_BODY] = getLastCreatedEntity()
    # turretLegVisualIndex: turret-leg index, to space three beams 120 degrees apart and store their effect IDs.
    #!define turretLegVisualIndex tmp0
    for turretLegVisualIndex in range(3):
        createBeam(getPlayers(Team.1), Beam.GRAPPLE, eventPlayer.powerUpTurretPosition, eventPlayer.powerUpTurretPosition + directionFromAngles(evalOnce(turretLegVisualIndex) * 120, 60) * 1.5, Color.WHITE, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.SENTRY_TURRET_LEG_1 + turretLegVisualIndex] = getLastCreatedEntity()
    createBeam(getPlayers(Team.1), Beam.GRAPPLE, eventPlayer.powerUpTurretPosition, eventPlayer.powerUpTurretPosition + ((eventPlayer.powerUpTurretDirection if eventPlayer.powerUpTurretDirection != null else eventPlayer.getFacingDirection()) * 0.5), Color.WHITE, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.SENTRY_TURRET_BARREL] = getLastCreatedEntity()
    powerUpTimerHudIndex = PowerUpTimerHud.SENTRY_TURRET
    createTimedPowerUpHud()
    eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.SENTRY_TURRET_HUD] = getLastCreatedText()
    while getTotalTimeElapsed() < eventPlayer.powerUpTurretEndsAt:
        # One visible-target snapshot per shot check, consumed before tmp0 becomes the impact.
        # Keep teleporting targets in the aim list; only the firing gate excludes them.
        #!define turretVisibleTargets tmp0
        turretVisibleTargets = getLivingPlayers(Team.2).filter(lambda player: isInLoS(eventPlayer.powerUpTurretPosition, player))
        if turretVisibleTargets.any(lambda player: not player.botIsTeleporting):
            # Keep the first visible target on a tie, including teleporting targets.
            #!define turretTargetAngles tmp1
            turretTargetAngles = turretVisibleTargets.map(lambda target: angleBetweenVectors(eventPlayer.getFacingDirection(), directionTowards(eventPlayer.getEyePosition(), target.getEyePosition())))
            eventPlayer.powerUpTurretDirection = directionTowards(eventPlayer.powerUpTurretPosition, turretVisibleTargets[turretTargetAngles.index(sorted(turretTargetAngles)[0])].getPosition() + Vector.UP)
            # Both rays use the same player lists. The effects and rays consume this scratch before damage or waits.
            #!define turretRayTargets tmp1
            #!define turretRayIgnoredPlayers tmp2
            turretRayTargets = getLivingPlayers(getOppositeTeam(eventPlayer.getTeam()))
            turretRayIgnoredPlayers = getPlayers(eventPlayer.getTeam())
            # turretShotImpactPosition: turret shot's impact position with random spread, to place its explosion and damage ray.
            #!define turretShotImpactPosition tmp0
            turretShotImpactPosition = raycastHitPosition(eventPlayer.powerUpTurretPosition, eventPlayer.powerUpTurretPosition + ((directionFromAngles(random.uniform(-1, 1) + horizontalAngleOfDirection(eventPlayer.powerUpTurretDirection), random.uniform(-1, 1) + verticalAngleOfDirection(eventPlayer.powerUpTurretDirection))) * 100), turretRayTargets, turretRayIgnoredPlayers, true)
            #!define turretMuzzlePosition tmp3
            turretMuzzlePosition = eventPlayer.powerUpTurretPosition + eventPlayer.powerUpTurretDirection * 0.5
            playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION_SOUND, null, turretMuzzlePosition, 25)
            playEffect(getPlayers(Team.1), DynamicEffect.BAD_EXPLOSION, Color.ORANGE, turretMuzzlePosition, 0.1)
            playEffect(getPlayers(Team.1), DynamicEffect.BAD_EXPLOSION, Color.ORANGE, turretShotImpactPosition, 0.1)
            # The impact position has no live reevaluation readers. Reuse tmp0 for
            # the hit player after the raycast consumes it; freeze and damage finish
            # before the wait, with no nested calls or asynchronous scratch reads.
            #!define turretShotVictim tmp0
            turretShotVictim = raycastHitPlayer(eventPlayer.powerUpTurretPosition, eventPlayer.powerUpTurretPosition + directionTowards(eventPlayer.powerUpTurretPosition, turretShotImpactPosition) * 100, turretRayTargets, turretRayIgnoredPlayers, true)
            # Bobby the Snowman (QZD5F): one of 21 rolls freezes for 2 seconds before damage.
            if eventPlayer.enhancementId == Enhancement.ENGINEER and random.randint(0, 20) == 0:
                turretShotVictim.setStatusEffect(eventPlayer, Status.FROZEN, 2)
            damage(turretShotVictim, eventPlayer, 20)
        elif eventPlayer.powerUpTurretDirection != null:
            eventPlayer.powerUpTurretDirection = null
        waitEighthSecond()
    destroyEffect(eventPlayer.powerUpEntityIdList.slice(PowerUpEntitySlot.SENTRY_TURRET_BODY, PowerUpEntitySlot.SENTRY_TURRET_BARREL - PowerUpEntitySlot.SENTRY_TURRET_BODY + 1))
    destroyHudText(eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.SENTRY_TURRET_HUD])
    eventPlayer.powerUpTurretPosition = 0
