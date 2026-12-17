#!mainFile "../../main.opy"
subroutine completeBossObjective

subroutine bossReturn

#!define BOSS_ENVIRONMENT_DAMAGE 200


macro canSpawnAsObjectiveBoss(player):
    player.hasSpawned() and not player.botIsTeleporting and not player.botTarget and not player.isActiveMiniboss


macro createObjectiveBossHealthHud(objectiveType, label, color):
    # Both callers have just filled the actor's health after botRespawnInitialization.
    if isGameplayActive and incompleteObjectiveType == objectiveType and missionBossActor == eventPlayer:
        objectiveBossHealthPercent = 100
        progressBarHud(
            getPlayers(Team.1) if not isObjectiveComplete and entityExists(missionBossActor) and missionBossActor == evalOnce(eventPlayer) else [],
            objectiveBossHealthPercent, label, HudPosition.TOP, 2, color, color, ProgressHudReeval.VISIBILITY_AND_VALUES
        )
        objectiveEntityIdList.append(getLastCreatedText())


rule "UPDATE OBJECTIVE BOSS HEALTH HUD":
    @Condition isGameplayActive == true
    @Condition isObjectiveComplete == false
    @Condition entityExists(missionBossActor) == true

    # Only Bosses and Zombie Egg own missionBossActor. Keep live health lookups outside the HUD.
    objectiveBossHealthPercent = missionBossActor.getNormalizedHealth() * 100
    waitQuarterSecondWhileActive()
    if ruleCondition:
        loop()


rule "SPAWN BOSS":
    @Condition incompleteObjectiveType == ObjectiveType.BOSSES
    @Condition not bossesStateList.any(lambda x: entityExists(x))
    @Condition getLivingPlayers(Team.2).any(lambda player: canSpawnAsObjectiveBoss(player)) == true
    #Keeps amount of different bots within the max limit.
    @Condition len(botHeroList.filter(lambda x: getNumberOfHeroes(x, Team.2))) < (UNIQUE_HERO_SKIN_CAP - max(getNumberOfSlots(Team.1), getNumberOfPlayers(Team.1)))
    
    waitQuarterSecondWhileActive()
    missionBossActor.isMissionBoss = false
    missionBossActor = getLivingPlayers(Team.2).filter(lambda player: canSpawnAsObjectiveBoss(player))[0]
    bossesStateList[0] = missionBossActor
    missionBossActor.isMissionBoss = true
    bossesStateList.teleport(dummyHoldingPositionConst)
    waitUntil(missionBossActor.botIsInitializing, 3)
    waitUntil(not missionBossActor.botIsInitializing, 5)
    bossesStateList.teleport(currentObjectivePosition)
    while bossesStateList.any(lambda x: x.isDead()):
        bossesStateList.resurrect()
        waitUntil(missionBossActor.isAlive(), 0.25)
    if not entityExists(missionBossActor):
        loop()
    if ruleCondition:
        loop()


rule "BOT BECOMES BOSS":
    @Event eachPlayer
    @Team 2
    @Condition incompleteObjectiveType == ObjectiveType.BOSSES
    @Condition eventPlayer.isMissionBoss == true
    
    eventPlayer.isActiveMiniboss = false
    miniBossList.remove(eventPlayer)
    if eventPlayer.botIsAttached:
        eventPlayer.botIsAttached = false
        eventPlayer.detach()
    eventPlayer.setInvisibility(Invis.NONE)
    if not bossesAvailableHeroList:
        bossesAvailableHeroList = botHeroList if zombieSetting == ZombieMode.ZOMBIE_SHUFFLE else botHeroList.filter(lambda _, i: botSpawnRateList[i] > 0)
        # Only needed on a synchronous refresh of the eligible hero pool.
        #!define bossesExcludedHeroList tmp0
        bossesExcludedHeroList = numbersList.slice(NL_BOSS_EXCLUDED_HERO_OFFSET, NL_BOSS_EXCLUDED_HERO_LEN).map(lambda index: botHeroList[index])
        if len(bossesAvailableHeroList) > len(bossesExcludedHeroList):
            bossesAvailableHeroList.remove(bossesExcludedHeroList)
    eventPlayer.disableNameplatesFor(getPlayers(Team.1))
    eventPlayer.stopForcingName()
    eventPlayer.startForcingHero(random.choice(bossesAvailableHeroList))
    #Force a specific boss (FOR TESTING)
    #eventPlayer.startForcingHero(Hero.MERCY)
    botRespawnInitialization()
    #Remove Current Boss Hero From Available Boss List
    bossesAvailableHeroList.remove(eventPlayer.getHero())
    #Boss throttle speed
    eventPlayer.botThrottleSpeed = 0.9 if eventPlayer.getHero() == Hero.REINHARDT else 0.65
    #Health pool size as boss
    applyObjectiveBossBaseStats()
    eventPlayer.startScalingSize(eventPlayer.sizeScale + (eventPlayer.getHero() == Hero.EMRE), false)
    #Scale zombie voice lines with size
    eventPlayer.startModifyingVoicelinePitch(0.5 + (1 / (eventPlayer.sizeScale + 1)), false)
    eventPlayer.stopAllDamageOverTime()
    eventPlayer.setHealth(eventPlayer.getMaxHealth())
    createObjectiveBossHealthHud(ObjectiveType.BOSSES, f"Boss Health {heroIcon(evalOnce(eventPlayer.getHero()))}", Color.RED)
    eventPlayer.stopThrottleInDirection()
    eventPlayer.setStatusEffect(null, Status.ROOTED, Math.INFINITY)
    disableBotWallCollision()
    eventPlayer.botPotentialTargetList = []
    eventPlayer.stopForcingButton(Button.SECONDARY_FIRE)
    eventPlayer.setKnockbackReceived(50)
    eventPlayer.setHealingReceived(0)
    waitUntil(eventPlayer.isOnGround(), 1)
    recordBossEyeHeight()
    waitUntil(not eventPlayer.botTarget, 1)
    waitQuarterSecond()
    # Wake on a visible target or health loss. Actual max health may differ from botBaseHealth.
    waitUntil(eventPlayer.botTarget != null or eventPlayer.getNormalizedHealth() < 1, Math.INFINITY)
    eventPlayer.clearStatusEffect(Status.ROOTED)
    recordBossEyeHeight()
    wait(1)
    enableBotWallCollision()


rule "BOSS STUCK":
    @Event eachPlayer
    @Team 2
    @Condition currentObjectiveType == ObjectiveType.BOSSES
    @Condition eventPlayer.botIsWallCollisionEnabled == true
    @Condition eventPlayer.botIsWallPhaseAllowed == true
    @Condition eventPlayer.botTarget != null
    @Condition eventPlayer.isCrouching() == false
    @Condition eventPlayer.isMissionBoss == true
    @Condition distance(eventPlayer, eventPlayer.getEyePosition()) < bossesStateList[1] - 0.25
    
    waitQuarterSecondWhileActive()
    eventPlayer.botIsWallCollisionEnabled = false
    eventPlayer.disableEnvironmentCollision(false)
    wait(3)
    enableBotWallCollision()
    if ruleCondition:
        loop()


rule "BOSS HEALTH CONTROL (ALL BOSS OBJECTIVES)":
    @Event playerTookDamage
    @Team 2
    @Condition eventDamage > 1000
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.isMissionBoss == true
    
    eventPlayer.botBossHealth = eventPlayer.getHealth() + eventDamage - 1000
    applyBotBossHealth()


rule "BOSS DIES (ALL BOSS OBJECTIVES)":
    @Event playerDied
    @Team 2
    @Condition eventPlayer.isDead() == true
    @Condition missionBossActor == eventPlayer
    @Condition isObjectiveComplete == false
    
    if eventWasEnvironment:
        eventPlayer.stopAllDamageOverTime()
        if attacker.getTeam() == Team.1:
            eventPlayer.botBossHealth = eventDamage - BOSS_ENVIRONMENT_DAMAGE
            # Only the scripted health loss counts, capped by remaining HP.
            creditedEnvironmentDamage = min(eventDamage, BOSS_ENVIRONMENT_DAMAGE)
            applyEnvironmentLifesteal()
        else:
            eventPlayer.botBossHealth = eventDamage
        if eventPlayer.botBossHealth > 0:
            if eventPlayer.getPosition().y - nearestWalkablePosition(eventPlayer.getPosition()).y < -50:
                #Teleport boss if they fall very far below the map
                bossReturn()
            else:
                # Synchronous scratch: consume the living target before the next wait or subroutine call.
                #!define bossRecoveryTarget tmp0
                bossRecoveryTarget = getRealClosestPlayer(eventPlayer, Team.1)
                if entityExists(bossRecoveryTarget):
                    # Use the same valid target for direction and height; 17.532 is gravity acceleration.
                    eventPlayer.applyImpulse(directionFromAngles(horizontalAngleOfDirection(directionTowards(eventPlayer, bossRecoveryTarget)), -75), max(1, sqrt(2 * 17.532 * (bossRecoveryTarget.getPosition().y + 3 - eventPlayer.getPosition().y))), Relativity.TO_WORLD, Impulse.CANCEL_CONTRARY_MOTION)
            wait()
            eventPlayer.resurrect()
            waitUntil(eventPlayer.isAlive(), 0.25)
            if eventPlayer.isDead():
                # Retry on walkable ground if the boss is still in a kill volume.
                bossReturn()
                eventPlayer.resurrect()
                waitUntil(eventPlayer.isAlive(), 5)
            if eventPlayer.isAlive():
                applyBotBossHealth()
                if not eventPlayer.botTarget and entityExists(eventPlayer.botLastTarget) and eventPlayer.botLastTarget.isAlive() and eventPlayer.botLastTarget.hasSpawned():
                    eventPlayer.startThrottleInDirection(directionTowards(eventPlayer, eventPlayer.botLastTarget), eventPlayer.botThrottleSpeed, Relativity.TO_WORLD, Throttle.REPLACE_EXISTING, ThrottleReeval.NONE)
                # Keep the death handler free for the next kill while the ultimate runs.
                if eventPlayer.getHero() == Hero.ILLARI and attacker.getTeam() == Team.1:
                    startRule(illariUlt, StartRuleBehavior.NOOP)
                return
        completeBossObjective()
        return
    #Resurrects player if event damage was greater than 1000 and their health still is higher than 0hp.
    if eventDamage > 1000:
        eventPlayer.botBossHealth = eventDamage - 1000
        eventPlayer.resurrect()
        waitUntil(eventPlayer.isAlive(), 5)
        if eventPlayer.isAlive():
            applyBotBossHealth()
            return
    completeBossObjective()
    if eventPlayer.getHero() == Hero.WINSTON:
        getPlayersOnHero(Hero.WINSTON, Team.2).setStatusEffect(null, Status.KNOCKED_DOWN, 12)


rule "BOSS TAKES KNOCKBACK":
    @Event playerReceivedKnockback
    @Team 2
    @Condition currentObjectiveType == ObjectiveType.BOSSES
    @Condition eventPlayer.botIsWallCollisionEnabled == false
    @Condition eventPlayer.isMissionBoss == true
    
    enableBotWallCollision()


rule "BOSS TELEPORT TO TARGET IF NOT USED":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.isMissionBoss == true
    @Condition eventPlayer.hasStatus(Status.ROOTED) != true
    
    chaseAtRate(eventPlayer.botReturnTime, 15, 1)
    waitUntil(eventPlayer.botReturnTime >= 14 or eventPlayer.botTarget != null, Math.INFINITY)
    if eventPlayer.botReturnTime >= 14 and not eventPlayer.botTarget:
        bossReturn()
    stopChasing(eventPlayer.botReturnTime)
    eventPlayer.botReturnTime = 0
    waitUntil(not eventPlayer.botTarget, Math.INFINITY)
    wait(0.16)
    loop()


def bossReturn():
    @Name "bossReturn"
    
    stopChasing(eventPlayer.botReturnTime)
    eventPlayer.enableEnvironmentCollision()
    eventPlayer.teleport(nearestWalkablePosition(eventPlayer.getPosition()))
    waitTenthSecond()
    # Select after the wait so a dead, despawned or departed previous target is replaced.
    eventPlayer.botReturnTarget = eventPlayer.botLastTarget if entityExists(eventPlayer.botLastTarget) and eventPlayer.botLastTarget.isAlive() and eventPlayer.botLastTarget.hasSpawned() and eventPlayer.botLastTarget.getTeam() == Team.1 else getRealClosestPlayer(eventPlayer, Team.1)
    if entityExists(eventPlayer.botReturnTarget):
        # Synchronous scratch: candidate positions are consumed before the next wait.
        #!define bossReturnCandidateList tmp0
        # The open 5–20 m band has midpoint 12.5 m and half-width 7.5 m.
        bossReturnCandidateList = mapGridList.filter(
            lambda point: abs(distance(point, eventPlayer.botReturnTarget) - 12.5) < 7.5
        )
        bossReturnCandidateList = bossReturnCandidateList.filter(lambda point: isInLoS(point, eventPlayer.botReturnTarget.getEyePosition()))
        # Keep the walkable recovery position if no valid destination exists.
        if bossReturnCandidateList:
            eventPlayer.teleport(Vector.UP + random.choice(bossReturnCandidateList))
    wait()
    playEffect(getPlayers(Team.1), DynamicEffect.BAD_EXPLOSION, Color.BLACK, eventPlayer, 3)
    eventPlayer.botReturnTarget = null


def completeBossObjective():
    @Name "completeBossObjective"

    if missionBossActor != eventPlayer:
        return
    # Keep ownership until objectivesManagement clears the slot. BOT DIES excludes it.
    eventPlayer.botObjectiveResistFraction = 0
    refreshBotDamageReceived()
    eventPlayer.botRespawnDelay = 10
    eventPlayer.stopAllDamageOverTime()
    markObjectiveComplete()
    startRule(retireDeadBot, StartRuleBehavior.NOOP)
