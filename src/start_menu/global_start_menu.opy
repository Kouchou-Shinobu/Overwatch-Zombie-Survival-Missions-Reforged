#!mainFile "../../main.opy"

# Trim OverPy's trailing zero from fractional constants with exactly one decimal place.
#!define compactHudNumber(value) (f'{value}'.substring(0, strLen(f'{value}') - 1) if round((value) * 100) % 100 != 0 and round((value) * 100) % 10 == 0 else f'{value}')

subroutine determineChallenge
subroutine determineZombieMode
subroutine setZombieMode
subroutine determineObjectiveType
subroutine setObjectiveType
subroutine countModeVotes

#!define PREGAME_MAX_DROP_BELOW_OBJECTIVE 3

rule "GLOBAL MENU INITIALIZATION":
    @Condition isPregameSetup == true
    @Condition mapGridList != []
    
    wait(0.016, Wait.ABORT_WHEN_FALSE)
    if isSpecialGameMode:
        # These values are consumed before the next wait; mode selection keeps the original three positions.
        #!define menuRadius tmp1
        #!define menuHeight tmp2
        if getCurrentGamemode() in [Gamemode.CTF, Gamemode.PUSH]:
            menuRadius = 300
            menuHeight = 15
        elif getCurrentGamemode() == Gamemode.CONTROL:
            menuRadius = 300
            menuHeight = 100
        else:
            menuRadius = 150
            menuHeight = 30
        startPos = walkCenter + directionFromAngles(random.uniform(0, 360), 0) * menuRadius + menuHeight * Vector.UP
        startCamPos = startPos + offsetUpOneAndHalfConst + directionFromAngles(horizontalAngleOfDirection(directionTowards(walkCenter, startPos)), 0) * START_CAM_DISTANCE
        wait()
        # Shared menu storage changes owners at START GAME.
        if not isPregameSetup:
            return
        createDummy(Hero.REAPER, Team.2, -1, nearestWalkablePosition(startPos), Vector.FORWARD)
        wait()
        # Shared menu storage changes owners at START GAME.
        if not isPregameSetup:
            return
        getPlayers(Team.2).setInvisibility(Invis.ALL)
        getPlayers(Team.2)[0].startForcingPosition(startPos + 15 * Vector.UP)
        getPlayers(Team.2).startFacing(Vector.FORWARD, 100000)
    else:
        while startPos == null:
            startPos = getObjectivePosition(random.randint(0, 2 if getCurrentGamemode() != Gamemode.ASSAULT else 1))
            if getCurrentGamemode() == Gamemode.CLASH:
                startPos = getSpawnPoints(Team.1)
                # Direct map equality can fail on Throne of Anubis. Format both names in the same locale.
                if f"{__getCurrentMap__()}" == f"{Map.THRONE_OF_ANUBIS}":
                    startPos = vect(-0.27, 0.49, 83.6)
                    startCamPos = vect(-0.19, 2, 90.1)
                    goto lbl_0
            # Keep the original height while fitting the scene. The visibility loop can reuse tmp0 afterward.
            #!define menuObjectiveHeight tmp0
            menuObjectiveHeight = startPos.y
            startCamPos = startPos + offsetUpOneAndHalfConst + directionFromAngles(random.uniform(0, 360), 0) * START_CAM_DISTANCE
            startCamPos = raycastHitPosition(startCamPos, startCamPos - 5 * Vector.UP, null, null, false) + offsetUpOneAndHalfConst
            startPos = vect(startPos.x, startCamPos.y - 1.5, startPos.z)
            startPos = raycastHitPosition(startPos + 0.4 * Vector.UP, startPos - 5 * Vector.UP, null, null, false)
            startPos = raycastHitPosition(startCamPos - offsetUpThreeQuartersConst, startPos + offsetUpThreeQuartersConst, null, null, false) - offsetUpThreeQuartersConst
            if getCurrentGamemode() != Gamemode.CLASH and startPos.y < menuObjectiveHeight - PREGAME_MAX_DROP_BELOW_OBJECTIVE:
                # A missed ground ray returns its endpoint, which can sink the scene below the map.
                startPos = null
            else:
                startCamPos = startPos + offsetUpOneAndHalfConst + directionFromAngles(horizontalAngleOfDirection(directionTowards(startPos, startCamPos)), 0) * START_CAM_DISTANCE
                #Line of Sight Checks for each player position
                # menuVisibilityAngleOffset: horizontal angle offset in degrees, to test visibility of each menu position.
                #!define menuVisibilityAngleOffset tmp0
                for menuVisibilityAngleOffset in range(-26, 27, 2):
                    # Both sight checks use the same point in this iteration, before any wait.
                    #!define menuVisibilityPoint tmp1
                    menuVisibilityPoint = startCamPos - offsetUpThreeQuartersConst + ((directionFromAngles(horizontalAngleOfDirection(directionTowards(startCamPos, startPos)) + menuVisibilityAngleOffset, 0)) * START_CAM_DISTANCE)
                    if not isInLoS(startCamPos, menuVisibilityPoint) or not isInLoS(menuVisibilityPoint, startCamPos):
                        startPos = null
                        break
            wait()
            # Shared menu storage changes owners at START GAME.
            if not isPregameSetup:
                return
    lbl_0:
    # Scene setup can resume after START GAME; the angle slot then belongs to the objective type cache.
    if isPregameSetup:
        startMenuSpacingAngle = 40
    #Start screen objective description
    setObjectiveDescription(getPlayers(Team.1), "Voting ends in {0}s".format(ceil(getMatchTime() - pregamePreparationDuration)) if isVoting else "Select your hero", HudReeval.VISIBILITY_AND_STRING)


#!include "start_menu_enhancements_hud.opy"
#!include "start_menu_augments_hud.opy"


rule "EFFECTS/TEXTS":
    #Pre game objective description and match timer
    hudSubtext(getPlayers(Team.1), "<fgD7D7D7FF>{0} | {1}s</fg>".format("Voting will end in {0}s".format(ceil(getMatchTime() - pregamePreparationDuration)) if isVoting else "Select your hero", ceil(getMatchTime())), HudPosition.TOP, -1, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    #Creator/Game Code Promo
    hudSubheader(getPlayers(Team.1), f"ZSM Reforged (45N5D)\nGame Mode Creator: snky#21990\nver: {VERSION} ({BUILD_DATE()})", HudPosition.RIGHT, 0, Color.BLUE, HudReeval.VISIBILITY_AND_STRING, SpecVisibility.ALWAYS)
    createInWorldText(getPlayers(Team.1).filter(lambda player: player.pregameState < PregameState.READY), "For information on changes: workshop.codes/45N5D", startCamPos + directionFromAngles(horizontalAngleOfDirection(directionTowards(startCamPos, startPos)), 30), 3, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.ORANGE, SpecVisibility.NEVER)
    #Voting options reminder
    createInWorldText(getPlayers(Team.1).filter(lambda player: player.pregameState == PregameState.READY), "Voting options are available in the top left corner of your screen" if isVoting else "Voting is complete. Difficulty is actively scaled by amount of players.", startCamPos + directionFromAngles(horizontalAngleOfDirection(directionTowards(startCamPos, startPos)), 30), 2, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.AQUA if isVoting else Color.PURPLE, SpecVisibility.NEVER)
    #Ready In World Text
    createInWorldText(getPlayers(Team.1).filter(lambda player: player.pregameState == PregameState.HERO_SELECTED), "Ready [{0}]".format(inputBindingString(Button.JUMP)), localPlayer.pregamePosition + 1.92 * Vector.UP, 1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.GREEN, SpecVisibility.NEVER)
    #Change Hero In World Text
    createInWorldText(getPlayers(Team.1).filter(lambda player: player.pregameState == PregameState.HERO_SELECTED and getMatchTime() > 2.5), "Change Hero [{0}]".format(inputBindingString(Button.CROUCH)), localPlayer.pregamePosition + 1.8 * Vector.UP, 1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.ORANGE, SpecVisibility.NEVER)
    #Cancel In World Text
    createInWorldText(getPlayers(Team.1).filter(lambda player: player.pregameState == PregameState.READY and getMatchTime() > 2.5), f"<fgFF3131FF>Cancel [{inputBindingString(Button.CROUCH)}]</fg>", localPlayer.pregamePosition + -0.6 * Vector.UP, 1, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR, Color.WHITE, SpecVisibility.NEVER)
    #One reevaluated HUD per category; localPlayer selects the viewer's current option.
    #Do not capture vote indices or dynamic text/colors with evalOnce.
    #Empty descriptions must be strings: null selected from an array displays as 0.
    #Team 1 vote IDs are initialized to valid menu entries before players use the menu.
    #Challenge
    startMenuChallengeTitleColorList = decodeColorPalette(NL_CHALLENGE_TITLE_COLORS_OFFSET, NL_CHALLENGE_TITLE_COLORS_LEN)
    hudText(
        getPlayers(Team.1),
        f"Challenge: {challengeNameListConst[localPlayer.pregameChallengeVote]}",
        padLeftHudText([
            " ",
            " ",
            "Zombies fire their guns!",
            "Non-boss zombies use abilities",
            "Faster, stronger, and deadlier",
            "All challenges at Once!"
        ][localPlayer.pregameChallengeVote]),
        "Change Vote (Press [{0}])".format(inputBindingString(Button.ULTIMATE)) if isVoting or localPlayer.pregameChallengeVote == Challenge.NO_PREFERENCE else [],
        HudPosition.LEFT,
        0,
        startMenuChallengeTitleColorList[localPlayer.pregameChallengeVote],
        [Color.AQUA, null, Color.LIME_GREEN, Color.ORANGE, Color.WHITE, Color.WHITE][localPlayer.pregameChallengeVote],
        [Color.AQUA, Color.YELLOW, Color.LIME_GREEN, Color.ORANGE, Color.WHITE, Color.WHITE][localPlayer.pregameChallengeVote],
        HudReeval.VISIBILITY_STRING_AND_COLOR
    )
    #Zombie Mode
    startMenuZombieColorList = decodeColorPalette(NL_ZOMBIE_MENU_COLORS_OFFSET, NL_ZOMBIE_MENU_COLORS_LEN)
    hudText(
        getPlayers(Team.1),
        f"Zombie Mode: {zombieModeNameListConst[localPlayer.pregameZombieVote]}",
        padLeftHudText([
            "",
            "Normal game featuring all zombie types",
            "Original zombie roster and spawn weights from ZSMM (786TW)",
            "Jetpack Cat and Sombra fill the regular zombie roster",
            "All zombie types have equal spawn rates",
            "The zombie spawn rates twist and turn with wild abandon!",
            "Only zombies with mobility abilities will spawn",
            "Only Reinhardt {0} and Wrecking Ball {1} zombies will spawn".format(heroIcon(Hero.REINHARDT), heroIcon(Hero.WRECKING_BALL))
        ][localPlayer.pregameZombieVote]),
        "Change Vote (Press [{0}])".format(inputBindingString(Button.ABILITY_1)) if isVoting or localPlayer.pregameZombieVote == 0 else [],
        HudPosition.LEFT,
        1,
        startMenuZombieColorList[localPlayer.pregameZombieVote],
        startMenuZombieColorList[localPlayer.pregameZombieVote],
        startMenuZombieColorList[localPlayer.pregameZombieVote],
        HudReeval.VISIBILITY_STRING_AND_COLOR
    )
    # Objective Type: arrays follow ObjectiveType IDs.
    startMenuObjectiveColorList = decodeColorPalette(NL_OBJECTIVE_MENU_COLORS_OFFSET, NL_OBJECTIVE_MENU_COLORS_LEN)
    hudText(
        getPlayers(Team.1),
        [
            "Objective Type: No Preference",
            "Objective Type: Showdown {0}".format(abilityIconString(Hero.BRIGITTE, Button.ULTIMATE)),
            "Objective Type: Bosses {0}".format(iconString(Icon.WARNING)),
            f"Objective Type: Biomorphing {iconString(Icon.RECYCLE)}",
            f"Objective Type: Survivor Rescue {iconString(Icon.HALO)}",
            "Objective Type: Kill Zone {0}".format(iconString(Icon.RING_THICK) if not (ceil(getTotalTimeElapsed() * 1.25) % 2) else iconString(Icon.RING_THIN)),
            "Objective Type: Zombie Egg {0}".format(iconString(Icon.RADIOACTIVE)),
            "Objective Type: Satellite Uplink {0}".format(iconString(Icon.MOON)),
            f"Objective Type: Snowball Run {iconString(Icon.ASTERISK)}",
            "Objective Type: Mixed Objectives {0}".format(iconString(Icon.SPIRAL))
        ][localPlayer.pregameObjectiveVote],
        padLeftHudText([
            " ",
            "Players must contest a point against zombies",
            "Spawns giant versions of zombies",
            "Deposit zombie parts and blood to earn power-ups",
            "Find a survivor and escort them to the extraction site",
            "Clear zombies from a designated area",
            "Survivors must destroy an object that is spawning zombies",
            "Survivors must repair terminals to communicate with a satellite",
            "Roll three snowballs into a snowman to freeze zombies in sight",
            "Randomly assigns all types of objectives"
        ][localPlayer.pregameObjectiveVote]),
        "Change Vote (Press [{0}])".format(inputBindingString(Button.ABILITY_2)) if isVoting or localPlayer.pregameObjectiveVote == 0 else [],
        HudPosition.LEFT,
        2,
        startMenuObjectiveColorList[localPlayer.pregameObjectiveVote],
        startMenuObjectiveColorList[localPlayer.pregameObjectiveVote],
        startMenuObjectiveColorList[localPlayer.pregameObjectiveVote],
        HudReeval.VISIBILITY_STRING_AND_COLOR
    )
    #Enhancement
    startMenuEnhancementColorList = decodeColorPalette(NL_ENHANCEMENT_MENU_COLORS_OFFSET, NL_ENHANCEMENT_MENU_COLORS_LEN)
    createStartMenuEnhancementHud()
    createStartMenuAugmentHud()


rule "END VOTING":
    @Condition isVoting == true
    @Condition isPregameSetup == true
    @Condition getMatchTime() < pregamePreparationDuration
    @Condition getPlayers(Team.1).any(lambda player: player.pregameState > PregameState.SELECTING_HERO)
    
    pregameCountdown = pregamePreparationDuration
    startRule(determineZombieMode)
    #Waits until votes have been counted
    waitUntil(not isVoting or not isPregameSetup, Math.INFINITY)
    # Votes share runtime trade/path storage; a resumed menu writer must not touch it.
    if not isPregameSetup:
        return
    getPlayers(Team.1).pregameChallengeVote = challengeSetting
    getPlayers(Team.1).pregameZombieVote = zombieSetting
    getPlayers(Team.1).pregameObjectiveVote = objectiveTypeSetting
    bigMessage(getPlayers(Team.1), "Voting has ended!")
    # Reset the timer, then apply readiness even if nobody changes state after voting.
    if pregameCountdown:
        setMatchTime(pregameCountdown)
        shortenPrematchTimer()


rule "MUSIC/ANNOUNCER CONTROL":
    @Condition isVoting != true
    @Condition isPregameSetup == true
    
    if getMatchTime() < 20:
        enableMusic()
        enableAnnouncer()
        waitUntil(getMatchTime() > 20 or not isPregameSetup, 60)
    else:
        disableMusic()
        disableAnnouncer()
        waitUntil(getMatchTime() < 20 or not isPregameSetup, 60)
    if ruleCondition:
        loop()


# Synchronous helper inputs/result; consume them before any wait or asynchronous startRule.
#!define voteWinnerCounts tmp1
#!define voteWinnerResult tmp2
#!define voteWinnerIndex tmp0
#!define isZombieModeVote tmp3

def determineZombieMode():
    @Name "determineZombieMode"
    
    zombieSetting = ZombieMode.NO_PREFERENCE
    # The no-preference menu entry is enabled, but must count as zero votes.
    voteWinnerCounts = zombieVoteList
    isZombieModeVote = true
    countModeVotes()
    zombieVoteList = voteWinnerCounts
    zombieSetting = voteWinnerResult
    # Default to All Zombies when no enabled mode received votes.
    if zombieSetting == ZombieMode.NO_PREFERENCE:
        zombieSetting = ZombieMode.ALL_ZOMBIES
    startRule(determineChallenge)
    startRule(setZombieMode)


def setZombieMode():
    @Name "setZombieMode"
    
    # Keep the zombie prefix aligned with spawn weights and difficulty tables.
    botHeroList = heroCatalogConst.slice(0, ZOMBIE_SPAWN_HERO_COUNT)
    #Zombie types without a boss variation
    botSpawnRateList = numbersList.slice(NL_SPAWN_MODE_OFFSETS[zombieSetting], ZOMBIE_SPAWN_HERO_COUNT)


def determineChallenge():
    @Name "determineChallenge"
    
    challengeSetting = Challenge.NO_PREFERENCE
    # Exclude no-preference votes from the winner comparison.
    challengeVoteList[Challenge.NO_PREFERENCE] = 0
    # challengeVoteIndex: challenge vote index, to count active players voting for each enabled challenge.
    #!define challengeVoteIndex tmp0
    # challengeWeightedVoteSum: sum of challenge IDs weighted by votes, to calculate the average challenge vote.
    #!define challengeWeightedVoteSum tmp1
    challengeWeightedVoteSum = 0
    for challengeVoteIndex in range(Challenge.NONE, len(challengeVoteList)):
        challengeVoteList[challengeVoteIndex] = len(getPlayers(Team.1).filter(lambda player: player.isPlayerActive and player.pregameChallengeVote == challengeVoteIndex)) if challengeVoteList[challengeVoteIndex] else -1
        # challengeWeightedVoteSum: running weighted sum including this challenge, for the average used to break ties.
        challengeWeightedVoteSum += challengeVoteList[challengeVoteIndex] * challengeVoteIndex
    # challengeAverageVote: average challenge vote, to choose the closer challenge when vote counts tie.
    #!define challengeAverageVote tmp1
    challengeAverageVote /= len(getPlayers(Team.1).filter(lambda player: player.pregameChallengeVote > Challenge.NO_PREFERENCE))
    # Reuse the exhausted count-loop index to hold the highest vote count.
    #!define challengeHighestVotes tmp0
    challengeHighestVotes = sorted(challengeVoteList).last()
    if challengeHighestVotes > 0:
        # Index of the minimum distance keeps the earliest candidate on a tie.
        #!define challengeTieDistances tmp2
        challengeTieDistances = challengeVoteList.map(lambda votes, index: abs(index - challengeAverageVote) if votes == challengeHighestVotes else Math.INFINITY)
        challengeSetting = challengeTieDistances.index(sorted(challengeTieDistances)[0])
    else:
        challengeSetting = Challenge.NONE
    startRule(determineObjectiveType)


def determineObjectiveType():
    @Name "determineObjectiveType"
    
    # Count on a copy so the fallback can read the original availability flags.
    voteWinnerCounts = objectiveTypeVoteList
    isZombieModeVote = false
    countModeVotes()
    objectiveTypeSetting = voteWinnerResult
    # Default to Mixed Objectives when enabled; otherwise pick an enabled type.
    if objectiveTypeSetting == ObjectiveType.NO_PREFERENCE:
        if objectiveTypeVoteList[ObjectiveType.MIXED_OBJECTIVES]:
            objectiveTypeSetting = ObjectiveType.MIXED_OBJECTIVES
        else:
            while not objectiveTypeSetting or not objectiveTypeVoteList[objectiveTypeSetting]:
                objectiveTypeSetting = random.randint(ObjectiveType.SHOWDOWN, ObjectiveType.MIXED_OBJECTIVES - 1)
    isVoting = false
    startRule(setObjectiveType)


def countModeVotes():
    # The no-preference entry is enabled in the menu but always counts as zero.
    voteWinnerCounts[0] = 0
    voteWinnerResult = 0
    for voteWinnerIndex in range(1, len(voteWinnerCounts)):
        voteWinnerCounts[voteWinnerIndex] = len(getPlayers(Team.1).filter(
            lambda player: player.isPlayerActive
            and (player.pregameZombieVote if isZombieModeVote else player.pregameObjectiveVote) == voteWinnerIndex
        )) if voteWinnerCounts[voteWinnerIndex] else -1
        # The winner always refers to an earlier index. Counting uses no RNG.
        modeVoteMargin = voteWinnerCounts[voteWinnerIndex] - voteWinnerCounts[voteWinnerResult]
        if modeVoteMargin > 0:
            voteWinnerResult = voteWinnerIndex
        elif not modeVoteMargin:
            if voteWinnerResult and not random.randint(0, 1):
                voteWinnerResult = voteWinnerIndex


def setObjectiveType():
    @Name "setObjectiveType"
    
    #Wait until game begins
    waitUntil(isGameInProgress() and not isPregameSetup, Math.INFINITY)
    # The menu palette is gone. Keep the count across placement waits until objectivesManagement.
    missionCount = createWorkshopSettingInt("General", "Number of Objectives", DEFAULT_OBJECTIVE_COUNT, 0, 100)
    # Only promote Snowball Run if it landed in a playable slot, never the extraction placeholder.
    mixedObjectiveTypeList = sorted(
        random.shuffle(mixedObjectiveTypeList),
        lambda mode, i: -1 if i < missionCount and mode == ObjectiveType.SNOWBALL_RUN else i
    ) if objectiveTypeSetting == ObjectiveType.MIXED_OBJECTIVES else [objectiveTypeSetting]
    # Repeating the permutation preserves the exclusion of the previous pool-size minus one modes.
    while len(objectiveTypeList) <= missionCount:
        objectiveTypeList.append(mixedObjectiveTypeList[len(objectiveTypeList) % max(1, len(mixedObjectiveTypeList))])
        refreshCurrentObjectiveType()
        missionPlacementAttemptCount = 0
        while len(objectivePositionList) < len(objectiveTypeList):
            #Limits possible map grid points to set min and max range from last created objective position
            missionCandidatePosition = random.choice(mapGridList if not objectivePositionList else mapGridList.filter(lambda x: distance(x, objectivePositionList.last()) > objectiveSpacingList[0] and distance(x, objectivePositionList.last()) < min(100, objectiveSpacingList[0] * 3)))
            missionCandidatePosition += Vector.UP
            wait()
            #Minimum objective spacing
            if not objectivePositionList or objectivePositionList.slice(len(objectivePositionList) - 5, 5).all(lambda x: distance(missionCandidatePosition, x) > objectiveSpacingList[1]):
                #Ensures bosses spawn with head room
                if objectiveTypeList.last() != ObjectiveType.BOSSES or isInLoS(missionCandidatePosition + vect(0, 0, 0), missionCandidatePosition + 10 * Vector.UP):
                    objectivePositionList.append(missionCandidatePosition)
                    refreshCurrentObjectivePosition()
                    missionPlacementAttemptCount = 0
            missionPlacementAttemptCount++
            #If Too many attempts
            if missionPlacementAttemptCount > 50:
                # Preserve both removals and refresh the head after each one.
                #!define missionRollbackIndex tmp0
                for missionRollbackIndex in range(2):
                    del objectivePositionList[objectivesRemaining]
                    refreshCurrentObjectivePosition()
                missionPlacementAttemptCount = 0
    #Last objective must be extraction objective
    objectiveTypeList[missionCount] = ObjectiveType.SHOWDOWN
    refreshCurrentObjectiveType()
    objectivesManagement()
    isGameplayActive = true
