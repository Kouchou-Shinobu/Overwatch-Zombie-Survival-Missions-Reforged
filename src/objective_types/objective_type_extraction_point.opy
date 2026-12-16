#!mainFile "../../main.opy"

subroutine nukeMap
subroutine waitForExtractionSpeedup
subroutine startExtractionAscent

#!define DEFEAT_CONFIRMATION_DELAY 0.25


rule "PLAYERS IN EXTRACTION POINT CONTROL":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.hasSpawned() == true
    @Condition incompleteObjectiveType == ObjectiveType.SHOWDOWN
    @Condition not objectivesRemaining
    @Condition currentObjectivePosition.y - eventPlayer.getEyePosition().y < 2
    @Condition magnitude((currentObjectivePosition - eventPlayer.getPosition()) * horizontalMaskConst) < objectiveRad
    
    if not eventPlayer in objectivePlayerList:
        objectivePlayerList.append(eventPlayer)
    extractionSpeedUp += 0.2 / len(playerTargetList)
    waitHalfSecond()
    if ruleCondition:
        loop()
    if isGameplayActive:
        objectivePlayerList.remove(eventPlayer)


rule "EXTRACTION ZONE INFECTION INCREASE":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.isAlive() == true
    @Condition not objectivesRemaining
    @Condition extractionZoneRad < 200
    @Condition distance(currentObjectivePosition, eventPlayer) > extractionZoneRad
    @Condition eventPlayer in objectivePlayerList == false
    
    wait(1, Wait.ABORT_WHEN_FALSE)
    if not eventPlayer.extraHeroEndsAt:
        eventPlayer.infectionLevel++
        if eventPlayer.infectionLevel >= 1:
            eventPlayer.isInfected = true
    #Kick players out of the spawn room if dome is closing in.
    while eventPlayer.isInSpawnRoom():
        eventPlayer.teleport(nearestWalkablePosition(eventPlayer.getPosition() + directionTowards(eventPlayer, currentObjectivePosition) * 10))
        waitEighthSecond()
    loop()


# Animate successful extraction: lift survivors, gather them in a circle above the
# extraction point, then fly them away toward extractionFlightDestination. Changes to extractionFlightSpeed
# in WIN/LOSS CONDITIONS synchronize the movement phases.
rule "PLAYER EXTRACTION CONTROL":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer in evacSurvivorList == true
    
    eventPlayer.extractionFlightPosition = eventPlayer.getPosition()
    startExtractionAscent()
    eventPlayer.startForcingPosition(eventPlayer.extractionFlightPosition)
    waitForExtractionSpeedup()
    chaseOverTime(eventPlayer.extractionFlightPosition, currentObjectivePosition + 50 * Vector.UP + directionFromAngles(360 / len(evacSurvivorList) * evacSurvivorList.index(eventPlayer), 0) * 3, 5)
    waitUntil(extractionFlightSpeed < 10, Math.INFINITY)
    startExtractionAscent()
    eventPlayer.extractionDestination = eventPlayer.extractionFlightPosition + directionTowards(currentObjectivePosition, extractionFlightDestination) * 700
    waitForExtractionSpeedup()
    chaseAtRate(eventPlayer.extractionFlightPosition, eventPlayer.extractionDestination, extractionFlightSpeed)


macro hasExtractionSurvivors():
    # Both lists are initialized arrays before gameplay; Workshop treats empty arrays as false.
    playerTargetList and objectivePlayerList


rule "WIN/LOSS CONDITIONS":
    @Condition isObjectiveComplete == false
    @Condition isGameplayActive == true
    @Condition (not objectivesRemaining and (len(objectivePlayerList) == (len(getPlayers(Team.1).filter(lambda player: player.hasSpawned() and player.rescueTimeRemaining > 0 and not player.isAfk)))) or (not playerTargetList or extractionZoneRad <= 0)) == true
    # Give the opening revive sweep time to restore targets after a team wipe.
    @Condition (getTotalTimeElapsed() >= matchStartReviveEndsAt or hasExtractionSurvivors()) == true
    
    if not playerTargetList and getPlayersOnHero(Hero.ANRAN, Team.1).any(lambda player: player.getUltCharge() == 100):
        wait(5.5, Wait.ABORT_WHEN_FALSE)
    wait(DEFEAT_CONFIRMATION_DELAY, Wait.ABORT_WHEN_FALSE)
    isGameplayActive = false
    # Hide both teams' nameplates for the same viewers as the finale HUD.
    #!define finaleViewers tmp0
    finaleViewers = getPlayers(Team.1)
    enableAnnouncer()
    getAllPlayers().disableNameplatesFor(finaleViewers)
    finaleViewers.disableGamemodeHud()
    finaleViewers.disableKillFeed()
    finaleViewers.disableHeroHud()
    getAllPlayers().startForcingOutlineFor(getPlayers(Team.1), false, Color.WHITE)
    destroyAllEffects()
    destroyAllIcons()
    destroyAllInWorldTexts()
    destroyAllProgressBarHuds()
    destroyAllProgressBarInWorldTexts()
    destroyAllHudTexts()
    bigMessage(finaleViewers.filter(lambda player: playerTargetList > 0 and not player in objectivePlayerList), "You were left behind!")
    getPlayers(Team.1).setStatusEffect(null, Status.ROOTED, Math.INFINITY)
    getPlayers(Team.1).setStatusEffect(null, Status.PHASED_OUT, Math.INFINITY)
    # Assign the winning team after each branch's final wait and consume it synchronously.
    #!define extractionWinningTeam tmp0
    if not hasExtractionSurvivors():
        getPlayers(Team.1).teleport(500 * Vector.UP)
        getAllPlayers().setInvisibility(Invis.ALL)
        waitQuarterSecond()
        getPlayers(Team.1).resurrect()
        getPlayers(Team.1).startCamera(mapGridList + ((directionFromAngles(localPlayer.getHorizontalFacingAngle() * -2 + getTotalTimeElapsed() * -7.5, -30)) * 200), mapGridList, 10)
        startRule(nukeMap, StartRuleBehavior.NOOP)
        wait(8)
        extractionWinningTeam = Team.2
    else:
        getPlayers(Team.1).filter(lambda player: player.hasSpawned() and magnitude((currentObjectivePosition - player.getPosition()) * horizontalMaskConst) < objectiveRad).resurrect()
        getPlayers(Team.1).enableKillFeed()
        wait()
        extractionFlightDestination = currentObjectivePosition + 250 * Vector.UP + directionFromAngles(random.uniform(0, 360), 0) * 500
        extractionFlightSpeed = 2
        evacSurvivorList = objectivePlayerList
        getPlayers(Team.1).exclude(evacSurvivorList).clearStatusEffect(Status.ROOTED)
        wait(1)
        extractionFlightSpeed = 10
        waitFiveSeconds()
        extractionFlightSpeed = 2
        waitTwoSeconds()
        startRule(nukeMap, StartRuleBehavior.NOOP)
        extractionFlightSpeed = 50
        wait(8)
        extractionWinningTeam = Team.1
    declareTeamVictory(extractionWinningTeam)
    setTeamScore(extractionWinningTeam, 9)
    if DEBUG_ENABLE_INSPECTOR:
        logToInspector(f"declareRoundVictory {extractionWinningTeam}")
    # Flashpoint needs all five round-victory declarations to force the victory screen.
    #!define extractionRoundVictoryIndex tmp1
    for extractionRoundVictoryIndex in range(5):
        declareRoundVictory(extractionWinningTeam)
    getPlayers(Team.1).enableHeroHud()
    getPlayers(Team.1).enableGamemodeHud()


rule "AUTO RESTART COMPLETED MATCH":
    @Condition isMatchComplete() == true
    @Condition createWorkshopSettingBool("General", "Auto Restart Match", DEFAULT_AUTO_RESTART_MATCH, 7) == true

    wait(2.5, Wait.ABORT_WHEN_FALSE)
    restartMatch()


def nukeMap():
    @Name "nukeMap"
    
    setMatchTime(60)
    unpauseMatchTime()
    # Release the countdown chase before handing its storage to the finale projectile.
    stopChasing(pregameCountdown)
    nukeProjectilePosition = mapGridList + directionFromAngles(random.randint(0, 359), random.uniform(-45, -60)) * 500
    wait()
    chaseOverTime(nukeProjectilePosition, mapGridList, 5)
    while distance(nukeProjectilePosition, mapGridList) > 1:
        playEffect(getPlayers(Team.1), DynamicEffect.GOOD_EXPLOSION, Color.SKY_BLUE, nukeProjectilePosition, 3)
        wait()
    for finaleExplosionIndex in range(400):
        kill(getPlayers(Team.1).exclude(evacSurvivorList))
        playEffect(getPlayers(Team.1), DynamicEffect.BAD_EXPLOSION, rgb(255, random.uniform(100, 255), 0), mapGridList + (directionFromAngles(random.uniform(0, 360), 0) * (random.randint(0, (finaleExplosionIndex / 20) ** 2 + 1))), (finaleExplosionIndex / 18) ** 2)
        wait()


def startExtractionAscent():
    @Name "startExtractionAscent"

    chaseAtRate(eventPlayer.extractionFlightPosition, eventPlayer.extractionFlightPosition + 200 * Vector.UP, extractionFlightSpeed)


def waitForExtractionSpeedup():
    waitUntil(extractionFlightSpeed > 2, Math.INFINITY)
