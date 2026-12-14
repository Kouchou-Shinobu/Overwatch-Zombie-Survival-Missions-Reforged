#!mainFile "../../main.opy"


macro useStunPowerUp():
    #Check if their are targets nearby and in view angle
    if getLivingPlayers(Team.2).any(lambda player: distance(eventPlayer, player) < 15 * eventPlayer.sizeScale and angleBetweenVectors(eventPlayer.getFacingDirection(), directionTowards(eventPlayer.getEyePosition(), player.getEyePosition())) < 45):
        eventPlayer.activePowerUpIds.append(PowerUpItem.STUN)
        startRule(stun, StartRuleBehavior.NOOP)
    else:
        smallMessage(eventPlayer, "Aim at a nearby target")
        return


def stun():
    @Name "stun (100-109)"

    # Reuse the origin within each live evaluation of the beam endpoint.
    createBeam(
        getPlayers(Team.1), Beam.BAD, eventPlayer.powerUpStunBeamPosition,
        [eventPlayer.powerUpStunOrigin + losOffsetConst].map(lambda origin: (
            eventPlayer.powerUpStunBeamPosition
            + directionTowards(eventPlayer.powerUpStunBeamPosition, origin) * min(3, distance(eventPlayer.powerUpStunBeamPosition, origin))
        ))[0],
        Color.SKY_BLUE, EffectReeval.VISIBILITY_POSITION_AND_RADIUS
    )
    eventPlayer.powerUpStunBeamId = getLastCreatedEntity()
    playEffect(eventPlayer, DynamicEffect.BUFF_EXPLOSION_SOUND, null, eventPlayer, 30)
    #Stun beam lead
    eventPlayer.powerUpStunBeamPosition = eventPlayer + losOffsetConst
    #Stun origin player
    eventPlayer.powerUpStunOrigin = eventPlayer
    #Stun Target
    aimSortedEyeTarget = getLivingPlayers(getOppositeTeam(eventPlayer.getTeam())).filter(lambda player: distance(eventPlayer, player) < 15 * eventPlayer.sizeScale)
    chooseAimSortedEyeTarget()
    eventPlayer.powerUpStunTarget = aimSortedEyeTarget
    chaseAtRate(eventPlayer.powerUpStunBeamPosition, eventPlayer.powerUpStunTarget + losOffsetConst, 50)
    #Number of bounces
    for eventPlayer.powerUpStunBouncesRemaining in range(50, 0, -1):
        if not eventPlayer.powerUpStunTarget:
            if eventPlayer.powerUpStunBouncesRemaining > 13 and not eventPlayer.powerUpStunOrigin.isMissionBoss:
                eventPlayer.powerUpStunOrigin.setStatusEffect(eventPlayer, Status.STUNNED, eventPlayer.powerUpStunBouncesRemaining / 8.3)
            break
        waitUntil(distance(eventPlayer.powerUpStunBeamPosition, eventPlayer.powerUpStunTarget + losOffsetConst) < 0.1, 3)
        eventPlayer.powerUpStunTarget.setStatusEffect(eventPlayer, Status.STUNNED, 0.5 if eventPlayer.powerUpStunTarget.isMissionBoss else 1.5)
        playEffect(getPlayers(Team.1), DynamicEffect.BAD_EXPLOSION, Color.WHITE, eventPlayer.powerUpStunTarget, 0.5)
        playEffect(getPlayers(Team.1), DynamicEffect.BUFF_IMPACT_SOUND, null, eventPlayer.powerUpStunTarget, 50)
        wait()
        #Previous target is new origin
        eventPlayer.powerUpStunOrigin = eventPlayer.powerUpStunTarget
        #Set next target
        eventPlayer.powerUpStunTarget = random.choice((getLivingPlayers(Team.2).filter(lambda player: distance(eventPlayer.powerUpStunOrigin, player) < 15 and not player.botIsTeleporting)).exclude(eventPlayer.powerUpStunTarget))
    stopChasing(eventPlayer.powerUpStunBeamPosition)
    destroyEffect(eventPlayer.powerUpStunBeamId)
    eventPlayer.activePowerUpIds.remove(PowerUpItem.STUN)
