#!mainFile "../../main.opy"


rule "ASSIGN ZOMBIE TO BECOME EGG":
    @Condition incompleteObjectiveType == ObjectiveType.ZOMBIE_EGG
    @Condition entityExists(missionBossActor) == false
    @Condition (getLivingPlayers(Team.2).any(lambda player: not player.botIsTeleporting and not player.botTarget)) == true
    @Condition len(botHeroList.filter(lambda x: getNumberOfHeroes(x, Team.2))) < UNIQUE_HERO_SKIN_CAP - max(getNumberOfSlots(Team.1), getNumberOfPlayers(Team.1))
    
    waitQuarterSecondWhileActive()
    missionBossActor.isMissionBoss = false
    missionBossActor = random.choice(getLivingPlayers(Team.2).filter(lambda player: not player.botIsTeleporting and not player.isAttached and not player.botTarget))
    zombieEggStateList[0] = missionBossActor
    missionBossActor.isMissionBoss = true
    if ruleCondition:
        loop()


rule "BOT BECOMES ZOMBIE EGG":
    @Event eachPlayer
    @Team 2
    @Condition incompleteObjectiveType == ObjectiveType.ZOMBIE_EGG
    @Condition missionBossActor == eventPlayer
    
    eventPlayer.teleport(dummyHoldingPositionConst)
    while eventPlayer.isDead():
        eventPlayer.resurrect()
        waitUntil(eventPlayer.isAlive(), 1)
    missionBossActor.startForcingHero(Hero.WRECKING_BALL)
    botRespawnInitialization()
    eventPlayer.setMeleeEnabled(false)
    eventPlayer.startForcingName("Egg")
    eventPlayer.botIsThrottleOverridden = true
    eventPlayer.setInvisibility(Invis.ALL)
    eventPlayer.startForcingPosition(currentObjectivePosition + -2.5 * Vector.UP)
    eventPlayer.startModifyingVoicelinePitch(0.5, false)
    applyObjectiveBossBaseStats()
    applyCurrentSizeScale()
    eventPlayer.setHealth(eventPlayer.getMaxHealth())
    if isGameplayActive and incompleteObjectiveType == ObjectiveType.ZOMBIE_EGG and missionBossActor == eventPlayer:
        zombieEggHealthPercent = 100
        progressBarHud(
            getPlayers(Team.1).filter(lambda _: not isObjectiveComplete and entityExists(missionBossActor) and missionBossActor == evalOnce(eventPlayer)),
            zombieEggHealthPercent, "Zombie Egg Health",
            HudPosition.TOP, 2, Color.LIME_GREEN, Color.LIME_GREEN, ProgressHudReeval.VISIBILITY_AND_VALUES
        )
        objectiveEntityIdList.append(getLastCreatedText())
    waitUntil(eventPlayer.botIsWallCollisionEnabled == true, 5)
    eventPlayer.botIsWallCollisionEnabled = false
    eventPlayer.disableEnvironmentCollision(true)
    eventPlayer.setHealingReceived(0)
    while not isObjectiveComplete:
        # Preserve the periodic state update that restored the Egg HUD in earlier builds.
        recordBossEyeHeight()
        if not eventPlayer.isUsingAbility1() and eventPlayer.isAlive():
            pressAbility1()
        waitQuarterSecond()
        waitUntil(isObjectiveComplete or not eventPlayer.isUsingAbility1(), Math.INFINITY)


rule "UPDATE ZOMBIE EGG HEALTH HUD":
    @Condition isGameplayActive == true
    @Condition incompleteObjectiveType == ObjectiveType.ZOMBIE_EGG
    @Condition entityExists(missionBossActor) == true

    # Sample outside the HUD so its live value is a number, independent of the bot's player reference.
    zombieEggHealthPercent = missionBossActor.getNormalizedHealth() * 100
    waitQuarterSecondWhileActive()
    if ruleCondition:
        loop()


rule "BOTS TELEPORT TO THE EGG":
    @Event eachPlayer
    @Team 2
    @Condition incompleteObjectiveType == ObjectiveType.ZOMBIE_EGG
    @Condition eventPlayer.botIsInitializing != true
    @Condition eventPlayer.botIsTeleporting != true
    @Condition eventPlayer.botIsTeleportConfirmed != true
    @Condition eventPlayer.isAlive() == true
    @Condition entityExists(missionBossActor) == true
    @Condition eventPlayer.isMissionBoss != true
    @Condition playerTargetList.any(lambda x: distance(currentObjectivePosition, x) < 40) == true
    
    waitQuarterSecondWhileActive()
    eventPlayer.botIsTeleportConfirmed = true
    eventPlayer.botCustomTeleportPosition = dummyHoldingPositionConst
    eventPlayer.botTeleportPosition = currentObjectivePosition
    eventPlayer.botTeleportCenter = eventPlayer.botTeleportPosition
    eventPlayer.botRespawnDelay = 1
    playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.LIME_GREEN, currentObjectivePosition, 7)
    eventPlayer.teleport(eventPlayer.botTeleportPosition)


rule "EGG SWITCHES THE POSITION FOR YOU":
    @Event playerDealtDamage
    @Team 1
    @Condition currentObjectiveType == ObjectiveType.ZOMBIE_EGG
    @Condition missionBossActor == victim
    
    objectivePositionList[0] += directionTowards(victim, attacker) / (3.5 if attacker.isOnGround() else 9)
    refreshCurrentObjectivePosition()
    #Small stop for high ticks of damage
    wait(0.049)
