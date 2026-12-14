#!mainFile "../../main.opy"

subroutine shuffleBiowasteQueue


def shuffleBiowasteQueue():
    @Name "shuffleBiowasteQueue"

    # Synchronous, preserving the caller's resource type and carrier scratch.
    biomorphingQueuedTypeList = random.shuffle([0, 1, 2])


macro biowasteOutputMacro():
    # biowasteOutputType: next queued biowaste type, returned synchronously to assign to the selected holder.
    #!define biowasteOutputType tmp0
    biowasteOutputType = biomorphingQueuedTypeList[0]
    del biomorphingQueuedTypeList[0]
    if not biomorphingQueuedTypeList:
        shuffleBiowasteQueue()


macro biowasteAssignmentMacro():
    # Synchronous inputs: biowasteOrbType = type, biowasteOrbPosition = position. No reevaluated arguments.
    #!define biowasteOrbType tmp0
    biomorphingResourceTypeList.append(biowasteOrbType)
    #!define biowasteOrbPosition tmp1
    biomorphingResourcePositionList.append(biowasteOrbPosition)
    createEffect(getPlayers(Team.1), Effect.ORB, biomorphingResourceColorList[biowasteOrbType], biowasteOrbPosition, 1, EffectReeval.NONE)
    biomorphingResourceEffectIdList.append(getLastCreatedEntity())
    createInWorldText(getPlayers(Team.1), biomorphingResourceNameList[biowasteOrbType], biowasteOrbPosition + offsetUpThreeQuartersConst, 1, Clip.NONE, WorldTextReeval.NONE)
    biomorphingResourceTextIdList.append(getLastCreatedText())


rule "BIOMORPHING GOAL START":
    @Condition incompleteObjectiveType == ObjectiveType.BIOMORPHING
    @Condition isBiomorphingGoalPending == true
    @Condition isGameplayActive == true
    
    # biomorphingCleanupIndex: dedicated role name; storage is shared with placement attempts and Satellite firing steps.
    #Destroy all biowaste
    for biomorphingCleanupIndex in range(len(biomorphingResourceEffectIdList)):
        destroyEffect(biomorphingResourceEffectIdList[biomorphingCleanupIndex])
        destroyInWorldText(biomorphingResourceTextIdList[biomorphingCleanupIndex])
        wait()
    # The resource-type slot belongs to the Rescue NPC after an objective transition.
    if currentObjectiveType != ObjectiveType.BIOMORPHING:
        return
    shuffleBiowasteQueue()
    biomorphingDeferredTypeList = []
    biomorphingDeferredPositionList = []
    biomorphingResourceTypeList = []
    biomorphingResourcePositionList = []
    biomorphingResourceEffectIdList = []
    biomorphingResourceTextIdList = []
    getAllPlayers().biomorphingResourceAmount = 0
    getAllPlayers().biomorphingResourceType = null
    if biomorphingCapturePercent:
        biomorphingGoalColor = objectiveColor
        biomorphingGoalText = "Limit reached! The next goal is..."
    waitUntil(not biomorphingCapturePercent, 3)
    if not biomorphingCapturePercent and biomorphingGoalQueueList[0] == 3:
        del biomorphingGoalQueueList[0]
        biomorphingGoalQueueList.append(3)
        wait(0.15)
    # The resource-type slot belongs to the Rescue NPC after an objective transition.
    if currentObjectiveType != ObjectiveType.BIOMORPHING:
        return
    # Queue entries come from a permutation of 0 through 3.
    #!define nextBiomorphingGoal tmp0
    nextBiomorphingGoal = biomorphingGoalQueueList[0]
    if nextBiomorphingGoal < 3:
        biomorphingGoalText = ["Deposit a head for extra points", "Deposit an arm for extra points", "Deposit a leg for extra points"][nextBiomorphingGoal]
        biomorphingGoalColor = biomorphingResourceColorList[nextBiomorphingGoal]
    else:
        biomorphingGoalText = "Hand over your blood."
        playEffect(getPlayers(Team.1), DynamicEffect.DEBUFF_IMPACT_SOUND, null, currentObjectivePosition, 200)
        biomorphingGoalColor = Color.RED
        getPlayers(Team.1).biomorphingResourceType = 3
        getPlayers(Team.1).biomorphingResourceAmount = 9999
    isBiomorphingGoalPending = false
    playEffect(getPlayers(Team.1), DynamicEffect.BAD_PICKUP_EFFECT, biomorphingGoalColor, currentObjectivePosition, 200)


rule "ZOMBIE GETS RESOURCE VALUE/OBJECTIVE GIVES POWERUPS":
    @Condition incompleteObjectiveType == ObjectiveType.BIOMORPHING
    @Condition (len(biomorphingResourcePositionList) + (len(getLivingPlayers(Team.ALL).filter(lambda player: player.biomorphingResourceAmount > 0))) < 3 or biomorphingCapturePercent >= 100) == true
    @Condition isGameplayActive == true
    @Condition (biomorphingGoalQueueList[0] != 3 or biomorphingCapturePercent >= 100) == true
    
    waitQuarterSecondWhileActive()
    if biomorphingCapturePercent < 100:
        waitUntil(isBiomorphingGoalPending == false, Math.INFINITY)
        # biowasteCarrier: first eligible zombie, retained while the output macro uses tmp0.
        #!define biowasteCarrier tmp1
        biowasteCarrier = getPlayers(Team.2).filter(lambda player: player.biomorphingResourceAmount != BIOMORPHING_RESOURCE_AMOUNT)[0]
        biowasteCarrier.biomorphingResourceAmount = BIOMORPHING_RESOURCE_AMOUNT
        biowasteOutputMacro()
        #!define biowasteAssignedType tmp0
        biowasteCarrier.biomorphingResourceType = biowasteAssignedType
    else:
        # biomorphingRewardItemIndex: reward-item index, to place four power-ups at 90-degree intervals around the objective.
        #!define biomorphingRewardItemIndex tmp0
        for biomorphingRewardItemIndex in range(4):
            supplyPowerUpIdList.append(random.randint(PowerUpItem.CURE, PowerUpItem.STUN))
            supplyPowerUpPositionList.append(currentObjectivePosition + directionFromAngles(90 * biomorphingRewardItemIndex, 0))
        markObjectiveComplete()
    if ruleCondition:
        loop()


rule "BIOWASTE IS PICKED UP":
    @Event eachPlayer
    @Condition incompleteObjectiveType == ObjectiveType.BIOMORPHING
    @Condition isGameplayActive == true
    @Condition eventPlayer.biomorphingResourceAmount <= 0
    @Condition eventPlayer.hasSpawned() == true
    @Condition eventPlayer.isAlive() == true
    @Condition biomorphingResourcePositionList != []
    @Condition (biomorphingResourcePositionList.any(lambda x: distance(x, eventPlayer) < 2 or distance(x, eventPlayer.getEyePosition()) < 2)) == true
    @Condition (not eventPlayer.isDummy() or eventPlayer.getTeam() == Team.2) == true
    
    wait(0.1, Wait.ABORT_WHEN_FALSE)
    # biowastePickupIndex: shared by the resource arrays; index returns the first matching position.
    #!define biowastePickupIndex tmp1
    biowastePickupIndex = biomorphingResourcePositionList.index(sorted(biomorphingResourcePositionList, lambda x: distance(eventPlayer, x))[0])
    eventPlayer.biomorphingResourceType = biomorphingResourceTypeList[biowastePickupIndex]
    destroyEffect(biomorphingResourceEffectIdList[biowastePickupIndex])
    destroyInWorldText(biomorphingResourceTextIdList[biowastePickupIndex])
    del biomorphingResourceTypeList[biowastePickupIndex]
    del biomorphingResourcePositionList[biowastePickupIndex]
    del biomorphingResourceEffectIdList[biowastePickupIndex]
    del biomorphingResourceTextIdList[biowastePickupIndex]
    eventPlayer.biomorphingResourceAmount = BIOMORPHING_RESOURCE_AMOUNT
    smallMessage(eventPlayer, "  Go to the deposit area!")
    playPersonalBuffSound()
    playEffect(getPlayers(Team.1), DynamicEffect.GOOD_EXPLOSION, Color.WHITE, eventPlayer.getPosition(), 2)


rule "PLAYER DELIVERS RESOURCE VALUE":
    @Event eachPlayer
    @Team 1
    @Condition currentObjectiveType == ObjectiveType.BIOMORPHING
    @Condition eventPlayer.invisibilityCount != true
    @Condition eventPlayer.biomorphingResourceAmount > 0
    @Condition eventPlayer.isAlive() == true
    @Condition distance(currentObjectivePosition, eventPlayer) < objectiveRad
    @Condition eventPlayer.isAfk != true
    
    eventPlayer.clearStatusEffect(Status.PHASED_OUT)
    if not eventPlayer in objectivePlayerList:
        objectivePlayerList.append(eventPlayer)
    waitEighthSecond()
    # biowasteDepositTimeDivisor: deposit-time divisor for ordinary biowaste, used to calculate this tick's progress.
    #!define biowasteDepositTimeDivisor tmp0
    biowasteDepositTimeDivisor = 8.9
    #Extra points if correct biowaste type
    if biomorphingGoalQueueList[0] == eventPlayer.biomorphingResourceType:
        # biowasteDepositTimeDivisor: shorter deposit-time divisor for the requested resource, to award faster progress.
        biowasteDepositTimeDivisor = 2.9
    # Blood deposits cost health.
    if biomorphingGoalQueueList[0] == 3:
        damage(eventPlayer, eventPlayer, 50.33 if eventPlayer.getHealth() > 200 else 10.33)
    #(Amount per resource / dump time) x tick speed
    eventPlayer.biomorphingResourceAmount -= BIOMORPHING_RESOURCE_AMOUNT / 3 * 0.125
    #(Amount per resource / dump time) x tick speed, if resource is blood then this will go slower x the number of players
    biomorphingCapturePercent += (BIOMORPHING_RESOURCE_AMOUNT / (getNumberOfPlayers(Team.1) * 4.167 if biomorphingGoalQueueList[0] == 3 else biowasteDepositTimeDivisor)) * 0.125
    if biomorphingCapturePercent >= biomorphingNextCheckpoint:
        del biomorphingGoalQueueList[0]
        biomorphingCapturePercent = biomorphingNextCheckpoint
        isBiomorphingGoalPending = true
        biomorphingNextCheckpoint += 25
    if ruleCondition:
        loop()
    if eventPlayer.biomorphingResourceAmount <= 0:
        playEffect(getPlayers(Team.1), DynamicEffect.BUFF_IMPACT_SOUND, null, eventPlayer.getPosition(), 75)
        playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.WHITE, eventPlayer.getPosition() + offsetUpQuarterConst, 8)
        smallMessage(eventPlayer, "  Biowaste deposited!")
    objectivePlayerList.remove(eventPlayer)


rule "BIOWASTE HOLDER DIES, ORB IS QUEUED AND RESOURCE AMOUNT REMOVED":
    @Event playerDied
    @Condition currentObjectiveType == ObjectiveType.BIOMORPHING
    @Condition eventPlayer.biomorphingResourceAmount >= BIOMORPHING_RESOURCE_AMOUNT
    @Condition biomorphingGoalQueueList[0] != 3
    
    biomorphingDeferredTypeList.append(eventPlayer.biomorphingResourceType)
    biomorphingDeferredPositionList.append(nearestWalkablePosition(eventPlayer))
    eventPlayer.biomorphingResourceAmount = 0
    eventPlayer.biomorphingResourceType = null


rule "BIOWASTE MANAGEMENT":
    @Condition biomorphingDeferredTypeList != []
    
    while biomorphingDeferredTypeList:
        # deferredBiowasteType: first queued biowaste type, passed to biowasteAssignmentMacro to create the dropped orb.
        #!define deferredBiowasteType tmp0
        deferredBiowasteType = biomorphingDeferredTypeList[0]
        # deferredBiowastePosition: matching queued drop position, passed to biowasteAssignmentMacro to place the orb.
        #!define deferredBiowastePosition tmp1
        deferredBiowastePosition = biomorphingDeferredPositionList[0]
        biowasteAssignmentMacro()
        del biomorphingDeferredTypeList[0]
        del biomorphingDeferredPositionList[0]
        wait(0.15)
