#!mainFile "../../main.opy"

# Remove the debug.opy include from main.opy to disable all debug rules.
# main.opy enables playMoreEffects, raising the shared effect/beam/icon limit to 256.

rule "[debug] snky buffs":
    @Event eachPlayer
    @Condition DEBUG
    @Condition "{0}".format(eventPlayer) == "snky"
    @Condition eventPlayer.hasSpawned()
    @Condition isGameplayActive

    # Reapply after respawns, hero changes and power-ups that overwrite healing dealt.
    if DEBUG_MEGA_STATS:
        eventPlayer.setDamageDealt(1000)
        eventPlayer.setHealingDealt(10000)
        eventPlayer.setMaxHealth(10000)

    # debug(wrestlerPullTarget)
    wait(3)
    # eventPlayer.setUltCharge(100)
    eventPlayer.powerUpItemId = PowerUpItem.EXTRA_HERO + getAllHeroes().index(Hero.REINHARDT)
    # The stack slot belongs to other state when a different enhancement is selected.
    # if eventPlayer.enhancementId == Enhancement.BULKING_SEASON:
    #     eventPlayer.enhancementBulkStacks = 300
    #     applyBulkingSeasonStats()
    # elif eventPlayer.enhancementId == Enhancement.VITAL_CHARGE:
    #     eventPlayer.vitalChargeEnergy = 1000

    # wait(0.5, Wait.ABORT_WHEN_FALSE)
    # if ruleCondition:
    #     loop()


rule "[debug] Resource usage and server load":
    @Condition SERVER_LOAD_UI
    # START GAME and WIN/LOSS CONDITIONS destroy all HUD texts. Recreate this one
    # after either phase changes, allowing their cleanup actions to finish first.
    waitHalfSecond()
    if DEBUG_ENABLE_INSPECTOR:
        logToInspector(f"[server load HUD] init (pregame={isPregameSetup}, gameplay={isGameplayActive})")
    hudSubheader(getAllPlayers().filter(lambda player: not player.isDummy() and "{0}".format(player) == "snky"), "Texts: {0}/128 | Effects: {1}/256\nServer load: {2}{3}".format(getNumberOfTextIds(), getNumberOfEntityIds(), "{0} | Avg (2s): {1} | Peak (2s): {2}".format(getServerLoad(), getAverageServerLoad(), getPeakServerLoad()), f"\nMap: {__getCurrentMap__()} ({getCurrentGamemode()})\nMap grid: {len(mapGridList)}/900"), HudPosition.RIGHT, -10, Color.WHITE, HudReeval.VISIBILITY_AND_STRING, SpecVisibility.NEVER)
    debugHud = getLastCreatedText()
    # evalOnce captures the phase at HUD creation; the other operands keep updating.
    waitUntil(isPregameSetup != evalOnce(isPregameSetup) or isGameplayActive != evalOnce(isGameplayActive), Math.INFINITY)
    destroyHudText(debugHud)
    loop()


rule "[debug] init":
    @Condition DEBUG_ENABLE_INSPECTOR
    # The post-compile hook replaces these markers in the exported string.
    logToInspector(f"Map: {__getCurrentMap__()} ({getCurrentGamemode()})\nVersion: {VERSION} ({BUILD_DATE()})\nBuild: __ZSM_BUILD_HASH__\nElements: __ZSM_BUILD_ELEMENTS__")


rule "[debug] Log match completion":
    @Condition DEBUG_ENABLE_INSPECTOR
    @Condition isMatchComplete() == true

    logToInspector("[match] Match completed")


rule "[debug] Log sustained server load":
    @Condition DEBUG_ENABLE_INSPECTOR
    @Condition getAverageServerLoad() >= 255

    logToInspector(f"[server load] Avg (2s) reached 255\nobjective={currentObjectiveType}\nzombies={getNumberOfPlayers(Team.2)}\nqueued={len(botSpawnTimeList)}\neffects={getNumberOfEntityIds()}\ntexts={getNumberOfTextIds()}")
    waitUntil(getAverageServerLoad() < 255, Math.INFINITY)
    logToInspector(f"[server load] Avg (2s) recovered to {getAverageServerLoad()}")


rule "[debug] Log bot AI activity":
    @Condition DEBUG_BOT_AI_LOGS_ACTIVE
    @Condition isGameplayActive == true

    debugBotTargetScans = 0
    debugBotTargetMisses = 0
    debugBotTeleportAttempts = 0
    debugBotTeleportCacheHits = 0
    debugBotTeleportSuccesses = 0
    debugBotTeleportNoTargets = 0
    wait(1, Wait.ABORT_WHEN_FALSE)
    # Sample how many bots are still teleporting with no targets at log time.
    # teleNoTargets above counts search iterations over the whole interval.
    #!define debugBotTeleportNoTargetBots (len(getPlayers(Team.2).filter(lambda zombie: zombie.botIsTeleporting)) if playerTargetList == [] else 0)
    logToInspector(f"[bot AI] zombies={getNumberOfPlayers(Team.2)} avg={getAverageServerLoad()} peak={getPeakServerLoad()} spawnPoints={len(botSpawnPointList)} scans={debugBotTargetScans} misses={debugBotTargetMisses} teleSearch={debugBotTeleportAttempts} teleCacheHits={debugBotTeleportCacheHits} teleOk={debugBotTeleportSuccesses} teleNoTargets={debugBotTeleportNoTargets} teleNoTargetBots={debugBotTeleportNoTargetBots}")
    loop()


#!include "input_test.opy"
#!include "team1_survival.opy"
