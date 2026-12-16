#!mainFile "../../main.opy"

#!define SNOWBALL_RELEASE -1
#!define SNOWBALL_FORCE_DROP -2

# Keep the last walkable base while rolling. A disconnected carrier immediately
# makes the ball available there again, even if its player rules never resume.
macro snowballAvailable(i):
    i not in stackedSnowballList and not entityExists(snowballCarrierList[i])


macro snowballCarryBlocked():
    survivorMovementBlocked or eventPlayer.hasStatus(Status.HACKED) or eventPlayer.isAfk


# Mission generation adds one metre to grid points. The stack starts on the floor.
macro snowmanSite():
    currentObjectivePosition + Vector.DOWN


# In player space +Z is forward. The near side stays one scaled body radius
# ahead of the feet, independent of the ball radius and vertical aim.
macro rollingSnowballBase(owner, radius):
    worldVector(vect(0, 0, radius + 0.4 * owner.sizeScale), owner, Transform.ROTATION_AND_TRANSLATION)


rule "SNOWBALL RUN: BUILD SITE AND SNOWBALLS":
    @Condition incompleteObjectiveType == ObjectiveType.SNOWBALL_RUN
    @Condition len(snowballBaseList) == 3

    createEffect(getPlayers(Team.1), Effect.RING, Color.WHITE, snowmanSite(), objectiveRad, EffectReeval.VISIBILITY)
    objectiveEntityIdList.append(getLastCreatedEntity())
    createIcon(snowballCarrierList, currentObjectivePosition + Vector.UP, Icon.ARROW_DOWN, IconReeval.VISIBILITY, Color.WHITE)
    objectiveEntityIdList.append(getLastCreatedEntity())
    hudText(
        getPlayers(Team.1),
        f"Snowball Run | {len(stackedSnowballList)}/3" if len(stackedSnowballList) < 3 else f"Freeze waves | {snowmanWavesRemaining}s",
        f"Objectives remaining: {objectivesRemaining}",
        f"[{inputBindingString(Button.INTERACT)}] {'Stack in ring / Drop outside' if localPlayer.carriedSnowballSlot else 'Pick up a snowball'}" if len(stackedSnowballList) < 3 else [],
        HudPosition.TOP, 1, Color.WHITE, Color.WHITE, Color.WHITE, HudReeval.VISIBILITY_AND_STRING
    )
    objectiveEntityIdList.append(getLastCreatedText())

    # Capture only the index. Position, ownership and radius stay live for all three effects.
    #!define snowballVisualIndex tmp0
    #!define snowballVisualSlot evalOnce(snowballVisualIndex)
    #!define snowballOwner snowballCarrierList[snowballVisualSlot]
    #!define snowballRadius snowballRadiusList[snowballVisualSlot]
    for snowballVisualIndex in range(3):
        createEffect(
            getPlayers(Team.1), Effect.SPHERE, Color.WHITE,
            (rollingSnowballBase(snowballOwner, snowballRadius) if entityExists(snowballOwner) else snowballBaseList[snowballVisualSlot]) + Vector.UP * snowballRadius,
            snowballRadius, EffectReeval.VISIBILITY_POSITION_AND_RADIUS
        )
        objectiveEntityIdList.append(getLastCreatedEntity())
        createIcon(
            getPlayers(Team.1) if snowballAvailable(snowballVisualSlot) else [],
            snowballBaseList[snowballVisualSlot] + Vector.UP * (2 * snowballRadius + 0.5),
            Icon.ASTERISK, IconReeval.VISIBILITY_AND_POSITION, Color.WHITE
        )
        objectiveEntityIdList.append(getLastCreatedEntity())


macro interactWithSnowball():
    # Consume this press before Wrestler, supply or inventory actions. Keep ownership
    # until the release rule resolves simultaneous control and placement requests.
    if eventPlayer.carriedSnowballSlot:
        # A forced drop (-2) takes precedence over manual release (-1).
        eventPlayer.carriedSnowballSlot = min(eventPlayer.carriedSnowballSlot, SNOWBALL_RELEASE)
        return
    # Leave Interact available for other actions while cloaked or holding a zombie.
    if len(snowballBaseList) == 3 and not (
        eventPlayer.powerUpCloakEndsAt
        or (eventPlayer.enhancementId == Enhancement.WRESTLER and eventPlayer.enhancementCarryState)
    ):
        # Synchronous first claim wins, including two players pressing on the same frame.
        #!define pickupSnowballIndex tmp0
        for pickupSnowballIndex in range(3):
            if snowballAvailable(pickupSnowballIndex) and distance(eventPlayer, snowballBaseList[pickupSnowballIndex]) <= 2:
                if snowballCarryBlocked() or eventPlayer.isUsingUltimate() or not eventPlayer.hasSpawned():
                    return
                snowballCarrierList[pickupSnowballIndex] = eventPlayer
                eventPlayer.carriedSnowballSlot = pickupSnowballIndex + 1
                eventPlayer.movementSpeedScale *= SNOWBALL_SPEED_SCALE
                applyScaledMoveSpeed()
                playObjectiveInteractionSound(snowballBaseList[pickupSnowballIndex])
                enableDisableAbilities()
                return


rule "SNOWBALL RUN: ROLL":
    @Event eachPlayer
    @Team 1
    @Condition incompleteObjectiveType == ObjectiveType.SNOWBALL_RUN
    @Condition eventPlayer.carriedSnowballSlot > 0
    @Condition snowballRadiusList[eventPlayer.carriedSnowballSlot - 1] < SNOWBALL_MAX_RADIUS
    @Condition eventPlayer.getHorizontalSpeed() > 0

    wait(0.5, Wait.ABORT_WHEN_FALSE)
    # The slot can change between pickups. Only read it after the uninterrupted wait.
    #!define rollingSnowballIndex tmp0
    rollingSnowballIndex = eventPlayer.carriedSnowballSlot - 1
    snowballRadiusList[rollingSnowballIndex] = min(SNOWBALL_MAX_RADIUS, snowballRadiusList[rollingSnowballIndex] + 0.025)
    if ruleCondition:
        loop()


# Both release paths use tmp0 synchronously through the sound, without waits.
#!define releasedSnowballIndex tmp0
#!define releasedSnowballBase snowballBaseList[releasedSnowballIndex]

def finishSnowballRelease():
    # Keep stacked layers at their calculated heights. A walkable point is its own nearest point.
    if releasedSnowballIndex not in stackedSnowballList:
        # Stop at walls. Without a player model, recheck the last saved base instead.
        releasedSnowballBase = nearestWalkablePosition(
            raycastHitPosition(
                eventPlayer.getEyePosition(), rollingSnowballBase(eventPlayer, snowballRadiusList[releasedSnowballIndex]), null, null, false
            ) if eventPlayer.hasSpawned() else releasedSnowballBase
        )
    snowballCarrierList[releasedSnowballIndex] = null
    playObjectiveInteractionSound(releasedSnowballBase)


macro dropSnowmanRewards():
    # The layer loop and release sound have finished. All four slots are free until the next call.
    # Count human survivors including downed players, never Rescue NPCs or zombie bots.
    #!define snowmanRewardDistance tmp0
    #!define snowmanRewardCount tmp1
    #!define snowmanRewardBearing tmp2
    #!define snowmanRewardIndex tmp3
    snowmanRewardCount = max(2, len(getPlayers(Team.1).filter(lambda player: not player.isDummy())))
    snowmanRewardDistance = max(snowballRadiusList[stackedSnowballList[0]] + 1, max(2, snowmanRewardCount * 0.5))
    snowmanRewardBearing = horizontalAngleOfDirection(directionTowards(snowmanSite(), eventPlayer)) - 75
    # Center one item in each sector of a 150-degree arc, including the two solo rewards.
    for snowmanRewardIndex in range(snowmanRewardCount):
        supplyPowerUpIdList.append(random.randint(PowerUpItem.EXTRA_HERO, len(powerUpNameListConst) - 1))
        supplyPowerUpPositionList.append(nearestWalkablePosition(
            snowmanSite() + directionFromAngles(snowmanRewardBearing + 150 * (snowmanRewardIndex + 0.5) / snowmanRewardCount, 0)
            * snowmanRewardDistance
        ) + offsetUpQuarterConst)


rule "SNOWBALL RUN: DROP OR STACK":
    @Event eachPlayer
    @Team 1
    @Condition incompleteObjectiveType == ObjectiveType.SNOWBALL_RUN
    @Condition eventPlayer.carriedSnowballSlot != 0
    @Condition (eventPlayer.carriedSnowballSlot < 0 or snowballCarryBlocked() or eventPlayer.isDead() or not eventPlayer.hasSpawned() or not isGameplayActive) == true

    # Commit the whole release before another player can change the stack height.
    releasedSnowballIndex = snowballCarrierList.index(eventPlayer)
    if (
        eventPlayer.carriedSnowballSlot == SNOWBALL_RELEASE
        and not snowballCarryBlocked()
        and eventPlayer.isAlive()
        and distance(eventPlayer, snowmanSite()) <= objectiveRad
    ):
        # Sort only installed indices. Carriers, effects and the release sound keep their original slots.
        stackedSnowballList = sorted(stackedSnowballList.concat(releasedSnowballIndex), lambda i: -snowballRadiusList[i])
        # Rebuild at most three bases synchronously. Keep tmp0 intact until the sound below.
        #!define snowmanLayer tmp1
        #!define layerRadiusUp tmp2
        #!define snowmanTop tmp3
        snowmanTop = snowmanSite()
        for snowmanLayer in range(len(stackedSnowballList)):
            layerRadiusUp = Vector.UP * snowballRadiusList[stackedSnowballList[snowmanLayer]]
            # Each new layer is the smaller sphere. Bury 25% of its diameter at ground/neck, 30% at waist.
            snowmanTop -= (0.6 if snowmanLayer == 1 else 0.5) * layerRadiusUp
            snowballBaseList[stackedSnowballList[snowmanLayer]] = snowmanTop
            snowmanTop += 2 * layerRadiusUp
    finishSnowballRelease()
    # Only the last carrier can reach this point with a complete stack.
    if len(stackedSnowballList) == 3:
        dropSnowmanRewards()
    eventPlayer.carriedSnowballSlot = 0
    # Remove only the carry penalty, even if a speed boost expired while rolling.
    eventPlayer.movementSpeedScale /= SNOWBALL_SPEED_SCALE
    applyScaledMoveSpeed()
    enableDisableAbilities()


rule "SNOWBALL RUN: CARRIER LEFT":
    @Event playerLeft
    @Team 1

    # The ongoing player rule may never run again. Resolve ownership before the handle expires.
    if incompleteObjectiveType == ObjectiveType.SNOWBALL_RUN and eventPlayer.carriedSnowballSlot:
        releasedSnowballIndex = snowballCarrierList.index(eventPlayer)
        if releasedSnowballIndex >= 0:
            finishSnowballRelease()


rule "SNOWBALL RUN: FREEZE WAVES":
    @Condition incompleteObjectiveType == ObjectiveType.SNOWBALL_RUN
    @Condition len(stackedSnowballList) == 3
    @Condition isGameplayActive == true

    objectiveDescription = "The snowman freezes zombies in sight"
    # The final bottom sphere has a quarter of its diameter underground.
    snowmanWaveCenter = snowmanSite() + offsetUpHalfConst * snowballRadiusList[stackedSnowballList[0]]

    # Bobby's arms start one third of a torso radius above its center. Scale both
    # endpoints from his 0.3 m torso. Only visibility reevaluates after this setup.
    #!define torsoRadius tmp0
    #!define snowmanShoulders tmp1
    #!define snowmanArmSide tmp2
    torsoRadius = snowballRadiusList[stackedSnowballList[1]]
    snowmanShoulders = snowballBaseList[stackedSnowballList[1]] + Vector.UP * ((4 / 3) * torsoRadius)
    for snowmanArmSide in range(1, -2, -2):
        createBeam(
            getPlayers(Team.1), Beam.GRAPPLE, snowmanShoulders,
            snowmanShoulders + vect(0, 1 - 2.5 * sinDeg(20), snowmanArmSide * (2.5 * cosDeg(20))) * torsoRadius,
            Color.WHITE, EffectReeval.VISIBILITY
        )
        objectiveEntityIdList.append(getLastCreatedEntity())

    for snowmanWavesRemaining in range(SATELLITE_FIRE_SECONDS, 0, -1):
        playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.WHITE, snowmanWaveCenter, 50)
        playObjectiveInteractionSound(snowmanWaveCenter)
        getLivingPlayers(Team.2).filter(lambda zombie: isInLoS(snowmanWaveCenter, zombie)).setStatusEffect(null, Status.FROZEN, 1.5)
        wait(1, Wait.ABORT_WHEN_FALSE)
    markObjectiveComplete()
