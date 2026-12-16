#!mainFile "../../main.opy"

subroutine teleportToClosestPlayer
subroutine teleportDownedPlayerToWalkable
subroutine updateUsers

# Synchronous registry lookup result. The ordinary spawn path ignores it.
#!define existingUserIndex tmp3
subroutine savePlayerReconnectState
# Synchronous status input, consumed by savePlayerReconnectState.
#!define reconnectStatusToSave tmp1


macro playerObjectiveEntityManagementMacro():
    eventPlayer.objectiveTypeSnapshot = currentObjectiveType
    if eventPlayer.objectiveResourceIconId:
        destroyIcon(eventPlayer.objectiveResourceIconId)
        wait()
    eventPlayer.objectiveResourceIconId = null
    if eventPlayer.objectiveTypeSnapshot == ObjectiveType.BIOMORPHING:
        #Player carrying resources icon
        createIcon(getPlayers(Team.1).exclude(eventPlayer) if eventPlayer.isAlive() and eventPlayer.biomorphingResourceAmount > 0 else [], eventPlayer, Icon.RECYCLE, IconReeval.VISIBILITY_POSITION_AND_COLOR, biomorphingResourceColorList[eventPlayer.biomorphingResourceType] if eventPlayer.getTeam() == Team.1 else Color.WHITE)
        eventPlayer.objectiveResourceIconId = getLastCreatedEntity()


rule "PLAYER INITIALIZATION":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress() == true
    @Condition isPregameSetup != true
    @Condition eventPlayer.hasSpawned() == true
    @Condition eventPlayer.isDummy() == false
    
    eventPlayer.initialMaxHealth = eventPlayer.getMaxHealth()
    if eventPlayer.enhancementId == Enhancement.BULKING_SEASON:
        # Max-health scaling persists through respawns/hero switches. Keep the
        # native baseline for infection checks, Hitchhiker and Nemesis detection.
        eventPlayer.initialMaxHealth /= min(BULKING_SEASON_MAX_HP_MULTIPLIER, 1 + eventPlayer.enhancementBulkStacks * (BULKING_SEASON_HP_PER_STACK_PCT / 100))
    # Forced swaps keep active speed and visibility effects and the existing loadout.
    if eventPlayer.isHeroSwitchRespawn < 0:
        return
    eventPlayer.invisibilityCount = false
    eventPlayer.movementSpeedScale = 1
    applyScaledMoveSpeed()
    eventPlayer.isAfk = false
    if eventPlayer.isHeroSwitchRespawn:
        return
    eventPlayer.disableMessages()
    eventPlayer.disableGamemodeInWorldUi()
    eventPlayer.disableGamemodeHud()
    waitQuarterSecondWhileActive()
    startRule(setDifficulty)
    eventPlayer.isReviving = false
    eventPlayer.disableRespawn()
    wait()
    eventPlayer.isInfected = false
    eventPlayer.enableDeathSpectateTargetHud()
    eventPlayer.reviveDuration = 5
    eventPlayer.reviveTimeRemaining = 5
    eventPlayer.rescueTimeRemaining = mustReviveTime
    eventPlayer.infectionLevel = 0
    eventPlayer.setPrimaryFireEnabled(true)
    eventPlayer.setSecondaryFireEnabled(true)
    eventPlayer.setUltEnabled(true)
    setSurvivorAbilitiesAndMelee(true)
    eventPlayer.enableHeroHud()
    eventPlayer.sizeScale = 1
    if eventPlayer.pregameState == PregameState.SELECTING_HERO:
        # The registry lookup returns the previous index, including -1 for a new name.
        updateUsers()
        if existingUserIndex < 0:
            teleportToClosestPlayer()
            eventPlayer.setStatusEffect(null, Status.INVINCIBLE, 10)
            eventPlayer.isPlayerActive = true
        else:
            eventPlayer.reconnectUserIndex = existingUserIndex
            # Read-only snapshot for this synchronous segment; do not retain it across kill()/wait().
            #!define reconnectRowSnapshot tmp0
            reconnectRowSnapshot = playerStatsList[eventPlayer.reconnectUserIndex]
            eventPlayer.rescueTimeRemaining = reconnectRowSnapshot[ReconnectField.RESCUE_TIME_REMAINING]
            eventPlayer.reviveTimeRemaining = reconnectRowSnapshot[ReconnectField.REVIVE_TIME_REMAINING]
            eventPlayer.reviveDuration = reconnectRowSnapshot[ReconnectField.REVIVE_DURATION]
            if reconnectRowSnapshot[ReconnectField.STATUS] == ReconnectStatus.ALIVE:
                teleportToClosestPlayer()
                eventPlayer.setStatusEffect(null, Status.PHASED_OUT, 10)
                eventPlayer.isPlayerActive = true
            elif reconnectRowSnapshot[ReconnectField.STATUS] >= ReconnectStatus.DOWNED:
                eventPlayer.teleport(reconnectRowSnapshot[ReconnectField.POSITION])
                while eventPlayer.isAlive():
                    kill(eventPlayer)
                    waitHalfSecond()
                eventPlayer.isPlayerActive = true
                # Death handlers may update saved state during the wait; read the current status again.
                if playerStatsList[eventPlayer.reconnectUserIndex][ReconnectField.STATUS] == ReconnectStatus.DEAD:
                    eventPlayer.rescueTimeRemaining = 0.5
    else:
        waitUntil(objectivePositionList != false, 5)
        if isSpecialGameMode:
            wait()
            eventPlayer.teleport(random.choice(mapGridList.filter(lambda x: distance(x, walkCenter) < 15)))
            wait()
        eventPlayer.setFacing(directionTowards(eventPlayer.getEyePosition(), currentObjectivePosition), Relativity.TO_WORLD)
        eventPlayer.isPlayerActive = true
        eventPlayer.cancelPrimaryAction()
        eventPlayer.clearStatusEffect(Status.INVINCIBLE)
        updateUsers()
    # Release the pregame camera only after placement and facing, as in the original transition.
    eventPlayer.stopCamera()
    if isPlayerCameraRunning():
        # Pause the active view while keeping its selection for the camera rule.
        eventPlayer.cameraMode *= -1
    eventPlayer.clearStatusEffect(Status.ROOTED)
    eventPlayer.setInvisibility(Invis.NONE)


rule "EFFECTS/TEXTS":
    @Event eachPlayer
    @Team 1
    @Condition isGameInProgress() == true
    @Condition eventPlayer.isPlayerActive == true
    @Condition eventPlayer.hasSpawned() == true
    @Condition isPregameSetup != true
    @Condition eventPlayer.isDummy() == false
    @Condition eventPlayer.isHeroSwitchRespawn == false
    
    waitQuarterSecond()
    #Infected aura
    createEffect(getPlayers(Team.1) if eventPlayer.isInfected else [], Effect.BAD_AURA, Color.BLACK if eventPlayer.enhancementId == Enhancement.ZOMBIE_HYBRID else Color.LIME_GREEN, eventPlayer, 0.1 if localPlayer == eventPlayer else 0.5, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    #Need revive text
    createInWorldText(getPlayers(Team.1) if eventPlayer.isDead() and eventPlayer.rescueTimeRemaining > 0 else [], "Reviving: {0}s".format(ceil(eventPlayer.reviveTimeRemaining)) if eventPlayer.isReviving else "Revive: {0}s".format(ceil(eventPlayer.rescueTimeRemaining)), eventPlayer.getPosition() + offsetUpOneAndHalfConst, 1.5, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.YELLOW if eventPlayer.isReviving else Color.RED)
    #Reviving ring
    createEffect(getPlayers(Team.1) if eventPlayer.isReviving else [], Effect.RING, Color.YELLOW, eventPlayer.getPosition(), REVIVE_RADIUS, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    # One portrait card per player, matching OW2ZombieAndAbilities' two-line layout.
    # Keep live player reads in the HUD; no temporary slots may be captured here.
    hudText(
        getPlayers(Team.1) if eventPlayer.rescueTimeRemaining > 0 and not eventPlayer.isAfk else [],
        heroIcon(eventPlayer.getHeroOfDuplication() if eventPlayer.isDuplicatingAHero() else eventPlayer.getHero()),
        padLeftHudText("<fgFFAA40FF>{0}</fg> <fg66FFFFFF>{1}</fg>{2}{3}".format(
            ENHANCEMENT_ICONS[eventPlayer.enhancementId],
            AUGMENT_ICONS[eventPlayer.augmentId],
            f" <fgA0E81BFF>Infection: {floor(eventPlayer.infectionLevel)}</fg>" if eventPlayer.infectionLevel >= 1 else f" <fg66BBFFFF>Vaccine: {abs(eventPlayer.infectionLevel)}</fg>" if eventPlayer.infectionLevel < 0 else "",
            f" <fgFFE14AFF>Reviving: {ceil(eventPlayer.reviveTimeRemaining)}s</fg>" if eventPlayer.isReviving else f" <fgFF6666FF>Revive: {ceil(eventPlayer.rescueTimeRemaining)}s</fg>" if eventPlayer.isDead() else ""
        )),
        "{0}: {1}".format(eventPlayer, f"{ceil(eventPlayer.getNormalizedHealth() * 100)}%" if eventPlayer.isAlive() else "DOWN"),
        # Use the same left alignment as the personal ability cards.
        HudPosition.LEFT,
        eventPlayer.getSlot(),
        Color.BLUE if eventPlayer.isAlive() else Color.RED,
        Color.WHITE,
        Color.BLUE if eventPlayer.getNormalizedHealth() > 0.97 else Color.GREEN if eventPlayer.getNormalizedHealth() > 0.66 else Color.YELLOW if eventPlayer.getNormalizedHealth() > 0.33 else Color.ORANGE if eventPlayer.getNormalizedHealth() else Color.RED,
        HudReeval.VISIBILITY_STRING_AND_COLOR
    )


rule "PLAYER GETS DOWNED":
    @Event playerDied
    @Team 1
    @Condition eventPlayer.isPlayerActive == true
    @Condition eventPlayer.isDummy() == false

    # End the swap on death. Keep the usual delay for falls so we can recover the body first.
    if eventPlayer.extraHeroEndsAt:
        eventPlayer.extraHeroEndsAt = -1
        wait(0.16 if eventWasEnvironment else 0.016)
    else:
        wait(0.16)
    eventPlayer.reviveTimeRemaining = eventPlayer.reviveDuration / (1 + (challengeSetting == Challenge.SWARM_SHOOTOUT))
    eventPlayer.stopAllDamageOverTime()
    eventPlayer.infectionLevel = 0
    eventPlayer.isInfected = false
    (getPlayers(Team.2).filter(lambda player: player.botTarget == eventPlayer)).botTarget = null
    (getAllPlayers().filter(lambda player: eventPlayer in player.candidateTargetList)).candidateTargetList.remove(eventPlayer)
    if eventWasEnvironment:
        if attacker.getHero() == Hero.REINHARDT and eventAbility == Button.ABILITY_1:
            teleportToClosestPlayer()
        else:
            teleportDownedPlayerToWalkable()
    if eventPlayer.extraHeroEndsAt:
        eventPlayer.resurrect()


macro hasNearbyReviver():
    playerTargetList.any(lambda player: player != eventPlayer and not player.invisibilityCount and distance(player, eventPlayer) < REVIVE_RADIUS)


rule "REVIVE PLAYER OR ADVANCE DEATH TIMER":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isDead() == true
    @Condition eventPlayer.extraHeroEndsAt == 0
    @Condition isGameplayActive == true
    @Condition eventPlayer.isPlayerActive == true
    @Condition eventPlayer.rescueTimeRemaining > 0
    @Condition eventPlayer.isDummy() == false
    
    # Save row in ReconnectField order.
    reconnectStatusToSave = ReconnectStatus.DOWNED
    savePlayerReconnectState()
    waitUntil(eventPlayer.isAlive() or (not eventPlayer.isReviving and hasNearbyReviver()), 0.5)
    if eventPlayer.isAlive():
        goto reviveCleanup
    if hasNearbyReviver():
        eventPlayer.isReviving = true
        # Anchor the revive pulse to the downed player's feet.
        playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.YELLOW, eventPlayer.getPosition(), REVIVE_RADIUS * 2)
        eventPlayer.reviveTimeRemaining += -0.5
        if eventPlayer.rescueTimeRemaining < 70:
            eventPlayer.rescueTimeRemaining += 0.5
    else:
        eventPlayer.isReviving = false
        if not objectivesRemaining:
            # Positive inside the dome, negative outside. Consume before the next call.
            #!define downedDomeGap tmp0
            downedDomeGap = extractionZoneRad - distance(eventPlayer, currentObjectivePosition)
            if downedDomeGap < 0:
                eventPlayer.rescueTimeRemaining = 0
            elif downedDomeGap < eventPlayer.rescueTimeRemaining:
                eventPlayer.rescueTimeRemaining = downedDomeGap / 2.5
            else:
                eventPlayer.rescueTimeRemaining -= 0.5
        else:
            eventPlayer.rescueTimeRemaining -= 0.5
        # Use the body's explicit position for the off-map height check.
        if eventPlayer.getPosition().y - nearestWalkablePosition(eventPlayer.getPosition()).y < -0.1:
            teleportDownedPlayerToWalkable()
    if eventPlayer.reviveTimeRemaining <= 0:
        eventPlayer.reviveDuration++
        eventPlayer.reviveTimeRemaining = eventPlayer.reviveDuration
        eventPlayer.resurrect()
        eventPlayer.isReviving = false
        eventPlayer.setStatusEffect(null, Status.PHASED_OUT, 5)
        waitUntil(eventPlayer.isAlive(), 2)
    elif eventPlayer.rescueTimeRemaining <= 0:
        # Keep the body at its recoverable position until the opening revive sweep.
        if getTotalTimeElapsed() < matchStartReviveEndsAt:
            waitUntil(eventPlayer.isAlive() or getTotalTimeElapsed() >= matchStartReviveEndsAt, MATCH_START_REVIVE_DURATION)
            if eventPlayer.isAlive():
                goto reviveCleanup
        # Save row in ReconnectField order.
        reconnectStatusToSave = ReconnectStatus.DEAD
        savePlayerReconnectState()
        bigMessage(getPlayers(Team.1).exclude(eventPlayer), "{0} {1} died!".format(eventPlayer, heroIcon(eventPlayer.getHero())))
        if mustReviveTime == 60 and objectivesRemaining:
            bigMessage(getPlayers(Team.1).exclude(eventPlayer), "Save {0} by finishing the objective!".format(eventPlayer))
        mustReviveTime -= 0 if mustReviveTime <= 30 else 10
        eventPlayer.teleport(offsetDownHundredConst)
        eventPlayer.setInvisibility(Invis.ALL)
        waitUntil(isObjectiveComplete, Math.INFINITY)
        eventPlayer.resurrect()
        teleportToClosestPlayer()
        waitUntil(eventPlayer.isAlive(), Math.INFINITY)
        eventPlayer.setInvisibility(Invis.NONE)
        playEffect(getPlayers(Team.1), DynamicEffect.BUFF_IMPACT_SOUND, null, eventPlayer, 100)
    reviveCleanup:
    if ruleCondition:
        loop()
    eventPlayer.isReviving = false
    if eventPlayer.isAlive():
        eventPlayer.rescueTimeRemaining = mustReviveTime
        reconnectStatusToSave = ReconnectStatus.ALIVE
        savePlayerReconnectState()


rule "PLAYER CLEARS DAMAGE OVER TIME":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.isDummy() == false
    @Condition (eventPlayer.hasStatus(Status.PHASED_OUT) or eventPlayer.hasStatus(Status.INVINCIBLE)) == true
    
    eventPlayer.stopAllDamageOverTime()
    eventPlayer.clearStatusEffect(Status.BURNING)
    waitQuarterSecond()
    if ruleCondition:
        loop()


rule "PLAYER INFECTION DAMAGE MANAGEMENT":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isInfected == true
    
    if eventPlayer.infectionLevel < 1:
        eventPlayer.isInfected = false
    eventPlayer.startDamageOverTime(null, 1, (floor(eventPlayer.infectionLevel) if eventPlayer.enhancementId != Enhancement.ZOMBIE_HYBRID else eventPlayer.infectionLevel / 2) ** 2)
    if eventPlayer.enhancementId == Enhancement.ZOMBIE_HYBRID:
        eventPlayer.infectionDamageOverTimeId = getLastDamageOverTimeId()
    wait(1)
    if ruleCondition:
        loop()


rule "PLAYER AFK":
    @Event eachPlayer
    @Team 1
    @Condition isPregameSetup != true
    @Condition createWorkshopSettingBool("General", "Allow players to go AFK", DEFAULT_ALLOW_AFK, 3) == true
    @Condition eventPlayer.isPlayerActive == true
    @Condition eventPlayer.isAttached != true
    @Condition not magnitude(eventPlayer.getThrottle())
    @Condition eventPlayer.isDummy() == false
    @Condition eventPlayer.hasSpawned() == true
    @Condition eventPlayer.isHoldingButton(Button.PRIMARY_FIRE) == false
    @Condition eventPlayer.isHoldingButton(Button.SECONDARY_FIRE) == false
    @Condition eventPlayer in objectivePlayerList != true
    @Condition eventPlayer.isCommunicatingVoiceline() == false
    
    if not eventPlayer.isAfk:
        wait(45, Wait.ABORT_WHEN_FALSE)
        smallMessage(getPlayers(Team.1).filter(lambda _: eventPlayer.isAlive()), "{0} {1} is afk".format(eventPlayer, heroIcon(eventPlayer.getHero())))
        waitUntil(eventPlayer.isAlive(), Math.INFINITY)
        eventPlayer.isAfk = true
        eventPlayer.setInvisibility(Invis.ALL)
        playerTargetList.remove(eventPlayer)
        eventPlayer.setStatusEffect(null, Status.PHASED_OUT, Math.INFINITY)
    else:
        wait(1)
    if ruleCondition:
        loop()
    if eventPlayer.isAfk:
        eventPlayer.isAfk = false
        eventPlayer.setInvisibility(Invis.NONE)
        smallMessage(getPlayers(Team.1), "{0} {1} is back!".format(eventPlayer, heroIcon(eventPlayer.getHero())))
        eventPlayer.clearStatusEffect(Status.PHASED_OUT)


rule "PLAYER SWITCHES HERO":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.isHoldingButton(Button.RELOAD) == true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.extraHeroEndsAt == 0
    
    wait(5, Wait.ABORT_WHEN_FALSE)
    excludeCurrentHeroFromSelection()
    if eventPlayer.hitchhikerAttached:
        # Keep the hero-switch position. The subroutine consumes this before the next wait.
        hitchhikerLandAtCarrier = false
        detachHitchhikerPassenger()
    else:
        eventPlayer.detach()
    waitUntil(not eventPlayer.hasSpawned(), 1)
    wait()
    eventPlayer.setAllowedHeroes(getAllHeroes())
    eventPlayer.isHeroSwitchRespawn = true


rule "PLAYER AUTOMATIC RELOAD":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.getAmmo() == 0
    @Condition eventPlayer.getMaxAmmo() != 0
    @Condition eventPlayer.getHero() != Hero.ILLARI
    
    wait(3, Wait.ABORT_WHEN_FALSE)
    eventPlayer.setAmmo(0, eventPlayer.getMaxAmmo())
    smallMessage(eventPlayer, "Weapon reloaded")


rule "OBJECTIVE CHANGES AND PLAYER ENTITIES UPDATE":
    @Event eachPlayer
    @Condition isGameplayActive == true
    @Condition eventPlayer.hasSpawned() == true
    @Condition (eventPlayer.objectiveTypeSnapshot != objectiveValue or not objectivesRemaining) == true
    
    playerObjectiveEntityManagementMacro()


rule "PLAYER TARGET (ADD)":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.isAfk != true
    @Condition eventPlayer.hasSpawned() == true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer in playerTargetList == false
    @Condition eventPlayer.isDummy() == false
    
    wait(0.032, Wait.ABORT_WHEN_FALSE)
    playerTargetList.append(eventPlayer)
    if ruleCondition:
        loop()


rule "PLAYER TARGET (REMOVE)":
    @Event eachPlayer
    @Team 1
    @Condition (eventPlayer.isDead() or not eventPlayer.hasSpawned()) == true
    @Condition eventPlayer in playerTargetList == true
    @Condition eventPlayer.isDummy() == false
    
    wait(0.032, Wait.ABORT_WHEN_FALSE)
    playerTargetList.remove(eventPlayer)
    if ruleCondition:
        loop()


def teleportToClosestPlayer():
    @Name "teleportToClosestPlayer"
    
    eventPlayer.teleport(nearestWalkablePosition(sorted(playerTargetList.exclude(eventPlayer), lambda x: distance(x, currentObjectivePosition))[0]))


def teleportDownedPlayerToWalkable():
    @Name "teleportDownedPlayerToWalkable"

    # Reuse the initial walkable point for both the offset and its direction.
    #!define downedWalkablePosition tmp0
    downedWalkablePosition = nearestWalkablePosition(eventPlayer.getPosition())
    eventPlayer.teleport(nearestWalkablePosition(downedWalkablePosition + directionFromAngles(horizontalAngleOfDirection(directionTowards(eventPlayer, downedWalkablePosition)), 0) * 2))


def updateUsers():
    @Name "updateUsers"

    # Cache the displayed name only for this lookup and possible registration.
    #!define currentUserName tmp1
    currentUserName = "{0}".format(eventPlayer)
    existingUserIndex = userNameList.index(currentUserName)
    if existingUserIndex < 0:
        userNameList.append(currentUserName)
        eventPlayer.reconnectUserIndex = userNameList.index(currentUserName)
        reconnectStatusToSave = ReconnectStatus.ALIVE
        savePlayerReconnectState()


def savePlayerReconnectState():
    playerStatsList[eventPlayer.reconnectUserIndex] = [
        reconnectStatusToSave, eventPlayer.rescueTimeRemaining, eventPlayer.reviveTimeRemaining,
        eventPlayer.reviveDuration, offsetDownHundredConst if reconnectStatusToSave == ReconnectStatus.DEAD else eventPlayer.getPosition()
    ]
