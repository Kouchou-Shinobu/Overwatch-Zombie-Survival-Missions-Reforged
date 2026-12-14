#!mainFile "../../main.opy"

macro fireSatelliteMacro():
    wait(1)
    smallMessage(getPlayers(Team.1), "Connecting to satellite...")
    waitTwoSeconds()
    smallMessage(getPlayers(Team.1), "Connection established!")
    satelliteLaserPosition = currentObjectivePosition
    #Terminal connection beams
    # satelliteFiringTerminalIndex: terminal index, to connect each terminal to the satellite laser with a beam.
    #!define satelliteFiringTerminalIndex tmp0
    for satelliteFiringTerminalIndex in range(len(satelliteTerminalPositionList)):
        createBeam(getPlayers(Team.1), Beam.BAD, satelliteLaserPosition + 700 * Vector.UP, satelliteTerminalPositionList[evalOnce(satelliteFiringTerminalIndex)] + vect(0, 0, 0), objectiveColor, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        objectiveEntityIdList.append(getLastCreatedEntity())
    wait(1)
    smallMessage(getPlayers(Team.1), "Preparing to fire...")
    waitHalfSecond()
    bigMessage(getPlayers(Team.1), "Stand clear of the laser")
    #Warning icon
    createIcon(getPlayers(Team.1), satelliteLaserPosition + Vector.UP, Icon.WARNING, IconReeval.VISIBILITY_AND_POSITION, Color.SKY_BLUE)
    objectiveEntityIdList.append(getLastCreatedEntity())
    #Laser distance
    createInWorldText(getPlayers(Team.1), "Danger: {0}m".format(distance(satelliteLaserPosition, localPlayer)), satelliteLaserPosition, 1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, Color.SKY_BLUE)
    objectiveEntityIdList.append(getLastCreatedText())
    # Capture only the side of each beam. The laser position and rotation stay live.
    #!define satelliteCenterBeamSide tmp0
    for satelliteCenterBeamSide in range(1, -2, -2):
        createBeam(getPlayers(Team.1), Beam.BAD, satelliteLaserPosition + 700 * Vector.UP + directionFromAngles(getTotalTimeElapsed() * 360, 0) * evalOnce(satelliteCenterBeamSide), satelliteLaserPosition + -700 * Vector.UP + directionFromAngles(getTotalTimeElapsed() * 360, 0) * evalOnce(satelliteCenterBeamSide), Color.SKY_BLUE, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        objectiveEntityIdList.append(getLastCreatedEntity())
    #Sattellite firing light shafts
    # satelliteLaserShaftHeight: laser light-shaft height, to place six shafts at heights -35 through 65.
    #!define satelliteLaserShaftHeight tmp0
    for satelliteLaserShaftHeight in range(-35, 85, 20):
        createEffect(getPlayers(Team.1), Effect.LIGHT_SHAFT, Color.AQUA, satelliteLaserPosition + (evalOnce(satelliteLaserShaftHeight) * Vector.UP), 1, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        objectiveEntityIdList.append(getLastCreatedEntity())
    waitFiveSeconds()
    smallMessage(getPlayers(Team.1), "Firing sequence commenced")
    #Fire satellite
    for satelliteFiringStepsRemaining in range(40, 0, -1):
        stopChasing(satelliteLaserPosition)
        satelliteLaserTarget = (sorted(getLivingPlayers(Team.2).filter(lambda player: not player.botIsTeleporting), lambda x: distance(x, satelliteLaserPosition)))[0]
        if satelliteLaserTarget:
            chaseAtRate(satelliteLaserPosition, satelliteLaserTarget.getPosition(), 7.5 if getLivingPlayers(Team.2).any(lambda player: not player.botIsTeleporting) else 0)
        waitHalfSecond()
        # The laser can hit airborne players on either team. Only Team 1 sees the impact.
        #!define satelliteLaserPlayers tmp1
        satelliteLaserPlayers = getAllPlayers()
        # satelliteLaserImpactPosition: laser impact position on the ground, shared by explosion visuals and both damage checks.
        #!define satelliteLaserImpactPosition tmp0
        satelliteLaserImpactPosition = raycastHitPosition(satelliteLaserPosition + 2 * Vector.UP, satelliteLaserPosition + offsetDownHundredConst, satelliteLaserPlayers, satelliteLaserPlayers.filter(lambda player: player.isOnGround()), false) + 0.1 * Vector.UP
        playEffect(getPlayers(Team.1), DynamicEffect.BAD_EXPLOSION, Color.SKY_BLUE, satelliteLaserImpactPosition, 5)
        playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION_SOUND, null, satelliteLaserImpactPosition, 200)
        #Damage Zombies
        damage(getPlayersInRadius(satelliteLaserImpactPosition, 5, Team.2), null, 500)
        #Damage Players
        damage(getPlayersInRadius(satelliteLaserImpactPosition, 5, Team.1), null, 70)
        if satelliteFiringStepsRemaining > 5:
            #Give all bots quick respawn time
            getPlayers(Team.2).botRespawnDelay = 1
        else:
            #Give all bots a long respawn time
            delayObjectiveZombieRespawns()
    stopChasing(satelliteLaserPosition)


rule "SET UP TERMINAL POSITIONS":
    @Condition incompleteObjectiveType == ObjectiveType.SATELLITE_UPLINK
    @Condition isGameplayActive == true
    @Condition (len(satelliteTerminalProgressList) != len(satelliteTerminalPositionList) or satelliteTerminalPositionList.any(lambda x: x.x == null)) == true
    
    wait(0.016, Wait.ABORT_WHEN_FALSE)
    #!define satelliteTerminalCandidatePositionList tmp0
    satelliteTerminalCandidatePositionList = mapGridList.filter(lambda point:
        point.x != null
        and distance(point, currentObjectivePosition) > 10
        and distance(point, currentObjectivePosition) < 50
    )
    # Spacing retries cannot help if the base pool cannot fill all terminal slots.
    if len(satelliteTerminalCandidatePositionList) < len(satelliteTerminalProgressList):
        markObjectiveComplete()
        return

    if satelliteMinTerminalSpacing > 0:
        # satelliteSpacingTerminalIndex: existing terminal index, to exclude nearby candidate locations from satelliteTerminalCandidatePositionList.
        #!define satelliteSpacingTerminalIndex tmp1
        for satelliteSpacingTerminalIndex in range(len(satelliteTerminalPositionList)):
            satelliteTerminalCandidatePositionList = satelliteTerminalCandidatePositionList.filter(lambda point: (
                distance(point, satelliteTerminalPositionList[satelliteSpacingTerminalIndex]) >= satelliteMinTerminalSpacing
            ))
    else:
        # With no spacing requirement, the terminals must still occupy distinct points.
        satelliteTerminalCandidatePositionList = satelliteTerminalCandidatePositionList.exclude(satelliteTerminalPositionList)

    if satelliteTerminalCandidatePositionList:
        satelliteTerminalPositionList.append(random.choice(satelliteTerminalCandidatePositionList))
    elif satelliteMinTerminalSpacing > 0:
        del satelliteTerminalPositionList[len(satelliteTerminalPositionList) - 1]
        satelliteMinTerminalSpacing = max(0, satelliteMinTerminalSpacing - 5)
    else:
        markObjectiveComplete()
        return

    if len(satelliteTerminalPositionList) > 3:
        satelliteTerminalPositionList = []
        satelliteTerminalProgressList = [0, 0, 0]
    if ruleCondition:
        loop()


rule "PLAYERS AT TERMINALS CONTROLS":
    @Event eachPlayer
    @Team 1
    @Condition incompleteObjectiveType == ObjectiveType.SATELLITE_UPLINK
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.hasSpawned() == true
    @Condition eventPlayer.invisibilityCount != true
    @Condition satelliteTerminalPositionList.any(lambda terminal, i: (
        satelliteTerminalProgressList[i] < 100
        and distance(terminal, eventPlayer) < objectiveRad
        and terminal.x != null
    )) == true
    
    if not eventPlayer in objectivePlayerList:
        objectivePlayerList.append(eventPlayer)
    waitHalfSecond()
    if ruleCondition:
        loop()
    objectivePlayerList.remove(eventPlayer)


rule "PLAYERS REPAIR TERMINALS":
    @Condition incompleteObjectiveType == ObjectiveType.SATELLITE_UPLINK
    @Condition objectivePlayerList != []
    
    #Check each terminal
    # satelliteRepairTerminalIndex: terminal index, to update its repair progress and announce its completion.
    #!define satelliteRepairTerminalIndex tmp0
    # satelliteRepairPlayerCount: players within the current terminal's repair radius for this tick.
    #!define satelliteRepairPlayerCount tmp1
    #!define satelliteRepairTerminalPosition tmp2
    for satelliteRepairTerminalIndex in range(len(satelliteTerminalPositionList)):
        if satelliteTerminalProgressList[satelliteRepairTerminalIndex] < 100:
            satelliteRepairTerminalPosition = satelliteTerminalPositionList[satelliteRepairTerminalIndex]
            satelliteRepairPlayerCount = len(objectivePlayerList.filter(lambda x: distance(satelliteRepairTerminalPosition, x) < objectiveRad))
            if satelliteRepairPlayerCount:
                if satelliteRepairPlayerCount > 1:
                    #2 or more players on the terminal
                    satelliteTerminalProgressList[satelliteRepairTerminalIndex] += 0.4 * SATELLITE_REPAIR_SPEED_MULTIPLIER
                #Base Repair Speed
                satelliteTerminalProgressList[satelliteRepairTerminalIndex] += 1.1 * SATELLITE_REPAIR_SPEED_MULTIPLIER
                #If terminal is repaired
                if satelliteTerminalProgressList[satelliteRepairTerminalIndex] >= 100:
                    satelliteTerminalProgressList[satelliteRepairTerminalIndex] = 100
                    bigMessage(getPlayers(Team.1), "A terminal is back online!")
                    playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, objectiveColor, satelliteRepairTerminalPosition, objectiveRad * 2)
                    playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION_SOUND, null, satelliteRepairTerminalPosition, 100)
    #All terminals repaired
    if satelliteTerminalProgressList.all(lambda x: x >= 100):
        wait(1)
        bigMessage(getPlayers(Team.1), "All terminals are back online!")
        playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION_SOUND, null, currentObjectivePosition, 200)
        fireSatelliteMacro()
        markObjectiveComplete()
    waitHalfSecond()
    if ruleCondition:
        loop()
