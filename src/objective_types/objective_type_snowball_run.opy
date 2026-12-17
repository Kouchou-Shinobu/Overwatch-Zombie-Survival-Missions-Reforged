#!mainFile "../../main.opy"

#!define SNOWBALL_RELEASE -1
#!define SNOWBALL_FORCE_DROP -2

macro canTakeSnowballFrom(owner):
    owner.snowballCarrySeconds > SNOWBALL_PROTECTED_SECONDS


# A disconnected carrier must not block pickup, even if its player rules never resume.
macro snowballAvailable(i):
    i not in stackedSnowballList and (not entityExists(snowballCarrierList[i]) or canTakeSnowballFrom(snowballCarrierList[i]))


macro snowballCenter(base, radius):
    base + Vector.UP * radius


# Synchronous result for pickup and delivery. Keep tmp0 (the ball index) intact.
#!define snowballCarryAllowed tmp1
def checkSnowballCarry():
    snowballCarryAllowed = (
        eventPlayer.carriedSnowballSlot != SNOWBALL_FORCE_DROP
        and not (survivorMovementBlocked or eventPlayer.hasStatus(Status.HACKED) or eventPlayer.isAfk)
        and eventPlayer.isAlive() and eventPlayer.hasSpawned() and isGameplayActive
    )


macro insideSnowmanRing():
    distance(eventPlayer, snowmanSite) <= objectiveRad


# In player space +Z is forward. The near side stays one scaled body radius
# ahead of the feet, independent of the ball radius and vertical aim.
macro rollingSnowballBase(owner, radius):
    worldVector(vect(0, 0, radius + 0.4 * owner.sizeScale), owner, Transform.ROTATION_AND_TRANSLATION)


rule "SNOWBALL RUN: BUILD SITE AND SNOWBALLS":
    @Condition incompleteObjectiveType == ObjectiveType.SNOWBALL_RUN
    @Condition len(snowballBaseList) == 3

    # Placement has released the grid pool. Cache the floor point for this objective.
    snowmanSite = currentObjectivePosition + Vector.DOWN
    createEffect(getPlayers(Team.1), Effect.RING, Color.WHITE, snowmanSite, objectiveRad, EffectReeval.VISIBILITY)
    objectiveEntityIdList.append(getLastCreatedEntity())
    createIcon(getPlayers(Team.1), currentObjectivePosition + Vector.UP, Icon.ARROW_DOWN, IconReeval.VISIBILITY, Color.WHITE)
    objectiveEntityIdList.append(getLastCreatedEntity())
    hudText(
        getPlayers(Team.1),
        f"Freeze waves | {snowmanWavesRemaining}s" if snowmanWaveCenter else f"Snowball Run | {len(stackedSnowballList)}/3",
        f"Objectives remaining: {objectivesRemaining}",
        [] if snowmanWaveCenter else f"[{inputBindingString(Button.INTERACT)}] {'Drop | Enter ring to auto-stack' if localPlayer.carriedSnowballSlot else 'Pick up loose or red snowballs'}",
        HudPosition.TOP, 1, Color.WHITE, Color.WHITE, Color.WHITE, HudReeval.VISIBILITY_AND_STRING
    )
    objectiveEntityIdList.append(getLastCreatedText())

    # Capture only the index. Position, ownership and radius stay live for all three effects.
    #!define snowballVisualIndex tmp0
    #!define snowballVisualSlot evalOnce(snowballVisualIndex)
    #!define snowballOwner snowballCarrierList[snowballVisualSlot]
    #!define snowballRadius snowballRadiusList[snowballVisualSlot]
    #!define snowballVisualBase snowballBaseList[snowballVisualSlot]
    for snowballVisualIndex in range(3):
        createEffect(
            getPlayers(Team.1), Effect.SPHERE, Color.RED if canTakeSnowballFrom(snowballOwner) else Color.WHITE,
            snowballCenter(snowballVisualBase, snowballRadius),
            snowballRadius, EffectReeval.VISIBILITY_POSITION_RADIUS_AND_COLOR
        )
        objectiveEntityIdList.append(getLastCreatedEntity())
        createIcon(
            getPlayers(Team.1) if snowballVisualSlot not in stackedSnowballList else [],
            snowballVisualBase + Vector.UP * (2 * snowballRadius + 0.5),
            Icon.ASTERISK, IconReeval.VISIBILITY_POSITION_AND_COLOR,
            AUGMENT_COLORS[Augment.HIGHRISE] if entityExists(snowballOwner) else Color.WHITE
        )
        objectiveEntityIdList.append(getLastCreatedEntity())
        createObjectivePointDistance()

    # The loop leaves tmp0 at 3, the ring's slot. Only slots 0..2 can be stacked.
    snowballBaseList.append(snowmanSite)
    createObjectivePointDistance()


rule "SNOWBALL RUN: INTERACT":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isHoldingButton(Button.INTERACT) == true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.isDummy() == false

    # Check the objective on a fresh press. A held key must not trigger at a phase change.
    if incompleteObjectiveType != ObjectiveType.SNOWBALL_RUN or not isGameplayActive:
        return

    # Releasing a snowball leaves the independent item interaction on the same press intact.
    if eventPlayer.carriedSnowballSlot:
        # A forced drop (-2) takes precedence over manual release (-1).
        eventPlayer.carriedSnowballSlot = min(eventPlayer.carriedSnowballSlot, SNOWBALL_RELEASE)
        return
    # Hero abilities and Cloaking Device share the same invisibility counter.
    if len(snowballBaseList) == 4 and not (
        eventPlayer.invisibilityCount
        or (eventPlayer.enhancementId == Enhancement.WRESTLER and eventPlayer.enhancementCarryState)
    ):
        # Replace the owner synchronously. Each press checks the current carrier's own time.
        #!define pickupSnowballIndex tmp0
        # Keep the base through the sound. Distance, radius and center are consumed before checkSnowballCarry.
        #!define pickupBaseDistance tmp1
        #!define pickupSnowballBase tmp2
        #!define pickupSnowballRadius tmp3
        #!define pickupSnowballCenter tmp3
        for pickupSnowballIndex in range(3):
            if snowballAvailable(pickupSnowballIndex):
                pickupSnowballBase = snowballBaseList[pickupSnowballIndex]
                pickupBaseDistance = distance(eventPlayer, pickupSnowballBase)
                if pickupBaseDistance > 2:
                    pickupSnowballRadius = snowballRadiusList[pickupSnowballIndex]
                    if pickupBaseDistance > pickupSnowballRadius + 1.5:
                        continue
                    # The center replaces the radius in tmp3 only for a reachable, aimed pickup.
                    pickupSnowballCenter = snowballCenter(pickupSnowballBase, pickupSnowballRadius)
                    if not isAimingAtPickup(eventPlayer, pickupSnowballCenter):
                        continue
                checkSnowballCarry()
                if not snowballCarryAllowed or eventPlayer.isUsingUltimate():
                    return
                snowballCarrierList[pickupSnowballIndex] = eventPlayer
                eventPlayer.carriedSnowballSlot = pickupSnowballIndex + 1
                # Count stops too. Only the strict threshold matters, so cap just beyond it.
                chaseAtRate(eventPlayer.snowballCarrySeconds, SNOWBALL_PROTECTED_SECONDS + 1, 1, ChaseRateReeval.NONE)
                eventPlayer.movementSpeedScale *= SNOWBALL_SPEED_SCALE
                applyScaledMoveSpeed()
                playEffect(getPlayers(Team.1), DynamicEffect.BUFF_IMPACT_SOUND, null, pickupSnowballBase, 100)
                # Disabling the ultimate itself clears charge. Lock only its input during carry.
                eventPlayer.disallowButton(Button.ULTIMATE)
                if eventPlayer.getHero() == Hero.JETPACK_CAT:
                    eventPlayer.setSecondaryFireEnabled(false)
                setSurvivorAbilitiesAndMelee(false)
                return


rule "SNOWBALL RUN: AIRBORNE CHECK":
    @Event eachPlayer
    @Team 1
    @Condition incompleteObjectiveType == ObjectiveType.SNOWBALL_RUN
    @Condition eventPlayer.carriedSnowballSlot > 0

    # Three consecutive carrier heights above 1 m trigger a drop after 1-1.5 s.
    for eventPlayer.snowballAirSamples in range(3):
        wait(0.5, Wait.ABORT_WHEN_FALSE)
        if not ruleCondition:
            return
        if eventPlayer.getAltitude() <= 1:
            # The loop increments before the next sample.
            eventPlayer.snowballAirSamples = -1
    eventPlayer.carriedSnowballSlot = SNOWBALL_FORCE_DROP


rule "SNOWBALL RUN: ROLL":
    @Event eachPlayer
    @Team 1
    @Condition incompleteObjectiveType == ObjectiveType.SNOWBALL_RUN
    @Condition eventPlayer.carriedSnowballSlot > 0
    @Condition snowballRadiusList[eventPlayer.carriedSnowballSlot - 1] < SNOWBALL_MAX_RADIUS
    @Condition eventPlayer.getHorizontalSpeed() > 0

    wait(0.5, Wait.ABORT_WHEN_FALSE)
    # A release or takeover can coincide with growth. Recheck ownership after the wait.
    if not ruleCondition:
        return
    #!define rollingSnowballIndex tmp0
    rollingSnowballIndex = snowballCarrierList.index(eventPlayer)
    if rollingSnowballIndex < 0:
        return
    snowballRadiusList[rollingSnowballIndex] += min(0.025, SNOWBALL_MAX_RADIUS - snowballRadiusList[rollingSnowballIndex])
    if ruleCondition:
        loop()


# Carry, delivery and disconnect share tmp0. Refresh it after every wait and keep it through the release sound.
#!define releasedSnowballIndex tmp0
#!define releasedSnowballBase snowballBaseList[releasedSnowballIndex]

def finishSnowballRelease():
    snowballCarrierList[releasedSnowballIndex] = null
    # Keep stacked layers at their calculated heights. A walkable point is its own nearest point.
    if releasedSnowballIndex in stackedSnowballList:
        playEffect(getPlayers(Team.1), DynamicEffect.BUFF_EXPLOSION_SOUND, null, releasedSnowballBase, 100)
    else:
        # Stop at walls. Without a player model, recheck the last saved base instead.
        releasedSnowballBase = nearestWalkablePosition(
            raycastHitPosition(
                eventPlayer.getEyePosition(), releasedSnowballBase, null, null, false
            ) if eventPlayer.hasSpawned() else releasedSnowballBase
        )
        playEffect(getPlayers(Team.1), DynamicEffect.DEBUFF_IMPACT_SOUND, null, releasedSnowballBase, 100)


macro dropSnowmanRewards():
    # The layer loop and release sound have finished. All four slots are free until the next call.
    # Count human survivors including downed players, never Rescue NPCs or zombie bots.
    #!define snowmanRewardDistance tmp0
    #!define snowmanRewardCount tmp1
    #!define snowmanRewardBearing tmp2
    #!define snowmanRewardIndex tmp3
    snowmanRewardCount = len(getPlayers(Team.1).filter(lambda player: not player.isDummy())) + 1
    snowmanRewardDistance = max(snowballRadiusList[stackedSnowballList[0]] + 1, max(2, snowmanRewardCount * 0.5))
    snowmanRewardBearing = horizontalAngleOfDirection(directionTowards(snowmanSite, eventPlayer)) - 75
    # Center one item in each sector of a 150-degree arc, including the two solo rewards.
    for snowmanRewardIndex in range(snowmanRewardCount):
        supplyPowerUpIdList.append(random.randint(PowerUpItem.EXTRA_HERO, len(powerUpNameListConst) - 1))
        supplyPowerUpPositionList.append(nearestWalkablePosition(
            snowmanSite + directionFromAngles(snowmanRewardBearing + 150 * (snowmanRewardIndex + 0.5) / snowmanRewardCount, 0)
            * snowmanRewardDistance
        ) + offsetUpQuarterConst)


macro stackSnowball():
    # Sort only installed indices. Carriers, effects and the release sound keep their original slots.
    stackedSnowballList = sorted(stackedSnowballList.concat(releasedSnowballIndex), lambda i: -snowballRadiusList[i])
    # Rebuild at most three bases synchronously. Keep tmp0 intact until the sound below.
    #!define snowmanLayer tmp1
    #!define layerRadiusUp tmp2
    #!define snowmanTop tmp3
    snowmanTop = snowmanSite
    for snowmanLayer in range(len(stackedSnowballList)):
        layerRadiusUp = Vector.UP * snowballRadiusList[stackedSnowballList[snowmanLayer]]
        # Each new layer is the smaller sphere. Bury 25% of its diameter at ground/neck, 30% at waist.
        snowmanTop -= (0.6 if snowmanLayer == 1 else 0.5) * layerRadiusUp
        snowballBaseList[stackedSnowballList[snowmanLayer]] = snowmanTop
        snowmanTop += 2 * layerRadiusUp


rule "SNOWBALL RUN: DROP OR STACK":
    @Event eachPlayer
    @Team 1
    @Condition incompleteObjectiveType == ObjectiveType.SNOWBALL_RUN
    @Condition eventPlayer.carriedSnowballSlot != 0

    # Resolve control before delivery, including an Interact press on the same tick.
    # Look up the slot again on every pass; a release request replaces the player's slot number.
    releasedSnowballIndex = snowballCarrierList.index(eventPlayer)
    # After a takeover the old carrier only restores their controls and speed.
    if releasedSnowballIndex >= 0:
        checkSnowballCarry()
        if snowballCarryAllowed:
            if insideSnowmanRing():
                stackSnowball()
            elif eventPlayer.carriedSnowballSlot > 0:
                # One live position for the sphere, icon and distance label.
                releasedSnowballBase = rollingSnowballBase(eventPlayer, snowballRadiusList[releasedSnowballIndex])
                wait()
                if ruleCondition:
                    loop()
                return

        # Finish placement or drop without yielding so only the last carrier awards items.
        finishSnowballRelease()
        if len(stackedSnowballList) == 3:
            dropSnowmanRewards()
    stopChasing(eventPlayer.snowballCarrySeconds)
    eventPlayer.carriedSnowballSlot = 0
    # Remove only the carry penalty, even if a speed boost expired while rolling.
    eventPlayer.movementSpeedScale /= SNOWBALL_SPEED_SCALE
    applyScaledMoveSpeed()
    eventPlayer.allowButton(Button.ULTIMATE)
    eventPlayer.setSecondaryFireEnabled(true)
    setSurvivorAbilitiesAndMelee(true)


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
    snowmanWaveCenter = snowmanSite + offsetUpHalfConst * snowballRadiusList[stackedSnowballList[0]]

    # MPJFR's Graveyard ambience follows each nearby viewer for the lifetime of the snowman.
    createEffect(
        getPlayersInRadius(evalOnce(snowmanSite), 20, Team.1, LosCheck.OFF),
        Effect.GOOD_AURA, Color.WHITE, localPlayer, 10, EffectReeval.VISIBILITY_POSITION_AND_RADIUS
    )
    objectiveEntityIdList.append(getLastCreatedEntity())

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
