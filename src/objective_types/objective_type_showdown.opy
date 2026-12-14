#!mainFile "../../main.opy"


rule "PLAYERS ON OBJECTIVE CONTROL":
    @Event eachPlayer
    @Condition currentObjectiveType == ObjectiveType.SHOWDOWN
    @Condition objectivesRemaining > 0
    @Condition eventPlayer.invisibilityCount != true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.hasSpawned() == true
    #Objective Cylinder Height As Above, So Below
    @Condition abs(currentObjectivePosition.y - eventPlayer.getPosition().y) < 12
    #Objective Cylinder Radius
    @Condition magnitude((currentObjectivePosition - eventPlayer.getPosition()) * horizontalMaskConst) < objectiveRad
    
    if eventPlayer.isDummy():
        if not eventPlayer in showdownContestingZombieList:
            showdownContestingZombieList.append(eventPlayer)
    else:
        if not eventPlayer in objectivePlayerList:
            objectivePlayerList.append(eventPlayer)
    waitHalfSecond()
    if ruleCondition:
        loop()
    objectivePlayerList.remove(eventPlayer)
    showdownContestingZombieList.remove(eventPlayer)


rule "INCREASE OBJECTIVE CAPTURE PERCENTAGE":
    @Condition incompleteObjectiveType == ObjectiveType.SHOWDOWN
    @Condition objectivesRemaining > 0
    @Condition objectivePlayerList != []
    
    #Proceed to next objective
    if showdownCapturePercent >= 100:
        stopChasing(objectiveRad)
        markObjectiveComplete()
        showdownContestingZombieList = []
        objectivePlayerList = []
        return
    wait(1, Wait.RESTART_WHEN_TRUE)
    if not ruleCondition:
        return
    showdownCapturePercent += min(len(objectivePlayerList), 3) + 0.25
    playEffect(getPlayers(Team.1), DynamicEffect.BUFF_IMPACT_SOUND, null, currentObjectivePosition, (0.05 * showdownCapturePercent) ** 2)
    if showdownCapturePercent >= showdownNextCheckpoint:
        showdownNextCheckpoint += 25
        playShowdownRing()
        if showdownNextCheckpoint >= 100:
            goto lbl_0
        playEffect(getPlayers(Team.1), DynamicEffect.BUFF_EXPLOSION_SOUND, null, currentObjectivePosition, 100)
        smallMessage(getPlayers(Team.1), "  {0} Checkpoint Reached".format(iconString(Icon.FLAG)))
        lbl_0:
    if ruleCondition:
        loop()


rule "DECREASES CAPTURE PERCENTAGE":
    @Condition incompleteObjectiveType == ObjectiveType.SHOWDOWN
    @Condition objectivesRemaining > 0
    @Condition showdownContestingZombieList != []
    @Condition showdownCapturePercent > showdownNextCheckpoint - 25
    
    wait(1, Wait.RESTART_WHEN_TRUE)
    if currentObjectiveType != ObjectiveType.SHOWDOWN:
        return
    if objectivesRemaining <= 0:
        return
    showdownCapturePercent -= min(3, len(showdownContestingZombieList)) if difficultySetting == Difficulty.NORMAL else len(showdownContestingZombieList) + difficultySetting * 0.75
    playEffect(getPlayers(Team.1), DynamicEffect.DEBUFF_IMPACT_SOUND, null, currentObjectivePosition, (0.05 * showdownCapturePercent) ** 2)
    objectiveColor = Color.RED
    waitHalfSecond()
    if currentObjectiveType != ObjectiveType.SHOWDOWN:
        return
    if objectivesRemaining <= 0:
        return
    objectiveColor = Color.ORANGE
    if ruleCondition:
        loop()
