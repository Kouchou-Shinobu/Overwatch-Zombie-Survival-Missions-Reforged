#!mainFile "../../main.opy"


rule "EFFECTS/TEXTS":
    @Condition isGameInProgress() == true
    @Condition isPregameSetup != true
    
    wait(1)
    # Reuse the seconds remainder for both digits and zero padding in the live HUD.
    hudSubtext(
        getPlayers(Team.1),
        "<fgD7D7D7FF>{0}{1}</fg>".format(
            objectiveDescription,
            " | {0}".format(
                "{0}s".format(getMatchTime()) if getMatchTime() <= 60 else
                [floor(getMatchTime() % 60)].map(lambda seconds: "{0}:{2}{1}".format(
                    floor(getMatchTime() / 60), seconds, 0 if seconds < 10 else []
                ))[0]
            ) if getMatchTime() > 0 + matchEndTime else []
        ),
        HudPosition.TOP, -1, Color.WHITE, HudReeval.VISIBILITY_AND_STRING
    )
    #Nearest Healthpack Distance
    createInWorldText(getPlayers(Team.1).filter(lambda player: player.isInfected and player.enhancementId != Enhancement.ZOMBIE_HYBRID) if healthpackPositionList and getMatchTime() > matchEndTime else [], "Cure: {0}m".format(distance(localPlayer, sorted(healthpackPositionList, lambda x: angleBetweenVectors(localPlayer.getFacingDirection(), directionTowards(localPlayer.getEyePosition(), x)))[0])), sorted(healthpackPositionList, lambda x: angleBetweenVectors(localPlayer.getFacingDirection(), directionTowards(localPlayer.getEyePosition(), x)))[0], 1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, Color.GREEN, SpecVisibility.NEVER)
    #Nearest health pack icon
    createIcon(getPlayers(Team.1).filter(lambda player: player.isInfected and player.enhancementId != Enhancement.ZOMBIE_HYBRID) if healthpackPositionList and getMatchTime() > matchEndTime else [], sorted(healthpackPositionList, lambda x: angleBetweenVectors(localPlayer.getFacingDirection(), directionTowards(localPlayer.getEyePosition(), x)))[0] + 1.25 * Vector.UP, Icon.POISON, IconReeval.VISIBILITY_AND_POSITION, Color.GREEN)
    hudSubheader(
        getPlayers(Team.1),
        f"3P camera: {cameraHotkeyText()}\nworkshop.codes/45N5D\n<fgFFAA40FF>Mode: {challengeNameListConst[challengeSetting]} ({zombieModeNameListConst[zombieSetting]})</fg>",
        HudPosition.RIGHT, 0.1, Color.TEAM_1, HudReeval.VISIBILITY_AND_STRING
    )


rule "ATTACK SPAWN ROOM CONTROL":
    @Condition isPregameSetup != true
    #Does not apply if game mode is special mode
    @Condition isSpecialGameMode != true
    @Condition playerTargetList.any(lambda x: distance(x, activeAttackSpawnRoom) < 45) == true
    
    advanceSpawnRoomIndex()
    # Only spawned players can block activation of the candidate spawn room.
    if getPlayers(Team.1).all(lambda player: not player.hasSpawned() or distance(player, attackSpawnRooms[spawnRoomIndex]) > 45):
        activeAttackSpawnRoom = attackSpawnRooms[spawnRoomIndex]
        startForcingSpawn(Team.2, spawnRoomIndex)
    wait(1)
    if ruleCondition:
        loop()


rule "PREVENT MATCH TIME FROM UNPAUSING":
    @Condition isGameplayActive == true
    @Condition getMatchTime() < matchEndTime
    
    pauseMatchTime()
    setMatchTime(matchEndTime)
    wait()
    if ruleCondition:
        loop()


rule "TRIGGER OVERTIME MUSIC":
    @Condition isGameplayActive == true
    @Condition isOvertimeActive == false
    @Condition getMatchTime() < matchEndTime + 3
    @Condition getLivingPlayers(Team.2).any(lambda player: not player.botTarget and not player.isMissionBoss)
    
    enableMusic()
    if not isSpecialGameMode:
        isOvertimeActive = true
        ((getLivingPlayers(Team.2).filter(lambda player: not player.botTarget and not player.isMissionBoss))[0]).teleport(getPayloadPosition() if getCurrentGamemode() == Gamemode.ESCORT else getObjectivePosition(0))


rule "ZOMBIE SHUFFLE":
    @Condition isGameplayActive == true
    @Condition zombieSetting == ZombieMode.ZOMBIE_SHUFFLE
    
    # Shuffle the eligible heroes and restore the fixed Doomfist and Kiriko weights.
    botSpawnRateList = random.shuffle(botSpawnRateList.slice(0, NL_ZOMBIE_SHUFFLE_WEIGHT_COUNT)).concat(NL_ZOMBIE_SHUFFLE_FIXED_WEIGHTS)
    bigMessage(getPlayers(Team.1), "The spawn rates have been shuffled!")
    #1 min 30 sec wait
    wait(90)
    if ruleCondition:
        loop()


macro challengeAllowsZombieGunfire = challengeSetting in [Challenge.SWARM_SHOOTOUT, Challenge.PANDORAS_BOX]


rule "SWARM SHOOTOUT":
    @Event eachPlayer
    @Team 2
    @Condition challengeAllowsZombieGunfire == true
    
    startDamageModification(getPlayers(Team.1), eventPlayer, 72)
    waitUntil(eventPlayer.botTarget != false, Math.INFINITY)
    # Nanomancer owns primary fire in both forms.
    if eventPlayer.getHero() in [Hero.REINHARDT, Hero.PHARAH, Hero.SIGMA, Hero.WINSTON, Hero.RAMATTRA]:
    elif eventPlayer.getHero() in [Hero.TORBJORN, Hero.MOIRA, Hero.SYMMETRA, Hero.KIRIKO, Hero.MAUGA, Hero.ANRAN]:
        eventPlayer.allowButton(Button.SECONDARY_FIRE)
        eventPlayer.startForcingButton(Button.SECONDARY_FIRE)
    else:
        eventPlayer.allowButton(Button.PRIMARY_FIRE)
        eventPlayer.startForcingButton(Button.PRIMARY_FIRE)


rule "RANDOM ABILITIES":
    @Event eachPlayer
    @Team 2
    @Condition (challengeSetting in [Challenge.RANDOM_ABILITIES, Challenge.PANDORAS_BOX] or isSmolderEventActive) == true
    @Condition eventPlayer.isMissionBoss != true
    @Condition isPregameSetup == false
    
    wait(random.uniform(2, 8))
    if eventPlayer.getHero() == Hero.MERCY:
        useChargedUltimate()
    else:
        # Consume the roll synchronously. Sombra and Nanomancer drive their own signature abilities.
        #!define randomZombieAbility tmp0
        randomZombieAbility = random.choice([Button.ABILITY_2, Button.ABILITY_1])
        if eventPlayer.getHero() != (Hero.SOMBRA if randomZombieAbility == Button.ABILITY_2 else Hero.RAMATTRA):
            eventPlayer.forceButtonPress(randomZombieAbility)
        if eventPlayer.getHero() in [Hero.SYMMETRA] and eventPlayer.isUsingAbility2():
            abilityPlacement()
        elif eventPlayer.getHero() == Hero.JUNKRAT and eventPlayer.isUsingAbility1() or eventPlayer.getHero() == Hero.MOIRA and eventPlayer.isUsingAbility2():
            wait(1)
            eventPlayer.forceButtonPress(Button.SECONDARY_FIRE)
        if ruleCondition:
            loop()


rule "PLAYER LEAVES THE GAME":
    @Event playerLeft
    @Condition (playerTargetList.any(lambda x: not entityExists(x)) or objectivePlayerList.any(lambda x: not entityExists(x))) == true
    
    playerTargetList = playerTargetList.filter(lambda x: entityExists(x))
    objectivePlayerList = objectivePlayerList.filter(lambda x: entityExists(x))
    wait(1, Wait.RESTART_WHEN_TRUE)
    if ruleCondition:
        loop()
    startRule(setDifficulty)


rule "OBJECTIVE COMPLETE":
    @Condition isGameplayActive == true
    @Condition isObjectiveComplete == true
    
    # Extend only players still awaiting rescue, before objective advancement can resurrect the dead.
    (getDeadPlayers(Team.1).filter(lambda player: player.rescueTimeRemaining > 0)).rescueTimeRemaining += mustReviveTime
    startRule(objectivesManagement)
