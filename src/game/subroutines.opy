#!mainFile "../../main.opy"
subroutine chooseAimSortedEyeTarget
subroutine markObjectiveComplete
subroutine applyObjectiveBossBaseStats
subroutine waitTenthSecond
subroutine waitEighthSecond
subroutine waitFiveSeconds
subroutine waitTwoSeconds
subroutine recordBossEyeHeight
subroutine waitQuarterSecondWhileActive
subroutine waitHalfSecond
subroutine waitQuarterSecond
subroutine pressAbility1
subroutine pressAbility2
subroutine pressPrimaryFire
subroutine pressUltimate
subroutine refillUltimateCharge
subroutine waitForUltimateEnd
subroutine resolveBotTeleportPoint
subroutine applyBotAuspexFraction
subroutine playPersonalBuffSound
subroutine delayObjectiveZombieRespawns
subroutine calculateBulkingHealthScale
subroutine detachZombieAbilityTarget
subroutine enableBotWallCollision
subroutine startForwardBotDash
subroutine waitUntilBotLandsFromDash
subroutine applyScriptedHitEnhancements
subroutine detachHitchhikerPassenger

# Shared subroutines used by multiple sections (including their dependencies).

subroutine checkEnhancementPlacement
subroutine playPlacementWindupFeedback
subroutine advanceSpawnRoomIndex
subroutine playShowdownRing
subroutine noCooldowns

subroutine applyScaledMoveSpeed
subroutine refreshCurrentObjectivePosition
subroutine refreshCurrentObjectiveType
subroutine faceCurrentThrottle
subroutine applyBotKnockbackScale
subroutine applyCurrentSizeScale
subroutine applyBotBossHealth
subroutine retireDeadBot
subroutine enableDisableAbilities
subroutine setDifficulty
subroutine botRespawnInitialization
subroutine objectivesManagement
subroutine playObjectiveCompletionSound
subroutine selectTarget
subroutine selectBotTarget
subroutine deselectBotTarget
subroutine restoreDefaultFacingMovement
subroutine setPrematchTimer
subroutine shortenPrematchTimer
subroutine explosionSequence
subroutine illariUlt
subroutine abilityPlacement
subroutine createRemainingObjectivesHud
subroutine selectPullAimTarget
subroutine applyHitEnhancements
subroutine playAugmentPushRing
subroutine pushZombiesInAimCone
subroutine useChargedUltimate


macro excludeCurrentHeroFromSelection():
    eventPlayer.setAllowedHeroes(getAllHeroes().exclude(eventPlayer.getHero()))


def advanceSpawnRoomIndex():
    @Name "advanceSpawnRoomIndex"

    spawnRoomIndex = (spawnRoomIndex + 1) % len(attackSpawnRooms)


def playShowdownRing():
    @Name "playShowdownRing"

    playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.ORANGE, currentObjectivePosition, objectiveRad * 2)


macro slimerTentacleOrigin():
    eventPlayer.getEyePosition() + offsetUpHalfConst * (eventPlayer.sizeScale * eventPlayer.isInAir())


# Recompute immediately before use. The caller must consume this output before waiting.
#!define bulkingHealthScalePct tmp0


def calculateBulkingHealthScale():
    bulkingHealthScalePct = min(BULKING_SEASON_MAX_HP_MULTIPLIER * 100, 100 + eventPlayer.enhancementBulkStacks * BULKING_SEASON_HP_PER_STACK_PCT)


macro damageWithEnhancements(amount, target):
    # Single target; eventPlayer owns the damage and on-hit enhancements.
    # Consumes tmp2/tmp3 synchronously without waits; preserves tmp0/tmp1.
    # The target can already be in tmp3. Amount must stay valid after tmp2/tmp3
    # are assigned. The handler checks actual health loss before applying bonuses.
    enhancementHitVictim = target
    enhancementHitHealthBefore = enhancementHitVictim.getHealth()
    damage(enhancementHitVictim, eventPlayer, amount)
    applyScriptedHitEnhancements()


def applyScriptedHitEnhancements():
    # The pre-hit snapshot is dead; its slot now holds actual health removed.
    enhancementHitDamage -= enhancementHitVictim.getHealth()
    applyHitEnhancements()


# Synchronous cone push. tmp0 is the range input, then the target snapshot.
# tmp1 is the loop index; the hit handler may overwrite tmp2/tmp3.
#!define conePushRange tmp0
#!define conePushTargets tmp0
#!define conePushTargetIndex tmp1
#!define conePushTarget tmp3

def pushZombiesInAimCone():
    # Wrestler runs on the thrown zombie. Telekinesis runs on a Team 1 player.
    conePushTargets = (
        getPlayersInRadius(eventPlayer.conePushSource, conePushRange, Team.2, LosCheck.SURFACES)
        .exclude(eventPlayer)
        .filter(lambda zombie: zombie.isAlive() and not zombie.botIsTeleporting and not zombie.botIsAttached
            and zombie.botKnockbackScale and eventPlayer.conePushSource.isInViewAngle(zombie.getEyePosition(), ZOMBIE_CONE_PUSH_ANGLE))
    )
    if eventPlayer.conePushSource == eventPlayer:
        eventPlayer.augmentMeleePushReadyAt = getTotalTimeElapsed() + TELEKINESIS_MELEE_PUSH_COOLDOWN
        augmentPushRingCenter = playerBodyCenter(eventPlayer)
        playAugmentPushRing()
    for conePushTargetIndex in range(len(conePushTargets)):
        conePushTarget = conePushTargets[conePushTargetIndex]
        # Telekinesis still damages objective bosses. Wrestler keeps its existing push.
        if not conePushTarget.isMissionBoss or eventPlayer.conePushSource != eventPlayer:
            conePushTarget.applyImpulse(directionFromAngles(eventPlayer.conePushSource.getHorizontalFacingAngle(), -15), ZOMBIE_CONE_PUSH_IMPULSE * conePushTarget.botKnockbackScale, Relativity.TO_WORLD, Impulse.CANCEL_CONTRARY_MOTION)
            conePushTarget.setEnvironmentalKillCreditor(eventPlayer.conePushSource)
        if eventPlayer.conePushSource == eventPlayer:
            damageWithEnhancements(TELEKINESIS_PUSH_DAMAGE, conePushTarget)
        else:
            damage(conePushTarget, eventPlayer.conePushSource, WRESTLER_THROW_PUSH_DAMAGE)


macro minibossMutationMacro():
    # The caller has already checked that no miniboss entity exists.
    miniBossList = [eventPlayer]
    eventPlayer.isActiveMiniboss = true
    # Ham N' Hammer uses only the first two heroes.
    eventPlayer.startForcingHero(botHeroList[numbersList[NL_MINIBOSS_HERO_OFFSET + random.randint(0, 1 if zombieSetting == ZombieMode.HAM_N_HAMMER else NL_MINIBOSS_HERO_LEN - 1)]])
    eventPlayer.botBaseHealth = 2500
    eventPlayer.sizeScale *= 1.55
    eventPlayer.startForcingOutlineFor(getPlayers(Team.1), true, Color.ORANGE)
    eventPlayer.startForcingName("Contestor")
    #Skull Icon
    createIcon(getPlayers(Team.1) if not eventPlayer.botIsInitializing and not eventPlayer.isMissionBoss else [], eventPlayer.getEyePosition() + Vector.UP, Icon.SKULL, IconReeval.VISIBILITY_AND_POSITION, Color.ORANGE)
    eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())


macro auspexBonusFractionFor(target):
    (
        AUSPEX_BOSS_BONUS_DAMAGE / (1 + AUSPEX_BOSS_BONUS_DAMAGE)
        if target.isMissionBoss
        else AUSPEX_BONUS_DAMAGE / (1 + AUSPEX_BONUS_DAMAGE)
    )


def refreshBotDamageReceived():
    eventPlayer.setDamageReceived((100 - eventPlayer.botBlasterResistPct)
        * (1 - eventPlayer.botObjectiveResistFraction) / (1 - eventPlayer.botAuspexBonusFraction))


macro botStatManagementMacro():
    # Miniboss transformations can change the hero before this read.
    #!define botCurrentStatRow tmp0
    botCurrentStatRow = botDifficultyStatList.slice(
        (botHeroList.index(eventPlayer.getHero()) + 1) * BOT_STAT_ROW_SIZE, BOT_STAT_ROW_SIZE
    )
    eventPlayer.botDamageDealtPct = botCurrentStatRow[BOT_STAT_DAMAGE_DEALT]
    eventPlayer.botBiteDamage = botCurrentStatRow[BOT_STAT_BITE_DAMAGE]
    #Re-calibrate bite damage
    eventPlayer.botBiteDamage *= 100 / eventPlayer.botDamageDealtPct
    eventPlayer.botBiteDuration = botCurrentStatRow[BOT_STAT_BITE_DURATION]
    #Range from 0 to 1 in terms of throttle
    eventPlayer.botThrottleSpeed = botCurrentStatRow[BOT_STAT_THROTTLE]
    eventPlayer.setDamageDealt(eventPlayer.botDamageDealtPct)
    eventPlayer.botBlasterResistPct = 0
    if eventPlayer.botAuspexExpiry:
        # Initialization can turn a live marked zombie into a boss or miniboss.
        applyBotAuspexFraction()
    else:
        refreshBotDamageReceived()
    eventPlayer.movementSpeedScale = 1
    eventPlayer.setMoveSpeed(100 + ((len(getDeadPlayers(Team.1).filter(lambda player: player.rescueTimeRemaining <= 0))) * 3))
    eventPlayer.setJumpVerticalSpeed(100)
    eventPlayer.setHealingReceived(100)
    eventPlayer.setProjectileSpeed(100)
    eventPlayer.setProjectileGravity(100)
    eventPlayer.botKnockbackScale = 1
    eventPlayer.setKnockbackReceived(100)
    if eventPlayer.getHero() == Hero.REINHARDT:
        eventPlayer.botKnockbackScale = 0.7
        applyBotKnockbackScale()
    elif eventPlayer.getHero() == Hero.MERCY:
        eventPlayer.setProjectileSpeed(75 if eventPlayer.isMissionBoss else 20)
    elif eventPlayer.getHero() == Hero.ILLARI:
        eventPlayer.setKnockbackDealt(25)
    elif eventPlayer.getHero() == Hero.WINSTON:
        eventPlayer.sizeScale *= 0.7
        eventPlayer.botSmolderAnger = 2
        eventPlayer.startScalingBarriers(eventPlayer.sizeScale)
    elif eventPlayer.getHero() in [Hero.ANA, Hero.KIRIKO]:
        eventPlayer.setProjectileGravity(500)
    elif eventPlayer.getHero() == Hero.SIGMA:
        eventPlayer.setProjectileSpeed(50 * eventPlayer.sizeScale)
        eventPlayer.setPrimaryFireEnabled(true)
    elif eventPlayer.getHero() == Hero.MAUGA:
        eventPlayer.setKnockbackDealt(120)
    elif eventPlayer.getHero() == Hero.HAZARD:
        chaseAtRate(eventPlayer.botAbilityCooldown, 0, 1)
    elif eventPlayer.getHero() == Hero.ANRAN:
        eventPlayer.setKnockbackDealt(150)


macro mutationsMacro():
    #Zombies have a chance to mutate. Bosses cannot mutate
    if availableMutationList and not eventPlayer.isMissionBoss and (random.uniform(0, 100) < (100 if challengeSetting in [Challenge.RANDOM_ABILITIES, Challenge.PANDORAS_BOX] else createWorkshopSettingFloat("Mutations", "Chance to mutate percentage", 25, 0, 100))):
        eventPlayer.botMutationId = random.choice(availableMutationList)
        # botMutationOutlineColor: outline color; every enabled mutation assigns it before the capture below.
        #Speed
        if eventPlayer.botMutationId == 1:
            eventPlayer.movementSpeedScale *= 1.5
            applyScaledMoveSpeed()
            #!define botMutationOutlineColor tmp2
            botMutationOutlineColor = Color.PURPLE
        #Size Growth
        elif eventPlayer.botMutationId == 2:
            eventPlayer.sizeScale *= 1.5
            eventPlayer.botBaseHealth *= eventPlayer.sizeScale
            botMutationOutlineColor = Color.VIOLET
        #Size Reduction
        elif eventPlayer.botMutationId == 3:
            eventPlayer.sizeScale *= 0.6
            eventPlayer.botBaseHealth *= eventPlayer.sizeScale
            botMutationOutlineColor = Color.ROSE
        #Radioactive
        elif eventPlayer.botMutationId == 4:
            eventPlayer.botBiteDuration *= 1.5
            botMutationOutlineColor = Color.LIME_GREEN
        #Heavy
        else:
            eventPlayer.botKnockbackScale *= 0.5
            applyBotKnockbackScale()
            #Scale move speed
            eventPlayer.movementSpeedScale *= eventPlayer.botKnockbackScale
            applyScaledMoveSpeed()
            #Scale health
            eventPlayer.botBaseHealth /= eventPlayer.botKnockbackScale
            botMutationOutlineColor = Color.BLACK
        # Index 0 is reserved for unmutated bots.
        eventPlayer.startForcingName(["None", "SPEED", "XL", "XS", "Radioactive", "Heavy"][eventPlayer.botMutationId])
        #Capture the color so later scratch writes cannot change this persistent outline.
        eventPlayer.startForcingOutlineFor(getPlayers(Team.1), true, evalOnce(botMutationOutlineColor))
    else:
        eventPlayer.botMutationId = 0

        #Default ouline for players
        eventPlayer.stopForcingOutlineFor(getPlayers(Team.1))
        eventPlayer.stopForcingName()


macro botEntityManagementMacro():
    if eventPlayer.botConfiguredHero != eventPlayer.getHero() or eventPlayer.isMissionBoss:
        eventPlayer.botConfiguredHero = eventPlayer.getHero()
        #Destroy all current hero effects and texts
        for eventPlayer.visualCleanupIndex in range(len(eventPlayer.botVisualEntityIdList)):
            destroyEffect(eventPlayer.botVisualEntityIdList[eventPlayer.visualCleanupIndex])
            wait()
        eventPlayer.explosionInnerColor = Color.YELLOW
        eventPlayer.explosionOuterColor = Color.ORANGE
        eventPlayer.botVisualEntityIdList = []
        if eventPlayer.getHero() == Hero.ROADHOG:
            eventPlayer.setHealingReceived(30)
            if eventPlayer.isMissionBoss:
                #Gas Projectile 1
                createEffect(getPlayers(Team.1) if eventPlayer.botGasProjectilePosition != null else [], Effect.BAD_AURA, Color.LIME_GREEN, eventPlayer.botGasProjectilePosition, 0.4 * eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
                #Gas Projectile 2
                createEffect(getPlayers(Team.1) if eventPlayer.botGasProjectilePosition != null else [], Effect.GOOD_AURA, Color.LIME_GREEN, eventPlayer.botGasProjectilePosition, 0.2 * eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
                #Gas Clouds
                # botGasVisualIndex: gas-cloud visual index, to create each cloud and ring with a captured array index.
                #!define botGasVisualIndex tmp0
                for botGasVisualIndex in range(3):
                    #Cloud Effect
                    createEffect(getPlayers(Team.1) if eventPlayer.botGasPositionList[evalOnce(botGasVisualIndex)] != null else [], Effect.CLOUD, Color.LIME_GREEN, eventPlayer.botGasPositionList[evalOnce(botGasVisualIndex)], eventPlayer.botGasRadiusList[evalOnce(botGasVisualIndex)] + 2, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                    eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
                    #Cloud Effect ring
                    createEffect(getPlayers(Team.1) if eventPlayer.botGasPositionList[evalOnce(botGasVisualIndex)] != null else [], Effect.RING, Color.LIME_GREEN, eventPlayer.botGasPositionList[evalOnce(botGasVisualIndex)], eventPlayer.botGasRadiusList[evalOnce(botGasVisualIndex)] + 1, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                    eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
            else:
                #Roadhog toxic cloud
                createEffect(getPlayers(Team.1) if eventPlayer.botGasCloudTimeRemaining else [], Effect.CLOUD, Color.LIME_GREEN, eventPlayer, 10 * eventPlayer.sizeScale + 2.5, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
        elif eventPlayer.getHero() == Hero.RAMATTRA:
            createEffect(playerTargetList if not eventPlayer.botNanomancerPhase and eventPlayer.isAlive() and eventPlayer.botTarget and distance(eventPlayer, eventPlayer.botTarget) < NANOMANCER_NEMESIS_RADIUS * eventPlayer.sizeScale else [], Effect.BAD_AURA, Color.PURPLE, eventPlayer, eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
            createEffect(playerTargetList if eventPlayer.botNanomancerPhase and eventPlayer.isAlive() else [], Effect.RING, Color.RED, eventPlayer, NANOMANCER_NEMESIS_RADIUS * eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
        elif eventPlayer.getHero() == Hero.MERCY:
            #Mercy tentacle
            createBeam(getPlayers(Team.1) if eventPlayer.botTentacleTargetPosition != 0 else [], Beam.BAD, slimerTentacleOrigin(), eventPlayer.botTentaclePosition, Color.LIME_GREEN, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
            #Tentacle sound effect
            createEffect(getPlayers(Team.1) if eventPlayer.botTentacleTargetPosition != 0 else [], Effect.ENERGY_SOUND, null, eventPlayer.botTentaclePosition, 400, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
            #Tentacle end visual effect
            createEffect(getPlayers(Team.1) if eventPlayer.botTentacleTargetPosition != 0 else [], Effect.GOOD_AURA, Color.LIME_GREEN, eventPlayer.botTentaclePosition, 0.1, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
            #Boss only
            if eventPlayer.isMissionBoss:
                #Ultimate lift aura
                createEffect(getPlayers(Team.1).filter(lambda player: player.isInViewAngle(eventPlayer.getPosition(), 60)) if eventPlayer.isUsingUltimate() else [], Effect.GOOD_AURA, Color.BLACK, eventPlayer.getPosition(), 12 * eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
                eventPlayer.startForcingHero(Hero.EMRE)
        elif eventPlayer.getHero() == Hero.WRECKING_BALL:
            #Ground strike location
            createEffect(getPlayers(Team.1) if eventPlayer.botIsStrikerStrikeActive else [], Effect.RING, Color.TEAM_2, raycastHitPosition(eventPlayer.getPosition(), eventPlayer.getPosition() + offsetDownHundredConst, null, null, false) if eventPlayer.botIsStrikerStrikeActive else offsetDownHundredConst, 1 * eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
            eventPlayer.setMaxAmmo(0, 40)
        elif eventPlayer.getHero() == Hero.REAPER:
            if eventPlayer.isActiveMiniboss and zombieSetting != ZombieMode.CLASSIC_ZSMM:
                eventPlayer.startForcingHero(Hero.JETPACK_CAT)
                eventPlayer.setMoveSpeed(90 * eventPlayer.movementSpeedScale)
                eventPlayer.disableEnvironmentCollision(false)
            #Boss Only
            if eventPlayer.isMissionBoss:
                #Using Wraith Form
                createEffect(getPlayers(Team.1).filter(lambda player: player.isInViewAngle(eventPlayer.getPosition(), 60)) if eventPlayer.isUsingAbility1() else [], Effect.BAD_AURA, Color.GRAY, eventPlayer.getPosition(), 12 * eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
                #Using Wraith Form
                createEffect(getPlayers(Team.1) if eventPlayer.isUsingAbility1() else [], Effect.CLOUD, Color.WHITE, eventPlayer, 12 * eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
        elif eventPlayer.getHero() in [Hero.PHARAH, Hero.ILLARI]:
            createEffect(getPlayers(Team.1) if eventPlayer.botChargeVisualScale else [], Effect.GOOD_AURA, Color.BLUE if eventPlayer.getHero() == Hero.PHARAH else Color.ORANGE, eventPlayer, eventPlayer.botChargeVisualScale * eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
        elif eventPlayer.getHero() == Hero.SIGMA:
            createEffect(getPlayers(Team.1) if eventPlayer.isUsingAbility1() else [], Effect.CLOUD, Color.TURQUOISE, eventPlayer.botTarget.getEyePosition(), 4, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
        elif eventPlayer.getHero() == Hero.WINSTON:
            #Charging attack effect
            createEffect(getPlayers(Team.1) if eventPlayer.isAlive() and not eventPlayer.isMissionBoss and eventPlayer.botSmolderState <= 1 else [], Effect.GOOD_AURA, Color.RED, eventPlayer, eventPlayer.botSmolderAnger * eventPlayer.sizeScale, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
            #Boss only
            if eventPlayer.isMissionBoss:
                #Darkness visual
                createEffect(getPlayers(Team.1) if isSmolderEventActive else [], Effect.BAD_AURA, Color.BLACK, localPlayer.getEyePosition() + localPlayer.getFacingDirection() * 30, 200, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
                # Only the distance is fixed. The aura follows each viewer's eyes and facing.
                createEffect(getPlayers(Team.1) if isSmolderEventActive else [], Effect.BAD_AURA, Color.RED, localPlayer.getEyePosition() + localPlayer.getFacingDirection() * evalOnce(33 + random.uniform(-0.5, 0.5)), 200, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
                eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())
        elif eventPlayer.getHero() == Hero.DOOMFIST:
            #Meteor strike/Seismic Slam location
            createEffect(getPlayers(Team.1) if eventPlayer.isUsingUltimate() or eventPlayer.isUsingAbility1() else [], Effect.RING, Color.ORANGE, raycastHitPosition(eventPlayer.getPosition(), eventPlayer.getPosition() + offsetDownHundredConst, null, null, false) if eventPlayer.isUsingUltimate() or eventPlayer.isUsingAbility1() else offsetDownHundredConst, 2, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            eventPlayer.botVisualEntityIdList.append(getLastCreatedEntity())


# Synchronous input for the shared HUD; its color is evaluated only when the HUD is created.
#!define remainingObjectivesHudColor tmp2

macro globalObjectiveEntityManagementMacro():
    objectiveValue = currentObjectiveType
    #Destroy all current objective effects and texts
    for objectiveVisualCleanupIndex in range(len(objectiveEntityIdList)):
        # Only this iteration's ID is scratch; the phase-owned loop index must survive wait().
        # Re-read the ID each iteration and consume it in all six deletion actions before yielding.
        #!define objectiveVisualCleanupId tmp0
        objectiveVisualCleanupId = objectiveEntityIdList[objectiveVisualCleanupIndex]
        destroyProgressBarHud(objectiveVisualCleanupId)
        destroyProgressBarInWorldText(objectiveVisualCleanupId)
        destroyEffect(objectiveVisualCleanupId)
        destroyHudText(objectiveVisualCleanupId)
        destroyIcon(objectiveVisualCleanupId)
        destroyInWorldText(objectiveVisualCleanupId)
        wait()
    objectiveEntityIdList = []
    #Capture Point/Extraction Point
    if objectiveValue == ObjectiveType.SHOWDOWN:
        #Extraction Point
        if not objectivesRemaining:
            #Extraction distance
            createInWorldText(getPlayers(Team.1).exclude(objectivePlayerList), "Distance: {0}m".format(magnitude((currentObjectivePosition - localPlayer) * vect(1, currentObjectivePosition.y - localPlayer.getEyePosition().y >= 2, 1))), currentObjectivePosition, 1, Clip.NONE, WorldTextReeval.VISIBILITY_AND_STRING, Color.SKY_BLUE, SpecVisibility.NEVER)
            objectiveEntityIdList.append(getLastCreatedText())
            #Extraction zone dome
            createEffect(getLivingPlayers(Team.1) if extractionZoneRad < 200 else [], Effect.SPHERE, Color.LIME_GREEN, currentObjectivePosition, extractionZoneRad, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            objectiveEntityIdList.append(getLastCreatedEntity())
            # Capture the three extraction light-shaft heights in their original order.
            #!define extractionLightShaftHeight tmp0
            for extractionLightShaftHeight in range(-2, 70, 24):
                createEffect(getPlayers(Team.1), Effect.LIGHT_SHAFT, Color.SKY_BLUE, currentObjectivePosition + extractionLightShaftHeight * Vector.UP, objectiveRad, EffectReeval.VISIBILITY)
                objectiveEntityIdList.append(getLastCreatedEntity())
            #Extraction icon
            createIcon(getPlayers(Team.1).exclude(objectivePlayerList), currentObjectivePosition + Vector.UP, Icon.ARROW_DOWN, IconReeval.VISIBILITY, Color.SKY_BLUE)
            objectiveEntityIdList.append(getLastCreatedEntity())
            #Extraction text
            createInWorldText(getPlayers(Team.1).exclude(objectivePlayerList), "GET TO THE EXTRACTION POINT", currentObjectivePosition + 5 * Vector.UP, 3, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, Color.SKY_BLUE)
            objectiveEntityIdList.append(getLastCreatedText())
        #Standoff
        else:
            #Objective distance
            createInWorldText(getPlayers(Team.1).exclude(objectivePlayerList), "Distance: {0}m".format(distance(localPlayer, currentObjectivePosition)), currentObjectivePosition, 1, Clip.NONE, WorldTextReeval.VISIBILITY_STRING_AND_COLOR, objectiveColor, SpecVisibility.NEVER)
            objectiveEntityIdList.append(getLastCreatedText())
            #Zone Ring
            createEffect(localPlayer.filter(lambda _: localPlayer.getPosition().y > currentObjectivePosition.y + 4), Effect.RING, objectiveColor, currentObjectivePosition, objectiveRad)
            objectiveEntityIdList.append(getLastCreatedEntity())
            #Zone Ring
            createEffect(getPlayers(Team.1), Effect.RING, objectiveColor, vect(currentObjectivePosition.x, localPlayer.getPosition().y, currentObjectivePosition.z), objectiveRad)
            objectiveEntityIdList.append(getLastCreatedEntity())
            #Objective boundary (Light Shaft)
            createEffect(objectivePlayerList, Effect.LIGHT_SHAFT, objectiveColor, currentObjectivePosition + -30 * Vector.UP, objectiveRad)
            objectiveEntityIdList.append(getLastCreatedEntity())
            #Objective beacon
            createEffect(getPlayers(Team.1) if objectivePlayerList else [], Effect.LIGHT_SHAFT, objectiveColor, currentObjectivePosition + -10 * Vector.UP, objectiveRad / 20)
            objectiveEntityIdList.append(getLastCreatedEntity())
            #Objective icon
            createIcon(getPlayers(Team.1).exclude(objectivePlayerList), currentObjectivePosition + Vector.UP, Icon.ARROW_DOWN, IconReeval.VISIBILITY_AND_COLOR, objectiveColor)
            objectiveEntityIdList.append(getLastCreatedEntity())
            #Capture percentage text
            createInWorldText(objectivePlayerList, "CAPTURE PERCENTAGE: {0}%".format(floor(showdownCapturePercent)), currentObjectivePosition + Vector.UP, 2, Clip.NONE, WorldTextReeval.VISIBILITY_STRING_AND_COLOR, objectiveColor)
            objectiveEntityIdList.append(getLastCreatedText())
            #Capture percentage hud text
            hudText(getPlayers(Team.1), "Capture Percentage: {0}%".format(floor(showdownCapturePercent)), "Objectives remaining: {0}".format(objectivesRemaining), "{0} {2}".format("Allies: {0}".format(len(objectivePlayerList)) if objectivePlayerList else [], null, "Foes: {0}".format(len(showdownContestingZombieList)) if showdownContestingZombieList else []), HudPosition.TOP, 1, objectiveColor, objectiveColor, objectiveColor, HudReeval.VISIBILITY_STRING_AND_COLOR)
            objectiveEntityIdList.append(getLastCreatedText())
    #Bosses
    elif objectiveValue == ObjectiveType.BOSSES:
        #Objectives remaining hud text
        hudSubheader(getPlayers(Team.1), "Objectives Remaining: {0}".format(objectivesRemaining) if objectiveTypeSetting != ObjectiveType.BIOMORPHING else "Giant Zombies Remaining: {0}".format(objectivesRemaining), HudPosition.TOP, 1, Color.RED, HudReeval.VISIBILITY)
        objectiveEntityIdList.append(getLastCreatedText())
        #Boss icon
        createIcon(getPlayers(Team.1) if not isObjectiveComplete else [], missionBossActor.getEyePosition() + Vector.UP if bossesStateList else currentObjectivePosition, Icon.SKULL, IconReeval.VISIBILITY_AND_POSITION, Color.RED)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Boss Distance
        createInWorldText(getPlayers(Team.1).filter(lambda player: not isObjectiveComplete and (not bossesStateList or not player in missionBossActor.botPotentialTargetList)), "Distance: {0}m".format(distance(localPlayer, missionBossActor if bossesStateList else currentObjectivePosition)), missionBossActor.getPosition() if bossesStateList else currentObjectivePosition, 1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, Color.RED, SpecVisibility.NEVER)
        objectiveEntityIdList.append(getLastCreatedText())
    #Biomoprhing
    elif objectiveValue == ObjectiveType.BIOMORPHING:
        #Global progress bar
        hudText(getPlayers(Team.1), "{0} | {1}%".format(biomorphingGoalText, floor(biomorphingCapturePercent)), "Objectives remaining: {0}".format(objectivesRemaining), null, HudPosition.TOP, 1, biomorphingGoalColor, objectiveColor, null, HudReeval.VISIBILITY_STRING_AND_COLOR)
        objectiveEntityIdList.append(getLastCreatedText())
        #Collection type text
        hudSubheader(localPlayer.filter(lambda _: localPlayer.biomorphingResourceAmount > 0), "Turn in your health at the deposit area" if biomorphingGoalQueueList[0] == 3 else "You have a zombie {0}".format(biomorphingResourceNameList[localPlayer.biomorphingResourceType]), HudPosition.TOP, 2, biomorphingResourceColorList[localPlayer.biomorphingResourceType], HudReeval.VISIBILITY_STRING_AND_COLOR)
        objectiveEntityIdList.append(getLastCreatedText())
        #Collection site icon
        createIcon(getPlayers(Team.1).filter(lambda player: player.biomorphingResourceAmount > 0 and not player in objectivePlayerList), currentObjectivePosition + Vector.UP, Icon.ARROW_DOWN, IconReeval.VISIBILITY, objectiveColor)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Collection site ring
        createEffect(getPlayers(Team.1), Effect.RING, Color.WHITE, currentObjectivePosition + Vector.DOWN, objectiveRad, EffectReeval.VISIBILITY)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Biowaste deposit site boundary (Light Shaft)
        createEffect(objectivePlayerList, Effect.LIGHT_SHAFT, biomorphingResourceColorList[localPlayer.biomorphingResourceType], currentObjectivePosition + -2 * Vector.UP, objectiveRad, EffectReeval.VISIBILITY_AND_COLOR)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Depositing resources progress bar
        createProgressBarInWorldText(localPlayer.filter(lambda x: x in objectivePlayerList), ceil(localPlayer.getNormalizedHealth() * 100) if biomorphingGoalQueueList[0] == 3 else localPlayer.biomorphingResourceAmount / BIOMORPHING_RESOURCE_AMOUNT * 100, "Depositing Biowaste...", updateEveryFrame(localPlayer.getEyePosition() + (directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() + 15))) if localPlayer in objectivePlayerList else evalOnce(localPlayer.getPosition()), 1, Clip.NONE, biomorphingResourceColorList[localPlayer.biomorphingResourceType], Color.WHITE, ProgressWorldTextReeval.VISIBILITY_POSITION_VALUES_AND_COLOR, SpecVisibility.NEVER)
        objectiveEntityIdList.append(getLastCreatedText())
        #Collection site distance (or closest resource distance)
        createInWorldText(localPlayer.filter(lambda x: not x in objectivePlayerList and (localPlayer.biomorphingResourceAmount > 0 or biomorphingResourcePositionList)), "Distance: {0}m".format(distance(currentObjectivePosition if localPlayer.biomorphingResourceAmount > 0 else sorted(biomorphingResourcePositionList, lambda x: angleBetweenVectors(directionTowards(localPlayer.getEyePosition(), x), localPlayer.getFacingDirection()))[0], localPlayer)), currentObjectivePosition if localPlayer.biomorphingResourceAmount > 0 else sorted(biomorphingResourcePositionList, lambda x: angleBetweenVectors(directionTowards(localPlayer.getEyePosition(), x), localPlayer.getFacingDirection()))[0], 1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, Color.WHITE, SpecVisibility.NEVER)
        objectiveEntityIdList.append(getLastCreatedText())
    #Survivor Rescue
    elif objectiveValue == ObjectiveType.SURVIVOR_RESCUE:
        #Extraction site light shaft 2
        createEffect(getPlayers(Team.1), Effect.LIGHT_SHAFT, Color.VIOLET, currentObjectivePosition + -2 * Vector.UP, 5, EffectReeval.VISIBILITY)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Objectives remaining text
        remainingObjectivesHudColor = Color.VIOLET
        createRemainingObjectivesHud()
        #Objective icon
        createIcon(getPlayers(Team.1).filter(lambda player: distance(player, rescueSurvivor[0]) < objectiveRad and distance(player, currentObjectivePosition) > 5), currentObjectivePosition + Vector.UP, Icon.ARROW_DOWN, IconReeval.VISIBILITY_AND_POSITION, Color.VIOLET)
        objectiveEntityIdList.append(getLastCreatedEntity())
    #Killzone
    elif objectiveValue == ObjectiveType.KILL_ZONE:
        #Kill Zone Progress Bar
        progressBarHud(getPlayers(Team.1), killZoneEliminationScore / ELIMINATIONS_NEEDED_PER_OBJECTIVE * 100, "Kill Zone Elimination Progress", HudPosition.TOP, 2, Color.RED, Color.RED, ProgressHudReeval.VISIBILITY_AND_VALUES)
        objectiveEntityIdList.append(getLastCreatedText())
        #Objectives Remaining Hud Text
        remainingObjectivesHudColor = Color.RED
        createRemainingObjectivesHud()
        #Objective distance
        createInWorldText(getPlayers(Team.1).filter(lambda player: distance(player, killZoneCenter) > objectiveRad), "Distance: {0}m".format(distance(localPlayer, killZoneCenter) - objectiveRad), killZoneCenter, 1, Clip.NONE, WorldTextReeval.VISIBILITY_AND_STRING, Color.RED, SpecVisibility.NEVER)
        objectiveEntityIdList.append(getLastCreatedText())
        #Objective icon
        createIcon(getPlayers(Team.1).filter(lambda player: distance(player, killZoneCenter) > objectiveRad), killZoneCenter + Vector.UP, Icon.ARROW_DOWN, IconReeval.VISIBILITY, Color.RED)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Kill Zone Sphere
        createEffect(getPlayers(Team.1).filter(lambda player: distance(player, killZoneCenter) > objectiveRad), Effect.SPHERE, Color.GRAY, killZoneCenter, objectiveRad, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        objectiveEntityIdList.append(getLastCreatedEntity())
        # Build the boundary at the viewer's feet using their explicit world position.
        createEffect(getPlayers(Team.1), Effect.RING, Color.RED, vect(killZoneCenter.x, localPlayer.getPosition().y, killZoneCenter.z), sqrt(objectiveRad ** 2 - (localPlayer.getPosition().y - killZoneCenter.y) ** 2), EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Kill Zone light shaft
        createEffect(getPlayers(Team.1).filter(lambda player: distance(player, killZoneCenter) < objectiveRad), Effect.LIGHT_SHAFT, Color.RED, vect(killZoneCenter.x, localPlayer.getPosition().y - 29, killZoneCenter.z), sqrt(objectiveRad ** 2 - (localPlayer.getPosition().y - killZoneCenter.y) ** 2), EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        objectiveEntityIdList.append(getLastCreatedEntity())
    #Zombie Egg
    elif objectiveValue == ObjectiveType.ZOMBIE_EGG:
        #Objectives Remaining Hud Text
        remainingObjectivesHudColor = Color.LIME_GREEN
        createRemainingObjectivesHud()
        #Objective distance
        createInWorldText(getPlayers(Team.1), "Destroy: {0}m".format(distance(localPlayer, currentObjectivePosition)), currentObjectivePosition, 1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, Color.LIME_GREEN, SpecVisibility.NEVER)
        objectiveEntityIdList.append(getLastCreatedText())
        #Objective icon
        createIcon(getPlayers(Team.1), currentObjectivePosition + Vector.UP, Icon.RADIOACTIVE, IconReeval.VISIBILITY_AND_POSITION, Color.LIME_GREEN)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Egg visual
        createEffect(getPlayers(Team.1) if missionBossActor else [], Effect.SPHERE, Color.LIME_GREEN, currentObjectivePosition, 2.5 + abs(0.5 * (sin(0.5 * getTotalTimeElapsed()))), EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Egg toxic gas visual (stationary)
        createEffect(getPlayers(Team.1), Effect.CLOUD, Color.LIME_GREEN, currentObjectivePosition + Vector.DOWN, 25, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        objectiveEntityIdList.append(getLastCreatedEntity())
    #Satellite Uplink
    elif objectiveValue == ObjectiveType.SATELLITE_UPLINK:
        #Capture percentage hud text
        hudText(getPlayers(Team.1), "{0}% | {1}% | {2}%".format(floor(satelliteTerminalProgressList[0]), floor(satelliteTerminalProgressList[1]), floor(satelliteTerminalProgressList[2])), "Objectives remaining: {0}".format(objectivesRemaining), [], HudPosition.TOP, 1, objectiveColor, objectiveColor, objectiveColor, HudReeval.VISIBILITY_AND_STRING)
        objectiveEntityIdList.append(getLastCreatedText())
        #Fixing terminal light shaft
        createEffect(objectivePlayerList, Effect.LIGHT_SHAFT, objectiveColor, sorted(satelliteTerminalPositionList, lambda x: distance(localPlayer, x))[0] + -2 * Vector.UP, objectiveRad, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
        objectiveEntityIdList.append(getLastCreatedEntity())
        #Current terminal repair percentage
        createInWorldText(objectivePlayerList, "{0}%".format(floor(satelliteTerminalProgressList[satelliteTerminalPositionList.index(sorted(satelliteTerminalPositionList, lambda x: distance(localPlayer, x))[0])])), updateEveryFrame(localPlayer.getEyePosition() + ((directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() + 15)) * 200)), 2, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, objectiveColor)
        objectiveEntityIdList.append(getLastCreatedText())
        #Terminal effects
        # satelliteTerminalVisualIndex: terminal index, to create its icon, repair ring, screen and distance text.
        #!define satelliteTerminalVisualIndex tmp0
        for satelliteTerminalVisualIndex in range(len(satelliteTerminalProgressList)):
            #Terminal icon
            createIcon(getPlayers(Team.1).filter(lambda player: distance(player, satelliteTerminalPositionList[evalOnce(satelliteTerminalVisualIndex)]) > objectiveRad) if satelliteTerminalProgressList[evalOnce(satelliteTerminalVisualIndex)] < 100 else [], satelliteTerminalPositionList[evalOnce(satelliteTerminalVisualIndex)] + Vector.UP, Icon.BOLT, IconReeval.VISIBILITY_AND_POSITION, objectiveColor)
            objectiveEntityIdList.append(getLastCreatedEntity())
            #Terminal repair area ring
            createEffect(getPlayers(Team.1), Effect.RING, objectiveColor, satelliteTerminalPositionList[evalOnce(satelliteTerminalVisualIndex)], objectiveRad, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            objectiveEntityIdList.append(getLastCreatedEntity())
            #Terminal "screen" light shaft
            createEffect(getPlayers(Team.1), Effect.LIGHT_SHAFT, objectiveColor, satelliteTerminalPositionList[evalOnce(satelliteTerminalVisualIndex)] + directionTowards(satelliteTerminalPositionList[evalOnce(satelliteTerminalVisualIndex)], currentObjectivePosition) * objectiveRad * 0.8 - offsetUpOneAndHalfConst, 0.25, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
            objectiveEntityIdList.append(getLastCreatedEntity())
            #Objective distance
            createInWorldText(getPlayers(Team.1).filter(lambda player: distance(player, satelliteTerminalPositionList[evalOnce(satelliteTerminalVisualIndex)]) > objectiveRad) if satelliteTerminalProgressList[evalOnce(satelliteTerminalVisualIndex)] < 100 else [], "Distance: {0}m".format(distance(localPlayer, satelliteTerminalPositionList[evalOnce(satelliteTerminalVisualIndex)])), satelliteTerminalPositionList[evalOnce(satelliteTerminalVisualIndex)], 1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, objectiveColor, SpecVisibility.NEVER)
            objectiveEntityIdList.append(getLastCreatedText())


def createRemainingObjectivesHud():
    # Synchronous only: register this HUD's ID immediately, without waits or other text creation.
    # Reevaluate visibility only; the initial scratch color must never become a live HUD dependency.
    hudSubheader(getPlayers(Team.1), "Objectives Remaining: {0}".format(objectivesRemaining), HudPosition.TOP, 1, remainingObjectivesHudColor, HudReeval.VISIBILITY)
    objectiveEntityIdList.append(getLastCreatedText())


def setDifficulty():
    @Name "setDifficulty"

    difficultySetting = len(getPlayers(Team.1).filter(lambda player: player.hasSpawned()))
    if challengeSetting < Challenge.INSANITY and getTotalTimeElapsed() >= 100:
        smallMessage(getPlayers(Team.1), " Difficulty adjusted for player count, change affects new zombies. ")
    # Player counts 0, 3 and 4 use Expert. The last entry covers all counts from 5 upward.
    botDifficultyStatList = numbersList.slice(
        NL_BOT_STATS_INSANITY_OFFSET if challengeSetting >= Challenge.INSANITY else [
            NL_BOT_STATS_EXPERT_OFFSET, NL_BOT_STATS_NORMAL_OFFSET, NL_BOT_STATS_HARD_OFFSET,
            NL_BOT_STATS_EXPERT_OFFSET, NL_BOT_STATS_EXPERT_OFFSET, NL_BOT_STATS_LEGENDARY_OFFSET,
        ][min(difficultySetting, Difficulty.LEGENDARY)],
        NL_BOT_STAT_TABLE_LEN
    )


def setPrematchTimer():
    @Name "setPrematchTimer"

    #Cancel if hidden timer has not been set
    if not pregameCountdown:
        return
    if isVoting and not eventPlayer.isPregameVoting:
        if getMatchTime() > 5 + pregamePreparationDuration and getPlayers(Team.1).all(lambda player: not player.isPregameVoting and player.pregameState > PregameState.SELECTING_HERO):
            setMatchTime(5 + pregamePreparationDuration)
        elif getMatchTime() > 20 + pregamePreparationDuration and len(getPlayers(Team.1).filter(lambda player: not player.isPregameVoting and player.pregameState > PregameState.SELECTING_HERO)) == len(getPlayers(Team.1).filter(lambda player: player.isPlayerActive)):
            setMatchTime(20 + pregamePreparationDuration)
    elif isVoting or eventPlayer.pregameState < PregameState.READY:
        setMatchTime(pregameCountdown)
    else:
        shortenPrematchTimer()


def shortenPrematchTimer():
    @Name "shortenPrematchTimer"

    # Shared by END VOTING and player menu updates; no event-player context is required.
    if getMatchTime() > 10 and getPlayers(Team.1).all(lambda player: player.pregameState == PregameState.READY):
        setMatchTime(15)
        wait()
        setMatchTime(10)
    elif getMatchTime() > 20 and len(getPlayers(Team.1).filter(lambda player: player.pregameState == PregameState.READY)) == len(getPlayers(Team.1).filter(lambda player: player.isPlayerActive)):
        setMatchTime(20)


def enableDisableAbilities():
    @Name "enableDisableAbilities"

    if isPregameSetup:
        eventPlayer.disableHeroHud()
        eventPlayer.setPrimaryFireEnabled(false)
        eventPlayer.setSecondaryFireEnabled(false)
        eventPlayer.setAbility1Enabled(false)
        eventPlayer.setAbility2Enabled(false)
        eventPlayer.setUltEnabled(false)
        eventPlayer.setMeleeEnabled(false)
    else:
        eventPlayer.setPrimaryFireEnabled(true)
        eventPlayer.setSecondaryFireEnabled(true)
        eventPlayer.setAbility1Enabled(true)
        eventPlayer.setAbility2Enabled(true)
        eventPlayer.setUltEnabled(true)
        eventPlayer.setMeleeEnabled(true)
        eventPlayer.enableHeroHud()


def playObjectiveCompletionSound():
    # Kill Zone's center can move during the objective.
    playEffect(
        getPlayers(Team.1), DynamicEffect.RING_EXPLOSION_SOUND, null,
        killZoneCenter if currentObjectiveType == ObjectiveType.KILL_ZONE else currentObjectivePosition,
        200
    )


macro isStandardMissionObjective():
    abs(currentObjectiveType - (ObjectiveType.SHOWDOWN + ObjectiveType.SATELLITE_UPLINK) / 2) <= (ObjectiveType.SATELLITE_UPLINK - ObjectiveType.SHOWDOWN) / 2


def markObjectiveComplete():
    isObjectiveComplete = true
    incompleteObjectiveType = ObjectiveType.NO_PREFERENCE


def objectivesManagement():
    @Name "objectivesManagement"

    if isGameplayActive:
        objectivePlayerList = []
        objectiveProgress = 0
        isSmolderEventActive = false
        objectiveNextCheckpoint = 0
        isBiomorphingGoalPending = false
        # Keep each objective's sound in its original order relative to the visual effects.
        if currentObjectiveType == ObjectiveType.SHOWDOWN:
            playShowdownRing()
            playObjectiveCompletionSound()
        elif currentObjectiveType in [ObjectiveType.BIOMORPHING, ObjectiveType.SURVIVOR_RESCUE]:
            playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.GREEN if currentObjectiveType == ObjectiveType.BIOMORPHING else Color.VIOLET, currentObjectivePosition, objectiveRad)
            playObjectiveCompletionSound()
        elif currentObjectiveType == ObjectiveType.KILL_ZONE:
            playObjectiveCompletionSound()
            playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.RED, killZoneCenter, objectiveRad * 2)
        elif currentObjectiveType == ObjectiveType.ZOMBIE_EGG:
            playObjectiveCompletionSound()
            playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.LIME_GREEN, currentObjectivePosition, objectiveRad * 2)
            playEffect(getPlayers(Team.1), DynamicEffect.BAD_EXPLOSION, Color.LIME_GREEN, currentObjectivePosition, 3)
        elif currentObjectiveType == ObjectiveType.SATELLITE_UPLINK:
            playObjectiveCompletionSound()
        # Objective IDs 1..7 are contiguous; unsupported IDs previously produced no completion message.
        if isStandardMissionObjective():
            bigMessage(getPlayers(Team.1), ["Showdown Conquered!", "Giant zombie eliminated!", "Biomorphing completed!", "The survivors have been rescued!", "The kill zone has been cleared!", "The egg has been destroyed!", "Firing sequence complete!"][currentObjectiveType - 1])
        wait()
        del objectivePositionList[0]
        refreshCurrentObjectivePosition()
        del objectiveTypeList[0]
        refreshCurrentObjectiveType()
        missionBossActor.isMissionBoss = false
        bossStateList = []
        missionBossActor = null
        satelliteLaserTarget = null
    waitQuarterSecond()
    if not objectivesRemaining:
        objectivePlayerList = []
        objectiveDescription = "Proceed to the extraction point"
        #Shrink extraction zone radius down to size of extraction point
        chaseAtRate(extractionZoneRad, 0, extractionSpeedUp)
        objectiveRad = 10
        bigMessage(getPlayers(Team.1), "Get to the extraction point!")
    else:
        # Unsupported objective IDs keep the previous description and skip the start message.
        if isStandardMissionObjective():
            objectiveDescription = ["Keep zombies away in the Showdown!", "Eliminate the boss", "Convert biowaste into powerups!", "Rescue survivors", "Clear the kill zone", "Destroy the egg", "Repair satellite control terminals"][currentObjectiveType - 1]
            bigMessage(getPlayers(Team.1), ["Proceed to the Showdown!", "Eliminate the giant zombie!", "Find the indicated material and deposit it!", "Locate survivors and bring them to the extraction site!", "Get to the kill zone and clear zombies!", "Destroy the zombie egg!", "Repair the satellite control terminals!"][currentObjectiveType - 1])
        if currentObjectiveType == ObjectiveType.SHOWDOWN:
            showdownCapturePercent = 0
            chaseAtRate(objectiveRad, max(5, showdownCapturePercent / 4), 1)
            objectiveColor = Color.ORANGE
            showdownNextCheckpoint = 25
            showdownContestingZombieList = []
        elif currentObjectiveType == ObjectiveType.BIOMORPHING:
            biomorphingCapturePercent = 0
            biomorphingResourcePositionList = []
            getAllPlayers().biomorphingResourceAmount = 0
            objectiveColor = Color.SKY_BLUE
            objectiveRad = 3.5
            biomorphingResourceColorList = [Color.BLUE, Color.TURQUOISE, Color.SKY_BLUE, Color.RED]
            biomorphingResourceNameList = ["Head", "Arm", "Leg"]
            biomorphingGoalQueueList = random.shuffle([0, 1, 2, 3])
            isBiomorphingGoalPending = true
            biomorphingNextCheckpoint = 25
        elif currentObjectiveType == ObjectiveType.SURVIVOR_RESCUE:
            rescueSurvivor = null
            objectiveRad = 10
            rescueSavedRadius = objectiveRad
        elif currentObjectiveType == ObjectiveType.KILL_ZONE:
            objectiveRad = 20
            killZoneCenter = currentObjectivePosition
            killZoneEliminationScore = 0
        elif currentObjectiveType == ObjectiveType.ZOMBIE_EGG:
            objectiveRad = 0
        elif currentObjectiveType == ObjectiveType.SATELLITE_UPLINK:
            objectiveRad = 3
            objectiveColor = Color.BLUE
            satelliteTerminalPositionList = []
            satelliteTerminalProgressList = [0, 0, 0]
            #Initial terminal spacing
            satelliteMinTerminalSpacing = 50
    #Updates global objective entities
    globalObjectiveEntityManagementMacro()
    isObjectiveComplete = false
    incompleteObjectiveType = currentObjectiveType
    if DEBUG_ENABLE_INSPECTOR:
        logToInspector(f"[objective] Started {currentObjectiveType}")


def deselectBotTarget():
    @Name "deselectBotTarget"

    eventPlayer.botTarget = null
    if not eventPlayer.botIsThrottleOverridden:
        eventPlayer.startThrottleInDirection(directionTowards(eventPlayer, eventPlayer.botLastTarget.getPosition() + normalize(worldVector(eventPlayer.botLastTarget.getThrottle(), eventPlayer.botLastTarget, Transform.ROTATION)) * -2), eventPlayer.botThrottleSpeed, Relativity.TO_WORLD, Throttle.REPLACE_EXISTING, ThrottleReeval.NONE)
    if not eventPlayer.botIsFacingOverridden:
        eventPlayer.startFacing(eventPlayer.getThrottle(), 0 if eventPlayer.botIsCrowdControlled else 100, Relativity.TO_PLAYER)


def selectTarget():
    @Name "selectTarget"

    # Event-driven selection starts asynchronously; initialize scratch in its own call.
    botTargetProbeCandidates = []
    selectBotTarget()


def selectBotTarget():
    @Name "selectBotTarget"

    if DEBUG_BOT_AI_LOGS_ACTIVE:
        debugBotTargetScans++
    
    eventPlayer.botIsSelectingTarget = true
    # botSelectionCandidateList: per-call target calculations; preserve the final snapshot below for the boss distance text.
    #!define botSelectionCandidateList tmp1
    botSelectionCandidateList = []
    #Miniboss prioritizes players on objective
    if eventPlayer.isActiveMiniboss:
        botSelectionCandidateList.append(objectivePlayerList.filter(lambda x: not x.isDummy()))
    #Prioitize dummy bots
    botSelectionCandidateList.append(playerTargetList.filter(lambda x: x.isDummy()))
    #For projectile firing heroes
    if not eventPlayer.isMissionBoss and eventPlayer.getHero() == Hero.PHARAH:
        #Players in Air
        botSelectionCandidateList.append(playerTargetList.filter(lambda x: distance(x, nearestWalkablePosition(x)) > 5))
    # Both height groups keep distance order. Reuse tmp0 for the LoS loop below.
    #!define botDistanceSortedTargets tmp0
    botDistanceSortedTargets = sorted(playerTargetList.exclude(botSelectionCandidateList), lambda x: distance(eventPlayer, x))
    botSelectionCandidateList.append(botDistanceSortedTargets.filter(lambda x: __yComponentOf__(x) - __yComponentOf__(eventPlayer) < 2.5))
    botSelectionCandidateList.append(botDistanceSortedTargets.exclude(botSelectionCandidateList))
    #Remove invisible players
    botSelectionCandidateList = botSelectionCandidateList.filter(lambda x: not x.invisibilityCount)
    #The reevaluated boss distance-text visibility reads this per-bot snapshot after this call returns.
    eventPlayer.botPotentialTargetList = botSelectionCandidateList
    # Reuse the published, ordered list. tmp1 is free after the assignment above.
    #!define botSelectionCandidateIndex tmp0
    #!define botSelectionCandidate tmp1
    for botSelectionCandidateIndex in range(len(eventPlayer.botPotentialTargetList)):
        botSelectionCandidate = eventPlayer.botPotentialTargetList[botSelectionCandidateIndex]
        # Use the cached sight check for candidates that took part in the probe.
        if (
            botSelectionCandidate in botTargetProbeVisible if botSelectionCandidate in botTargetProbeCandidates
            else isInLoS(botSelectionCandidate.getEyePosition(), eventPlayer + losOffsetConst)
        ):
            goto botTargetSearchDone
    botSelectionCandidate = null
    botTargetSearchDone:
    if DEBUG_BOT_AI_LOGS_ACTIVE and not botSelectionCandidate:
        debugBotTargetMisses++
    if eventPlayer.isAlive():
        if botSelectionCandidate:
            eventPlayer.botTarget = botSelectionCandidate
            eventPlayer.botLastTarget = eventPlayer.botTarget
            startRule(restoreDefaultFacingMovement)
        elif eventPlayer.botTarget:
            # No visible target: follow the last known target without replacing its history.
            deselectBotTarget()
    eventPlayer.botIsSelectingTarget = false


def restoreDefaultFacingMovement():
    @Name "restoreDefaultFacingMovement"
    
    if eventPlayer.botTarget:
        if not eventPlayer.botIsFacingOverridden:
            eventPlayer.startFacing(directionTowards(eventPlayer.getEyePosition(), eventPlayer.botTarget.getEyePosition()), 1500 if eventPlayer.botIsAttached else 0 if eventPlayer.botIsCrowdControlled else 100)
        if not eventPlayer.botIsThrottleOverridden:
            # Keep the movement direction live and use only the XZ distance for the stop threshold.
            eventPlayer.startThrottleInDirection(
                directionTowards(eventPlayer, eventPlayer.botTarget),
                eventPlayer.botThrottleSpeed if magnitude((eventPlayer.botTarget.getPosition() - eventPlayer) * horizontalMaskConst) > 2 * min(1, eventPlayer.sizeScale) else 0,
                Relativity.TO_WORLD
            )
    else:
        eventPlayer.startThrottleInDirection(eventPlayer.getFacingDirection(), eventPlayer.botThrottleSpeed, Relativity.TO_WORLD, Throttle.REPLACE_EXISTING, ThrottleReeval.NONE)
        faceCurrentThrottle()


def botRespawnInitialization():
    @Name "botRespawnInitialization"
    
    eventPlayer.botIsInitializing = true
    eventPlayer.botDisorientEndsAt = 0
    if eventPlayer.isMissionBoss:
        eventPlayer.disableNameplatesFor(getPlayers(Team.1))
        eventPlayer.botBaseHealth = 0
        eventPlayer.initialMaxHealth = eventPlayer.getMaxHealth()
        # Snapshot the player-count difficulty tier for this objective actor.
        eventPlayer.botObjectiveResistFraction = numbersList[NL_OBJECTIVE_RESIST_OFFSET + min(difficultySetting, Difficulty.LEGENDARY)] + ZOMBIE_EGG_BONUS_RESIST_FRACTION * (incompleteObjectiveType == ObjectiveType.ZOMBIE_EGG)
    else:
        eventPlayer.enableNameplatesFor(getPlayers(Team.1))
        eventPlayer.sizeScale = ZOMBIE_BASE_SIZE
        eventPlayer.botBaseHealth = botDifficultyStatList[(botHeroList.index(eventPlayer.getHero()) + 1) * BOT_STAT_ROW_SIZE + BOT_STAT_HEALTH]
        #Scale zombie voice lines with size
        eventPlayer.startModifyingVoicelinePitch(0.5 + (1 / (eventPlayer.sizeScale + 1)) + 0.25 * (sinDeg(getTotalTimeElapsed() * evalOnce(random.uniform(360, 720)))))
    eventPlayer.stopForcingButton(Button.CROUCH)
    eventPlayer.stopForcingButton(Button.PRIMARY_FIRE)
    enableBotWallCollision()
    eventPlayer.enablePlayerCollision()
    eventPlayer.botIsAttached = false
    eventPlayer.botIsFacingOverridden = false
    eventPlayer.botIsThrottleOverridden = false
    eventPlayer.botIsWallPhaseAllowed = true
    eventPlayer.botIsCrowdControlled = false
    eventPlayer.botAbilityState = null
    eventPlayer.botAuxiliaryState = null
    eventPlayer.botAbilityTarget = null
    eventPlayer.botIsSelectingTarget = false
    eventPlayer.botBossHealth = -1
    #Chance for a minboss on high difficulties
    if difficultySetting >= Difficulty.EXPERT and not eventPlayer.isMissionBoss and not entityExists(miniBossList[0]):
        if random.randint(1, 27 if currentObjectiveType == ObjectiveType.SHOWDOWN else 189) == 1:
            minibossMutationMacro()
            waitTwoSeconds()
    botStatManagementMacro()
    if not eventPlayer.isActiveMiniboss:
        mutationsMacro()
    applyCurrentSizeScale()
    botEntityManagementMacro()
    waitUntil(eventPlayer.getHealth() >= eventPlayer.botBaseHealth, 5)
    eventPlayer.stopAllHealingOverTime()
    eventPlayer.setHealth(eventPlayer.botBaseHealth)
    eventPlayer.botIsInitializing = false


def abilityPlacement():
    @Name "abilityPlacement"
    
    waitHalfSecond()
    if eventPlayer.botIsCrowdControlled:
        return
    pressPrimaryFire()
    eventPlayer.setStatusEffect(null, Status.ROOTED, 1.6)
    waitUntil(eventPlayer.getAbilityCooldown(Button.ABILITY_2) == true, 1)
    if eventPlayer.getAbilityCooldown(Button.ABILITY_2) == true:
        wait(1)
        eventPlayer.forceButtonPress(Button.INTERACT)
    else:
        eventPlayer.cancelPrimaryAction()


def explosionSequence():
    @Name "explosionSequence"
    
    # Filter the chosen team for both explosion types; dummy bot explosions also require line of sight.
    eventPlayer.explosionTargetList = (getPlayers(Team.2) if not eventPlayer.isDummy() else getAllPlayers()).filter(lambda x: distance(eventPlayer, x) < eventPlayer.explosionScale * 6 and (not eventPlayer.isDummy() or isInLoS(x.getEyePosition(), eventPlayer.getEyePosition(), BarrierLos.BLOCKED_BY_ENEMY_BARRIERS)))
    #Scaled
    damage(eventPlayer.explosionTargetList, eventPlayer, eventPlayer.botBiteDamage * 2.5 if eventPlayer.isDummy() else eventPlayer.infectionLevel * ZOMBIE_HYBRID_DAMAGE_PER_LEVEL)
    if eventPlayer.isDummy():
        #Scaled
        damage(eventPlayer.explosionTargetList.filter(lambda x: distance(eventPlayer, x) < 3 * eventPlayer.sizeScale), eventPlayer, eventPlayer.botBiteDamage * 5)
        #Scaled — Team 2 bots always burn; protected Team 1 victims (the
        #isDotProtected flag) take the blast damage but no new burn/DoT.
        #Synchronous scratch: write and both reads sit between waits.
        #!define dummyExplosionDotTargets tmp0
        dummyExplosionDotTargets = eventPlayer.explosionTargetList.filter(lambda x: x.getTeam() == Team.2 or not x.isDotProtected)
        dummyExplosionDotTargets.setStatusEffect(eventPlayer, Status.BURNING, 3)
        #Not scaled damage
        dummyExplosionDotTargets.startDamageOverTime(eventPlayer, 3, eventPlayer.botBiteDamage * 2)
        eventPlayer.damageOverTimeRemaining = max(eventPlayer.damageOverTimeRemaining, 3)
    # Snapshot the audience after damage and consume it before the wait.
    #!define explosionAudience tmp2
    explosionAudience = getPlayers(Team.1)
    playEffect(explosionAudience, DynamicEffect.BAD_EXPLOSION, eventPlayer.explosionOuterColor, eventPlayer.getPosition(), 6 * eventPlayer.explosionScale)
    playEffect(explosionAudience, DynamicEffect.BAD_EXPLOSION, eventPlayer.explosionInnerColor, eventPlayer.getPosition(), 3 * eventPlayer.explosionScale)
    # Both synchronous sounds use the same radius before the wait.
    #!define explosionSoundRadius tmp1
    explosionSoundRadius = 150 * eventPlayer.explosionScale
    #Scaled
    playEffect(explosionAudience, DynamicEffect.EXPLOSION_SOUND, null, eventPlayer.getPosition(), explosionSoundRadius)
    #Scaled
    playEffect(explosionAudience, DynamicEffect.RING_EXPLOSION_SOUND, null, eventPlayer.getPosition(), explosionSoundRadius)
    waitQuarterSecond()


def illariUlt():
    @Name "DAYTAKER'S REVENGE (BOSS)"
    
    detachZombieAbilityTarget()
    eventPlayer.botAbilityTarget = null
    eventPlayer.setAbilityCooldown(Button.ABILITY_1, 10)
    refillUltimateCharge()
    wait(1)
    pressUltimate()
    eventPlayer.movementSpeedScale /= 3
    applyScaledMoveSpeed()
    wait(1.5)
    if eventPlayer.isDead():
        return
    if eventPlayer == eventPlayer.hasStatus(Status.HACKED):
        goto lbl_0
    pressPrimaryFire()
    lbl_0:
    waitUntil(eventPlayer.isUsingUltimate(), false)
    eventPlayer.movementSpeedScale *= 3
    applyScaledMoveSpeed()


#!define placementWindupColor tmp0

def playPlacementWindupFeedback():
    # Synchronous input from Laser Barricade or Charge Battery, consumed before either caller waits.
    playEffect(eventPlayer, DynamicEffect.GOOD_EXPLOSION, placementWindupColor, eventPlayer.getEyePosition() + directionFromAngles(
        eventPlayer.getHorizontalFacingAngle() + random.uniform(-5, 5),
        eventPlayer.getVerticalFacingAngle() + random.uniform(-5, 5)
    ) * 1.5, 0.1)
    playEffect(eventPlayer, DynamicEffect.BUFF_EXPLOSION_SOUND, null, eventPlayer, 75)


def applyScaledMoveSpeed():
    @Name "applyScaledMoveSpeed"

    eventPlayer.setMoveSpeed(eventPlayer.movementSpeedScale * 100)


def refreshCurrentObjectivePosition():
    @Name "refreshCurrentObjectivePosition"

    currentObjectivePosition = objectivePositionList[0]
    objectivesRemaining = len(objectivePositionList) - 1


def refreshCurrentObjectiveType():
    @Name "refreshCurrentObjectiveType"

    currentObjectiveType = objectiveTypeList[0]
    if not isObjectiveComplete:
        incompleteObjectiveType = currentObjectiveType


def faceCurrentThrottle():
    @Name "faceCurrentThrottle"

    eventPlayer.startFacing(eventPlayer.getThrottle(), 100, Relativity.TO_PLAYER)


def applyBotKnockbackScale():
    @Name "applyBotKnockbackScale"

    eventPlayer.setKnockbackReceived(100 * eventPlayer.botKnockbackScale)


def applyCurrentSizeScale():
    @Name "applyCurrentSizeScale"

    eventPlayer.startScalingSize(eventPlayer.sizeScale, false)


def applyBotBossHealth():
    @Name "applyBotBossHealth"

    eventPlayer.setHealth(eventPlayer.botBossHealth)


def selectPullAimTarget():
    @Name "selectPullAimTarget"

    # Range and view angle tables follow PullAimMode order.
    pullAimRange = [GRAPNEL_RANGE, WRESTLER_PULL_RANGE, WRESTLER_RANGE][pullAimMode]
    pullAimEyePosition = eventPlayer.getEyePosition()
    pullAimCandidates = getPlayersInRadius(pullAimEyePosition, pullAimRange + 2, Team.2 if pullAimMode else Team.ALL, LosCheck.SURFACES).filter(
        lambda target: target.isAlive()
        and (target.getTeam() == Team.1 or not target.botIsTeleporting)
        and (target.isDummy() and not target.botIsInitializing and not target.botIsAttached if pullAimMode else target != eventPlayer)
        and eventPlayer.isInViewAngle(playerBodyCenter(target), [GRAPNEL_AIM_ANGLE, 35, WRESTLER_GRAB_ANGLE][pullAimMode])
    )
    if pullAimMode == PullAimMode.WRESTLER_GRAB:
        # Filter before aim sorting so an ineligible bot cannot hide a valid one.
        # Preserve both live CC and the bot tracker's up-to-0.125s exit grace.
        pullAimCandidates = pullAimCandidates.filter(lambda target: target.isCrowdControlled or target.botIsCrowdControlled)
    # Mode is dead after candidate filtering; reuse its slot for the body origin.
    pullAimOrigin = (eventPlayer + pullAimEyePosition) * 0.5
    pullAimTarget = sorted(pullAimCandidates.filter(lambda target: distance(pullAimOrigin, playerBodyCenter(target)) <= pullAimRange and isInLoS(pullAimOrigin, playerBodyCenter(target))), lambda target: angleBetweenVectors(eventPlayer.getFacingDirection(), directionTowards(pullAimEyePosition, playerBodyCenter(target))))[0]


macro detachAbilityTarget():
    # Synchronous; reads the caller-owned target without changing it or yielding.
    eventPlayer.botAbilityTarget.detach()


def detachZombieAbilityTarget():
    # Daytaker marks its target as attached. Sigma uses detachAbilityTarget alone.
    eventPlayer.botAbilityTarget.detach()
    eventPlayer.botAbilityTarget.isAttached = false


def useChargedUltimate():
    @Name "useChargedUltimate"

    refillUltimateCharge()
    pressUltimate()


def delayObjectiveZombieRespawns():
    getPlayers(Team.2).botRespawnDelay = 12
    botSpawnTimeList = botSpawnTimeList.map(lambda _: getTotalTimeElapsed() + 12)


def enableBotWallCollision():
    eventPlayer.enableEnvironmentCollision()
    eventPlayer.botIsWallCollisionEnabled = true


macro disableBotWallCollision():
    eventPlayer.disableEnvironmentCollision(false)
    eventPlayer.botIsWallCollisionEnabled = false


def pressAbility1():
    eventPlayer.forceButtonPress(Button.ABILITY_1)


def pressAbility2():
    eventPlayer.forceButtonPress(Button.ABILITY_2)


def pressPrimaryFire():
    eventPlayer.forceButtonPress(Button.PRIMARY_FIRE)


def pressUltimate():
    eventPlayer.forceButtonPress(Button.ULTIMATE)


def waitForUltimateEnd():
    waitUntil(not eventPlayer.isUsingUltimate(), Math.INFINITY)


def resolveBotTeleportPoint():
    # The caller consumes this index before any wait or nested call.
    #!define resolvedBotTeleportPointIndex tmp0
    resolvedBotTeleportPointIndex = botSpawnPointList.index(eventPlayer.botTeleportPosition)


def playPersonalBuffSound():
    playEffect(eventPlayer, DynamicEffect.BUFF_EXPLOSION_SOUND, null, eventPlayer, 50)


def startForwardBotDash():
    waitUntil(not eventPlayer.botIsCrowdControlled, Math.INFINITY)
    eventPlayer.startThrottleInDirection(Vector.FORWARD, 1, Relativity.TO_PLAYER, Throttle.REPLACE_EXISTING, ThrottleReeval.NONE)


def waitUntilBotLandsFromDash():
    waitUntil(eventPlayer.getVerticalSpeed() <= 0, Math.INFINITY)
    eventPlayer.stopThrottleInDirection()


def waitQuarterSecond():
    wait(0.25, Wait.IGNORE_CONDITION)


def waitHalfSecond():
    wait(0.5, Wait.IGNORE_CONDITION)


def applyBotAuspexFraction():
    eventPlayer.botAuspexBonusFraction = auspexBonusFractionFor(eventPlayer)
    refreshBotDamageReceived()


def waitQuarterSecondWhileActive():
    wait(0.25, Wait.ABORT_WHEN_FALSE)


def waitTwoSeconds():
    wait(2, Wait.IGNORE_CONDITION)


def waitFiveSeconds():
    wait(5, Wait.IGNORE_CONDITION)


def refillUltimateCharge():
    eventPlayer.setUltCharge(100)


def waitEighthSecond():
    wait(0.125, Wait.IGNORE_CONDITION)


def waitTenthSecond():
    wait(0.1, Wait.IGNORE_CONDITION)


def recordBossEyeHeight():
    # Bosses and the Egg share this state array during their objective.
    bossStateList[1] = distance(eventPlayer, eventPlayer.getEyePosition())

# Shared synchronous input/result. Callers may consume tmp1 immediately.
#!define aimSortedEyeTarget tmp1


def chooseAimSortedEyeTarget():
    aimSortedEyeTarget = sorted(aimSortedEyeTarget, lambda target: angleBetweenVectors(eventPlayer.getFacingDirection(), directionTowards(eventPlayer.getEyePosition(), target.getEyePosition())))[0]


def applyObjectiveBossBaseStats():
    # Bosses and the Egg share the base health and size before native scaling.
    eventPlayer.botBaseHealth = BOSS_OBJECTIVE_BASE_HEALTH
    eventPlayer.botBossHealth = BOSS_OBJECTIVE_BASE_HEALTH
    eventPlayer.sizeScale = BOSS_BASE_SIZE

# Synchronous input from Dash and Grapnel, consumed before either caller waits.
#!define velocityImpulseDelta tmp0

def applyVelocityImpulse():
    eventPlayer.applyImpulse(velocityImpulseDelta, magnitude(velocityImpulseDelta), Relativity.TO_WORLD, Impulse.INCORPORATE_CONTRARY_MOTION)
