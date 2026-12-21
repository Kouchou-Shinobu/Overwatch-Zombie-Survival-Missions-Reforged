#!mainFile "../../main.opy"

#!include "enums.opy"

# Synchronous placement helper outputs; consume before waits or asynchronous work.
#!define isEnhancementPlacementInvalid tmp0
#!define enhancementPlacementPosition tmp1

#!define healthpacksCureNormally (difficultySetting < Difficulty.EXPERT or getMatchTime() > matchEndTime)

# Shared targeting geometry. Vector addition uses the player's feet.
#!define playerBodyCenter(player) ((player + player.getEyePosition()) * 0.5)

# Power-ups, supply drops and snowballs share the same aim tolerance. Each checks its own reach.
macro isAimingAtPickup(player, target):
    distance(target, player.getEyePosition() + player.getFacingDirection() * distance(player.getEyePosition(), target)) < 0.5

# Native offensive + defensive assist count for Vital Charge's earned-energy formula.
#!define earnedAssists(player) (player.getStatistic(Stat.OFFENSIVE_ASSISTS) + player.getStatistic(Stat.DEFENSIVE_ASSISTS))

# Icon tables, indexed by their corresponding selection ID.
#!define ENHANCEMENT_ICONS enhancementIconListConst
#!define AUGMENT_ICONS augmentIconListConst
#!define AUGMENT_COLORS augmentColorListConst
# Name tables, indexed by selection ID.
#!define ENHANCEMENT_NAMES enhancementNameListConst
#!define AUGMENT_NAMES augmentNameListConst
# Melee-augment hero tables, checked by hero.
#!define TELEKINESIS_MELEE_WEAPON_HEROES augmentMeleeWeaponHeroListConst
#!define TELEKINESIS_MELEE_BUTTON_WEAPON_HEROES augmentMeleeBtnHeroListConst

# Global variables

# Naming: booleans start with is; stable arrays end with List.
# Objective-type prefixes identify dedicated state; shared/polymorphic slots use neutral names.
# Use a role alias in each objective; neutral *Slot globals describe storage, not gameplay meaning.
# Shared names remain appropriate where the meaning is common (objectiveRad, objectiveColor, bossStateList).
# numbersList is owned by compressed numbers.opy; debugHud is owned by debug.opy.

# Shared scratch slots.
# Define a semantic #!define alias next to each use; access scratch through that alias.
# Finish scratch use before wait/waitUntil or async calls; use separate slots for simultaneous values.
# Synchronous helper arguments/results require an explicit, audited contract; other calls may overwrite scratch.
# Capture scratch references in reevaluated visuals with evalOnce, and document each assignment locally.
globalvar tmp0  # Synchronous scratch, including Rescue path index and Anran spawn source; assign before use, never retain across waits/async work.
# Duration in seconds, consumed synchronously by noCooldowns().
#!define noCooldownsDuration tmp0
# Set immediately before detachHitchhikerPassenger(); read only by that synchronous call.
#!define hitchhikerLandAtCarrier tmp0
globalvar tmp1  # Second synchronous scratch value, including bot teleport pivot, selectTarget candidates and barricade push side; never retain across waits/async work.
#!define botTeleportPivot tmp1
globalvar tmp2  # Third synchronous scratch value, including barricade's current target, mutation color captured with evalOnce for the outline, and the on-hit enhancements' health gate; no live reads across waits/async work.
globalvar tmp3  # Fourth synchronous scratch value, including barricade impulse vertical angle and the on-hit enhancements' victim; assigned and consumed within the same loop iteration, no reads across waits/async work.
playervar barrierPushDirections  # Team 1: front and back push directions until the owner replaces the wall.
# Team 2: terrain angle under this zombie, shared by all walls until barrierSlopeUntil.
#!define barrierSlopeAngle barrierPushDirections
globalvar hasSupplyDropLanding  # Mirrors the landing position sentinel. Both writes precede waits.
# Synchronous inputs to selectBotTarget(). An empty candidate list requests fresh checks.
#!define botTargetProbeCandidates tmp2
#!define botTargetProbeVisible tmp3
# Pyrotechnic and Vital Charge share the victim in tmp3. Only scripted hits need
# the pre-hit health in tmp2. Consume both synchronously before any wait.
#!define enhancementHitHealthBefore tmp2
#!define enhancementHitVictim tmp3

# Synchronous selectPullAimTarget contract: tmp1 inputs PullAimMode;
# tmp0 returns the selected player (or Null), tmp2 is clobbered, tmp3 returns the eye position.
# tmp1 becomes the body origin after mode-dependent filtering. tmp3 holds the eye position.
# The helper has no waits or nested calls. Consume/copy the result before waits;
# reevaluated visuals must use persistent storage or snapshot the result.
#!define pullAimCandidates tmp0
#!define pullAimTarget tmp0
#!define pullAimMode tmp1
#!define pullAimRange tmp2
#!define pullAimEyePosition tmp3
#!define pullAimOrigin tmp1

# Phase-owned storage, NOT scratch: values may survive waits and reevaluation.
# START GAME removes all pregame HUD/world text before mission generation can resume.
# Never restart menu/voting writers after this boundary; initialize each new role before reading it.
globalvar phaseSlot0  # Menu zombie palette -> mission count during placement -> objective-visual cleanup index.
#!define startMenuZombieColorList phaseSlot0
#!define missionCount phaseSlot0
#!define objectiveVisualCleanupIndex phaseSlot0

globalvar phaseSlot1  # Menu objective palette -> placement attempts / Biomorphing cleanup / Satellite or Snowman countdown.
# After mission placement, only the current objective can own this counter.
#!define startMenuObjectiveColorList phaseSlot1
#!define missionPlacementAttemptCount phaseSlot1
#!define biomorphingCleanupIndex phaseSlot1
#!define satelliteFiringStepsRemaining phaseSlot1
#!define snowmanWavesRemaining phaseSlot1

globalvar phaseSlot2  # Menu enhancement palette -> search range, then terminal or snowball spacing.
#!define startMenuEnhancementColorList phaseSlot2
#!define objectivePlacementRange phaseSlot2
#!define objectiveMinPointSpacing phaseSlot2

globalvar phaseSlot3  # Challenge votes (startup/global/player menu) -> Biomorphing names (subroutines, Biomorphing HUD/drops).
#!define challengeVoteList phaseSlot3
#!define biomorphingResourceNameList phaseSlot3

globalvar phaseSlot4  # Objective votes (startup/global/player menu) -> Biomorphing colors (subroutines, drops/player icons).
#!define objectiveTypeVoteList phaseSlot4
#!define biomorphingResourceColorList phaseSlot4

globalvar phaseSlot5  # Zombie votes (startup/global/player menu) -> resource-type queue, initialized by BIOMORPHING GOAL START.
#!define zombieVoteList phaseSlot5
#!define biomorphingQueuedTypeList phaseSlot5

globalvar phaseSlot6  # Menu challenge title palette -> extraction flight destination.
#!define startMenuChallengeTitleColorList phaseSlot6
#!define extractionFlightDestination phaseSlot6

globalvar phaseSlot7  # Pregame preparation duration -> extraction flight speed.
# Startup caches the Workshop setting for timer checks and reevaluated menu text.
#!define pregamePreparationDuration phaseSlot7
# WIN/LOSS CONDITIONS initializes the speed before evacSurvivorList.
#!define extractionFlightSpeed phaseSlot7

globalvar phaseSlot8  # Mixed objective pool (startup/generation) -> nukeMap explosion counter, on victory or defeat AFTER generation.
#!define mixedObjectiveTypeList phaseSlot8
#!define finaleExplosionIndex phaseSlot8

globalvar phaseSlot9  # Menu enhancement icons -> Biomorphing goal text (goal rule/HUD); START GAME restores null after menu cleanup.
#!define enhancementOptionList phaseSlot9
#!define biomorphingGoalText phaseSlot9

globalvar phaseSlot10  # Menu spacing/readiness (0 -> 40) -> current objective type.
# Menu values cannot match objective IDs 1-8; START GAME restores the empty queue head before generation.
# The final menu angle writer is phase-guarded, including after scene-setup waits.
#!define startMenuSpacingAngle phaseSlot10
#!define currentObjectiveType phaseSlot10

globalvar biomorphingGoalColor  # Initialized at START GAME, independently of the still-active pregame camera.
globalvar currentObjectivePosition  # Mirrors the objective queue head, including moving eggs.

#!include "immutable_defaults.opy"
globalvar isPregameSetup        # Pregame hero selection/voting is active; cleared by START GAME before gameplay activation.
globalvar isSpecialGameMode     # TDM, CTF, PUSH or CONTROL uses alternate menu/spawn handling.
globalvar isGameplayActive      # Objectives are generated and combat is active; cleared when the match outcome is decided.
globalvar matchStartReviveEndsAt # Elapsed-time deadline for opening defeat protection, set by START GAME.
# Only unset/0, false or true; uiPhaseAndId relies on this contract (WORKSHOP_NATIVE_UI_CORRUPTION.md).
globalvar isOvertimeActive      # Prevents repeated overtime activation and zombie relocation on standard modes.
globalvar isVoting              # Global pregame vote is open; separate from each player's isPregameVoting field.
globalvar difficultySetting     # Cached player count; compared with Difficulty thresholds and used directly for scaling.
globalvar challengeSetting      # Challenge ID, retained after pregame voting.
globalvar zombieSetting         # Selected zombie roster/spawn-rate mode, retained after pregame voting.
globalvar objectiveTypeSetting  # Selected objective mode or Mixed setting; differs from the current objective type.
globalvar matchEndTime          # Native-gamemode timer offset: zero or 0.1, used as the match-time floor.
globalvar numberOfBots          # Configured zombie population target, including queued replacements.
globalvar isMeleeInfectionEnabled # Match setting cached for zombie bites.

# Map grid and spawn-position caches.
globalvar walkCenter                  # Walkable map center used for grid generation, the menu and player teleportation.
globalvar mapGridList                 # Cached walkable map positions used by objectives, teleports, supplies and the finale.
globalvar attackSpawnRooms            # Standard modes: list of spawn-room positions; the unused CTF fallback stores one position.
globalvar activeAttackSpawnRoom       # Currently activated spawn-room position; may differ from the room being tested.
globalvar spawnRoomIndex              # Room index during pregame recording/rotation and in-match safe-room selection.
globalvar botSpawnPointList           # Unique confirmed zombie teleport positions, oldest first and capped.
globalvar botSpawnPointLoadUntilList  # Whole elapsed second when a point's reuse penalty reaches zero.
globalvar botSpawnWaypointList        # Movement waypoints; both companion arrays share the position index.
globalvar customTeleportPositionList  # Special teleport positions transferred from dying bots to replacement bots.
globalvar botSpawnTimeList            # Queued zombie replacement deadlines in elapsed game time, earliest first.

# Cameras keep reevaluating these coordinates until each player's initialization finishes.
# Their lifetime overlaps mission initialization; do not share them with gameplay storage.
globalvar startPos                       # Center/aim position of the pregame hero-selection scene.
globalvar startCamPos                    # Pregame camera position used to place players and world text.

# Shared objective generation and runtime state.
globalvar objectivePositionList          # Queued objective positions; index zero is current, the final entry is extraction.
globalvar objectiveTypeList              # Queued objective types aligned with objectivePositionList.

# Keep these head caches synchronized immediately after every queue mutation, before waits/calls.
# objectiveValue remains the separate type snapshot published by the objective visuals.
# currentObjectiveType uses phaseSlot10 above; currentObjectivePosition has independent storage.
# During the menu, type predicates still see a non-objective ID (0 or 40); after cleanup both mirror their queue heads.
globalvar objectiveSpacingList           # Consecutive/minimum placement distances calculated from the map-grid size.
globalvar objectiveValue                 # Current type snapshot published when global objective visuals are refreshed.
globalvar objectiveProgressSlot          # Shared progress storage; generic reset in objectivesManagement, role-specific HUD/rules below.
#!define objectiveProgress objectiveProgressSlot
#!define showdownCapturePercent objectiveProgressSlot
#!define biomorphingCapturePercent objectiveProgressSlot
#!define killZoneEliminationScore objectiveProgressSlot
#!define objectiveBossHealthPercent objectiveProgressSlot
#!define satelliteTerminalProgressList objectiveProgressSlot
globalvar objectiveDescription           # Current task description displayed by the global match HUD.
globalvar objectiveColor                 # Shared objective visual color, including Showdown progress-loss flashes.
globalvar incompleteObjectiveType        # Queue head while the objective is incomplete, otherwise No Preference.
globalvar isObjectiveComplete            # Requests objective advancement and coordinates objective/player recovery rules.
globalvar objectivePlayerList            # Players currently capturing, repairing, depositing resources or extracting.
globalvar objectiveEntityIdList          # Global objective effect/text/icon/progress-bar IDs retained for cleanup.
globalvar objectivePositionsSlot         # Biomorphing drops, Satellite terminals or three snowball bases followed by the snowman site.
#!define objectivePositionsList objectivePositionsSlot
#!define biomorphingResourcePositionList objectivePositionsSlot
#!define satelliteTerminalPositionList objectivePositionsSlot
#!define snowballBaseList objectivePositionsSlot

globalvar objectivePlacementSlot         # Mission generation, then Rescue spawn candidate or terminal/snowball grid pool across retries.
#!define missionCandidatePosition objectivePlacementSlot
#!define rescueCandidatePosition objectivePlacementSlot
#!define objectivePointPool objectivePlacementSlot
# The grid pool is cleared before the ring is built. Keep its floor point through the freeze waves.
#!define snowmanSite objectivePlacementSlot

globalvar objectiveMotionSlot            # Rescue saved radius, Kill Zone center or stacked snowball indices from largest to smallest.
#!define rescueSavedRadius objectiveMotionSlot
#!define killZoneCenter objectiveMotionSlot
#!define stackedSnowballList objectiveMotionSlot

globalvar objectiveCheckpointSlot        # Generic reset, then Showdown/Biomorphing checkpoint or Snowball Run radii.
#!define objectiveNextCheckpoint objectiveCheckpointSlot
#!define showdownNextCheckpoint objectiveCheckpointSlot
#!define biomorphingNextCheckpoint objectiveCheckpointSlot
# Separate from objectiveProgressSlot, which the Showdown kill bonus can write outside its objective rule.
#!define snowballRadiusList objectiveCheckpointSlot

globalvar objectiveQueueSlot             # Showdown contesting zombies, Biomorphing goal queue or carriers by snowball index.
#!define showdownContestingZombieList objectiveQueueSlot
#!define biomorphingGoalQueueList objectiveQueueSlot
#!define snowballCarrierList objectiveQueueSlot

globalvar objectiveActorSlot             # Generic reset, then Rescue NPC, Satellite laser target or finished snowman's bottom sphere center during freeze waves.
#!define objectiveActor objectiveActorSlot
#!define rescueSurvivor objectiveActorSlot
#!define satelliteLaserTarget objectiveActorSlot
#!define snowmanWaveCenter objectiveActorSlot

# Biomorphing objective: goals, resources and deferred drops.
globalvar isBiomorphingGoalPending         # Requests Biomorphing resource cleanup and initialization of the next resource goal.
globalvar biomorphingResourceTypeList      # Types of dropped resources, indexed with the shared resource-position list.
globalvar biomorphingDeferredTypeList      # Queued resource types awaiting orb creation after their holders die.
globalvar biomorphingDeferredPositionList  # World positions aligned with biomorphingDeferredTypeList.
globalvar biomorphingResourceTextIdList    # World-text IDs for dropped resources, retained until pickup or goal cleanup.
globalvar biomorphingResourceEffectIdList  # Effect IDs for dropped resource orbs, retained until pickup or goal cleanup.

# Extraction and shared match-ending visuals.
globalvar extractionSpeedUp            # Dome shrink speed (startup -> subroutines/extraction), starts at 2.5; separate from the late-written menu angle.
globalvar evacSurvivorList             # Snapshot of extracted players, also used to exclude survivors from finale kills.

# Supply drops and ground power-ups.
globalvar supplyDropLandingPosition  # Target ground position where the current supply drop will land.
globalvar supplyDropSearchCandidates # Bounded randomized snapshot owned by the supply-drop search across its waits.
globalvar isSupplyDropOpen           # Drop is open, or no drop has spawned yet; allows generation of the next drop.
globalvar supplyDropPowerUpCount     # Configured number of power-ups spawned when a supply drop is opened.
globalvar supplyPowerUpIdList        # Ground item IDs, including the hero index for snowman rewards.
globalvar supplyPowerUpPositionList  # Ground power-up positions indexed by the same item list.
globalvar supplyPowerUpTextIdList    # World-text IDs for removing item labels on pickup or exchange.
globalvar supplyPowerUpEffectIdList  # Effect IDs for removing item orbs on pickup or exchange.

# Player roster, reconnect state and revival.
globalvar playerTargetList        # Active zombie targets; can temporarily include the NPC being rescued.
globalvar userNameList            # Recorded player names used to restore state when a user rejoins.
globalvar playerStatsList         # Per-user death status, timers and last position, indexed with userNameList.
globalvar healthpackPositionList  # Discovered health-pack positions for cure indicators.
globalvar mustReviveTime          # Allowed rescue time; starts at 60 and decreases after permanent player deaths.

# Shared zombie stats, mutations and boss state.
globalvar botHeroList            # Zombie hero order used to index spawn weights and all per-hero stat tables.
globalvar botSpawnRateList       # Per-hero spawn weights; Zombie Shuffle can reorder them during gameplay.
globalvar botDifficultyStatList  # Selected stat table, with a zero fallback row before the hero rows.
globalvar availableMutationList  # Enabled mutation IDs configured through Workshop settings.
globalvar miniBossList           # Current miniboss membership, independent of the large objective boss/egg.
globalvar bossStateList          # Shared Bosses/Zombie Egg state: boss player at index 0, head-height measurement at index 1.
#!define bossesStateList bossStateList
#!define zombieEggStateList bossStateList
globalvar missionBossActor  # Mirrors index 0 whenever the actor is assigned or cleared.
globalvar isSmolderEventActive   # Global Winston/Smolder phase affecting spawns, abilities, effects and player HUD.

# Bosses objective: hero rotation.
globalvar bossesAvailableHeroList  # Bosses-only hero rotation; retained between Bosses objectives until the pool is exhausted.
globalvar objectivesRemaining = -1  # Position queue length minus the extraction entry; refreshed with its head.

# Player variables

# Gameplay uses role aliases; neutral slots describe storage.
# Team-exclusive sharing is per receiver: never write a bot role on Team 1 or a player role on Team 2.
# Human zombie votes give way to snowball ownership. Rescue paths live on separate Team 1 dummies.
# END VOTING aborts after the phase boundary; all pregame visuals are destroyed before runtime.
# Keep pregameState for late joins, botBaseHealth for unscoped Kill Zone reads,
# and botBiteDamage for the shared explosion helper. Keep default-only reads on both teams separate.

# Team 2 zombies: AI, abilities, bosses and bot visuals.
playervar botBiteDamage  # Difficulty/hero-scaled zombie bite damage, also used by zombie abilities and explosions.
playervar botDamageDealtPct  # The percentage applied during bot initialization, retained across forced hero changes.
# Human only: positive Extra Hero deadline, -1 on death until the original hero returns, zero when inactive.
#!define extraHeroEndsAt botDamageDealtPct

playervar botBaseHealth  # Configured zombie maximum health, including mutations/boss overrides and recoil thresholds.

# Team 1 players/allied actors: survival, infection and reconnect state.
playervar isPlayerActive  # Player has completed initial menu activation; used by voting, roster and downed-player rules.

playervar isReviving  # Nearby allies are currently advancing this player's revive progress.

playervar reviveDuration  # Required revive duration; restored from reconnect data and increased after revives.

playervar isInfected  # Player infection has activated; infection rules, cures and Zombie Hybrid read this flag.

playervar rescueTimeRemaining  # Time left to rescue a downed player; objective completion adds mustReviveTime; reconnect cache and extraction dome may adjust it.

playervar invisibilityCount  # Stacking invisibility/untargetability counter; hero abilities and Cloaking Device increment/decrement it. Not a boolean.

playervar infectionDamageOverTimeId  # Active player infection damage-over-time ID; Zombie Hybrid stops this same damage instance.

playervar reconnectUserIndex  # Player name index into userNameList/playerStatsList for reconnect restoration.

playervar isAfk  # Player is treated as inactive/AFK and excluded from objectives or extraction counts.

playervar isHeroSwitchRespawn  # False on first spawn, true after switching, -1 during a forced Extra Hero swap and return.

# Enhancements only (enhancement prefix).
playervar enhancementId  # Selected Enhancement enum; pregame selection and runtime behavior.
playervar botAuspexExpiry  # Team 2 only: absolute mark deadline; zero after expiry or death.

# Human Augment storage is independent of enhancements and power-ups.
# Team 2 Wrestler roles are team-exclusive; no bot Augment owns these slots.
# Team 1 slots are owned by the selected augment, including the Rescue NPC's Hitchhiker.
playervar augmentId  # Selected Augment enum; pregame Interact selection, gameplay effects and Rescue Hitchhiker initialization.
playervar augmentState0
# Team 2 Wrestler: carrier reference until release, including carrier disconnect.
# Humans use separate primary enhancement storage; no bot augment uses this slot.
#!define wrestlerZombieCarrier augmentState0
# Scavenger: up to two reserve item IDs, separate from the active powerup and primary enhancement.
# Retained through hero switches; death/manual drop clears it synchronously. Never activated.
#!define augmentScavengerBackpack augmentState0
# Laser Barricade: front and back reference points persist until the owner replaces the wall.
#!define barrierPushPoints augmentState0
# Highrise and Telekinesis next allowed activation time, read by the HUD.
#!define augmentMovementReadyAt augmentState0
# Telekinesis: next allowed Melee-button push; persists across death/hero changes.
# Only a press with eligible targets writes it; the augment HUD reads it live.
#!define augmentMeleePushReadyAt augmentState0
# Dash next charge deadline. Zero when no recharge is running.
#!define augmentDashReadyAt augmentState0
# HIGHRISE next allowed activation time; only written on a successful extra jump.
#!define augmentJumpReadyAt augmentState0
# Hitchhiker passenger owns the carrier reference for attachment, health sharing and HUD. Zero when detached.
#!define hitchhikerCarrier augmentState0

playervar augmentState1
# Laser Barricade unit edge direction; persists for collision checks.
#!define augmentBarrierEdgeDirection augmentState1
# Telekinesis hero snapshot; an interrupted attack cannot resume for a different hero.
#!define augmentMeleeHero augmentState1
# Telekinesis target-loop index, after the windup's hero snapshot has been consumed; no waits or live captures.
#!define augmentMeleeTargetIndex augmentState1
# Hitchhiker passenger: extra health-pool ID while attached, absolute reattach
# deadline while detached. Remove the pool before switching the slot to a deadline.
#!define hitchhikerPassengerPoolId augmentState1
#!define hitchhikerAttachReadyAt augmentState1

playervar augmentState2
# Team 2 Wrestler: carrier hero at pickup, retained until release. No human reader.
#!define wrestlerCarryHero augmentState2
# Laser Barricade: 0 is ready, positive values are placement cooldown seconds.
# Owned by placement across waits and read by the HUD.
#!define augmentBarrierPlacementCooldown augmentState2
# Telekinesis's additional primary-weapon controller owns this profile across waits.
# D.Mon / Ramattra quick melee cancels the primary windup; other quick-melee users do not
# enter that controller. The helper does not modify this retained profile.
#!define augmentWeaponProfile augmentState2
# Dash charges awaiting refill. The default zero gives a full meter on join.
#!define augmentDashSpent augmentState2

playervar augmentState3
# Team 2 Wrestler: throw damage credit retained across the 0.75s wait.
# Pickup never writes this role; the inactive value is dead and needs no reset.
#!define wrestlerThrowDamageCredit augmentState3
# Synchronous cone push source. Telekinesis uses this otherwise free slot on
# Team 1. On Team 2, Wrestler reads the retained throw credit from the same slot.
#!define conePushSource augmentState3
# Laser Barricade center; retained across waits and reevaluated by live effects.
#!define augmentBarrierPosition augmentState3
# HIGHRISE: unset/0, true on activation, false after the damage grace period.
# Only the launch and damage rules write this slot. The damage and glide
# actions check the augment ID before using the shared slot as a boolean.
#!define augmentJumpDamageActive augmentState3

# Mirrors the last gravity write from zombie attacks on a Team 1 player.
playervar zombieGravityActive

# Materialized DoT-gate state: while true, no zombie attack may start a NEW
# damage-over-time effect on this player (bite DoT, infection stacks, rocket/
# gas/boss burns, Bomber explosion). Already ticking DoTs, existing infection
# and direct hit damage are untouched. Written ONLY by
# applyDamageReceivedModifier, which every gate-state edge calls. Read by the
# bite, rocket, Molten Core, gas and explosion rules.
playervar isDotProtected

playervar hitchhikerPassenger  # Passenger reference for carrier cleanup, HUD and infection checks.

playervar hitchhikerCarrierPool  # One-element array with the carrier's extra health-pool ID, or Null when free. The array reserves the carrier until pool cleanup even if the passenger disconnects.

# Engineer: an armor grant may target any Team 1 player, so target-side
# state cannot live in slots owned by the target's own enhancement or augment.
playervar scrapArmorAmount  # Remaining scrap armor up to ENGINEER_ARMOR_MAX. Grants add up to ENGINEER_ARMOR_STACK. Damage depletes scrap before the older Kevlar pool. Cleared on death.

# Team 1 pregame selection and voting.
playervar pregameState  # PregameState hero-selection/readiness state; zero is also the late-join default.

playervar isPregameVoting  # This Team 1 player is adjusting votes; separate from global isVoting.
# Human only after voting: original ultimate charge, saved before each swap until return.
#!define extraHeroSavedUlt isPregameVoting

# Team 1 Survivor Rescue NPC.
playervar rescueLeader  # Team 1 player followed by the Rescue NPC; bot teleport logic reads the NPC's field.

# Biomorphing carriers on both teams.
playervar biomorphingResourceAmount  # Biowaste amount carried by either team; Team 1 deposits it and blood uses sentinel 9999.

# Explosion presentation shared by zombies and Zombie Hybrid.
playervar explosionInnerColor  # Inner explosion color shared by ordinary zombies and Zombie Hybrid.

playervar explosionOuterColor  # Outer explosion color shared by ordinary zombies and Zombie Hybrid.

playervar explosionScale  # Explosion radius/sound multiplier; zombie warning setup and Hybrid initialization assign it.

# Both teams or multiple systems: shared stats, visuals and role-owned storage.
playervar aiThrottleSpeedSlot  # Zombie movement throttle or Team 1 Rescue follow throttle; subroutines, bots and Rescue.
# Zombie per-hero/boss throttle in the range 0..1.
#!define botThrottleSpeed aiThrottleSpeedSlot
# Rescue follow throttle scaled by NPC health.
#!define rescueThrottleSpeed aiThrottleSpeedSlot

playervar recoveryTimeSlot  # Existing Team 1 revive countdown / Team 2 replacement delay; no additional slot sharing.
# Remaining time until a downed Team 1 player is revived.
#!define reviveTimeRemaining recoveryTimeSlot
# Delay assigned to the next zombie replacement; bosses, objectives and air strike may change it.
#!define botRespawnDelay recoveryTimeSlot

macro eventPlayerHasHardCrowdControl = eventPlayer.hasStatus(Status.KNOCKED_DOWN) or eventPlayer.hasStatus(Status.ASLEEP) or eventPlayer.hasStatus(Status.FROZEN) or eventPlayer.hasStatus(Status.STUNNED)

playervar isCrowdControlled  # Live boolean for both teams, set/reset by CROWD CONTROL STATUS. Excludes Rooted.
# The bot CC tracker itself and Team 1 consumers (Hitchhiker carriers, Wrestler,
# augments) read this live flag; zombie behavior rules read the
# delayed flag below so a recent interruption still counts for up to 0.125s.
playervar botIsCrowdControlled  # Delayed Team 2 flag, lags CC exit by up to 0.125s. BOT STUN MANAGEMENT refreshes it; botRespawnInitialization resets it.
# Team 1 only: Dash deadline, zero for all other augments and after expiry or death.
# The bot crowd-control tracker and Wrestler's target check only use Team 2's slot.
#!define augmentDashEndsAt botIsCrowdControlled

playervar actorCountdownSlot  # Team 1 No Cooldowns expiry or Team 2 Blaster charge protection.
# Absolute elapsed time in seconds, cleared by the No Cooldowns rule after cleanup.
#!define noCooldownsEndTime actorCountdownSlot
# Damage received reduction in percentage points. 50 during the rocket windup, zero otherwise.
#!define botBlasterResistPct actorCountdownSlot

playervar controlStateSlot  # Player crowd-control immunity flag or zombie boss return target; hero_tuning/zombie abilities/Bosses.
# Team 1 immunity window after Brute/Downfallen control.
#!define isCrowdControlCooldownActive controlStateSlot
# Boss return target retained across the return animation.
#!define botReturnTarget controlStateSlot

playervar actorAbilitySlot2  # Zombie secondary state, Rescue NPC follow message or human enhancement state.
# Common reset/secondary zombie state.
#!define botAuxiliaryState actorAbilitySlot2
# Temporary follower-selection message above the Rescue NPC.
#!define rescueFollowMessage actorAbilitySlot2
# P.U.P. freeze retry counter on the human owner, retained across retry waits.
#!define enhancementPupFreezeRetryIndex actorAbilitySlot2
# Born to Battle only, mutually exclusive with P.U.P. on humans. The tracker owns
# five numeric button routes (zero only for charge restores) and the hero at index 5.
# The cache and trigger list stay paired through input sampling and cast waits.
# Selection clears the cache. Keep the owner across an empty reserve and recheck
# the hero before sampling the first input after a refill.
#!define enhancementBattleConfig actorAbilitySlot2
# Anran's emergence points for the 0.25 s resurrection pulse; other zombies read this list.
#!define botReigniteSpawnPoints actorAbilitySlot2
# Sombra's current hack beam entity, assigned and destroyed by the melee-hit rule.
#!define botSombraHackBeam actorAbilitySlot2
# Hazard boss melee sequence is in progress.
#!define botIsEnsnarerMeleeActive actorAbilitySlot2

playervar initialMaxHealth  # Cached native/player maximum health before custom scaling; used by infection and Hitchhiker health pools.

# Ramattra only. Is In Alternate Form and Is Using Ability 1 can miss Nemesis.
# Use spawn health so Hitchhiker's live health pools do not shift the threshold.
macro hasNemesisArmor():
    eventPlayer.getMaxHealthOfType(Health.ARMOR) > eventPlayer.initialMaxHealth * 0.4

playervar isAttached  # Actor is attached to a host; zombie attachment and Team 1 Hitchhiker share the same meaning.
# Zombie is attached to another actor.
#!define botIsAttached isAttached
# Hitchhiker passenger is attached; shared Team 1 carrier queries use isAttached.
#!define hitchhikerAttached isAttached

macro survivorMovementBlocked = eventPlayer.isAttached or eventPlayer.hasStatus(Status.ROOTED) or eventPlayer.isCrowdControlled

playervar candidateTargetList  # Boss target-visibility snapshot, Rescue leader candidates or barricade collision targets; downed-player cleanup removes invalid candidates.
# Final selectTarget candidate snapshot, retained for reevaluated boss-distance-text visibility; cleared on bot death/boss initialization.
#!define botPotentialTargetList candidateTargetList
# Team 1 Rescue NPC leader candidates, retained for GROUP UP handling.
#!define rescuePotentialLeaderList candidateTargetList
# Zombies crossing the player's barricade, processed synchronously.
#!define augmentBarrierTargetList candidateTargetList

playervar sizeScale  # Current actor size multiplier, including mutations/abilities; shared by players, zombies, Rescue, item ranges and enhancements.

playervar actorAbilitySlot1  # Existing per-zombie ability state or Team 1 Rescue extraction flag.
# Generic state reset in botRespawnInitialization.
#!define botAbilityState actorAbilitySlot1
# Rescue NPC has reached extraction and started its flight.
#!define rescueIsExtracting actorAbilitySlot1
# Bomber self-destruct has been armed.
#!define botIsBomberPrimed actorAbilitySlot1
# Temporary Rusher boss health-pool ID.
#!define botRusherHealthPoolId actorAbilitySlot1
# Behemoth gas projectile destination.
#!define botGasAimPosition actorAbilitySlot1
# Anran ultimate attack has been consumed.
#!define botIsReigniteAttackUsed actorAbilitySlot1
# While Sombra holds a target, damage cancels the hack by zeroing its deadline.
#!define botSombraHackEndsAt actorAbilitySlot1
# After release the same slot holds the cooldown deadline until the next hack starts.
#!define botSombraNextHackAt actorAbilitySlot1
# Widowmaker grapple hit position.
#!define botRiderGrapplePosition actorAbilitySlot1
# Optional saved Mauga charge destination.
#!define botChargerDestination actorAbilitySlot1
# Slimer tentacle destination or null while idle.
#!define botTentacleTargetPosition actorAbilitySlot1
# Wrecking Ball special pile-driver sequence is active; null clears it.
#!define botIsStrikerStrikeActive actorAbilitySlot1
# Sigma grab sequence is active.
#!define botIsDownfallenGrabbing actorAbilitySlot1
# Hazard blocking sequence is active.
#!define botIsEnsnarerBlocking actorAbilitySlot1
# Winston enrage/slam state 0, 1 or 2; intentionally not a boolean.
#!define botSmolderState actorAbilitySlot1

playervar objectiveTypeSnapshot  # Last objective type whose per-actor visuals were initialized; used on both teams.

playervar visualEntityIdList  # Team 2 effects retained for yielding cleanup; Team 1 human camera mode.
# Per-zombie effects created by bot entity management/mutations.
#!define botVisualEntityIdList visualEntityIdList
# Human camera mode, including paused states. It survives respawns and hero changes.
# The camera rule rereads it after its wait.
#!define cameraMode visualEntityIdList

playervar visualCleanupIndex  # Per-zombie effect cleanup index; the loop yields and cannot use global scratch.
# Human only: remaining Extra Hero uses. The Team 2 cleanup loop never runs on survivors.
#!define extraHeroCharges visualCleanupIndex

playervar actorLoopSlot  # Team 2 Ensnarer melee index / Team 1 D.Mon shield-down time.
# Repeated Hazard boss ultimate index.
#!define botEnsnarerUltimateIndex actorLoopSlot
# Team 1 D.Mon: last shield-down total elapsed time, retained between damage events.
# No Team 1 loop, wait, chase or reevaluated UI owns this slot.
#!define dmonShieldDownTime actorLoopSlot

playervar abilityTargetList  # Zombie special-ability targets or common zombie/Hybrid explosion targets.
# Targets affected by zombie grabs, clouds, flight and slam abilities.
#!define botSpecialTargetList abilityTargetList
# Targets of explosionSequence, called by zombies and Team 1 Zombie Hybrid.
#!define explosionTargetList abilityTargetList

playervar movementSpeedScale  # Movement-speed multiplier used by zombie AI, players/Rescue, crowd control and supply items.

playervar actorTeamSlot0  # Team 2: botTeleportCenter; Team 1: powerUpForceFieldEndsAt. Receivers, not rule teams, own the storage.
# Zombie teleport/search center; bot teleport rules, Egg and boss return.
#!define botTeleportCenter actorTeamSlot0
# Force Field expiry in elapsed seconds; read by the loop and HUD.
#!define powerUpForceFieldEndsAt actorTeamSlot0

playervar actorTeamSlot1  # Team 2: botIsSelectingTarget; Team 1: powerUpReviveTarget. Receivers, not rule teams, own the storage.
# selectTarget is running; blocks competing zombie target/teleport work.
#!define botIsSelectingTarget actorTeamSlot1
# Dead Team 1 target retained across instantRevive waits.
#!define powerUpReviveTarget actorTeamSlot1

playervar actorTeamSlot2  # Team 2: botDisorientEndsAt; Team 1: powerUpItemId.
# Hudson's disorient deadline in elapsed seconds, reset on zombie respawn.
#!define botDisorientEndsAt actorTeamSlot2
# Active PowerUpItem ID; PowerUpItem.NONE means empty. Scavenger reserves never occupy this slot.
#!define powerUpItemId actorTeamSlot2

playervar actorTeamSlot3  # Team 2 teleport flag; Team 1 human challenge vote or Rescue dummy path. Menu writers are phase-guarded.
# Zombie is inside enterExitTeleport; spawn/target/ability consumers also read it.
#!define botIsTeleporting actorTeamSlot3
# Human challenge vote during pregame only; END VOTING aborts after the phase boundary.
#!define pregameChallengeVote actorTeamSlot3
# Human only after voting: original hero retained until the swap ends, even through death.
#!define extraHeroOriginal actorTeamSlot3
# Recorded leader positions followed and trimmed by the Rescue NPC.
#!define rescuePathList actorTeamSlot3

playervar actorTeamSlot4  # Team 2: botLoopIndexSlot; Team 1: powerUpEntityIdList. Receivers, not rule teams, own the storage.
# Repeated Moira fade/attack index.
#!define botStalkerFadeIndex actorTeamSlot4
# Index into Ensnarer affected targets.
#!define botEnsnarerTargetIndex actorTeamSlot4
# Remaining sparse effect/HUD/damage-modification IDs owned by active items, indexed by PowerUpEntitySlot.
#!define powerUpEntityIdList actorTeamSlot4

# Item IDs reserved by their owner from accepted activation through cleanup.
playervar activePowerUpIds

# Frequently accessed item handles are kept directly on the owning player.
playervar powerUpForceFieldSphereId
playervar powerUpHealBeaconLightShaftId
playervar powerUpNoCooldownsHudId  # Team 1: owned by the No Cooldowns rule from creation to cleanup.
# Team 2: Panopticon blocks this zombie's barrier orbs until this timestamp or death.
#!define botBarrierOrbBlockedUntil powerUpNoCooldownsHudId
playervar powerUpAirStrikeRingId
playervar powerUpCloakingDeviceSphereId
playervar powerUpSuperNanoAuraId  # Super Nano aura entity; nonzero only while the power-up is active, and the flag the shared damage-intake recompute reads.
playervar powerUpUltimateChargerHudId
playervar powerUpStunBeamId

playervar actorTeamSlot5  # Team 2: botTarget; Team 1: powerUpAirStrikeIndex. Receivers, not rule teams, own the storage.
# Zombie AI combat target; subroutines, bot abilities and objectives; cleared when its Team 1 target is downed.
#!define botTarget actorTeamSlot5
# Index of 50 air-strike impacts; retained across waits.
#!define powerUpAirStrikeIndex actorTeamSlot5

playervar actorTeamSlot6  # Team 2: botBiteDuration; Team 1: powerUpHealBeaconEndsAt. Receivers, not rule teams, own the storage.
# Zombie melee damage-over-time duration, including mutation overrides.
#!define botBiteDuration actorTeamSlot6
# Healing Beacon expiry in elapsed seconds; read by the loop and HUD.
#!define powerUpHealBeaconEndsAt actorTeamSlot6

playervar actorTeamSlot7  # Team 2: botIsTeleportConfirmed; Team 1: powerUpTurretEndsAt. Receivers, not rule teams, own the storage.
# Zombie teleport/spawn position has been accepted and may be added to the spawn cache.
#!define botIsTeleportConfirmed actorTeamSlot7
# Sentry Turret expiry in elapsed seconds; read by the loop and HUD.
#!define powerUpTurretEndsAt actorTeamSlot7

playervar actorTeamSlot8  # Team 2: botReigniteDestination; Team 1: powerUpCloakEndsAt. Receivers, not rule teams, own the storage.
# Zombie emergence destination near Anran; false clears the position after the rise.
#!define botReigniteDestination actorTeamSlot8
# Cloak expiry in elapsed seconds; zero means its speed and visibility changes have been reverted.
#!define powerUpCloakEndsAt actorTeamSlot8

playervar actorTeamSlot9  # Team 2: botIsWallPhaseAllowed; Team 1: powerUpSuperNanoEndsAt. Receivers, not rule teams, own the storage.
# Zombie may pass spawn doors; special abilities temporarily disable this permission.
#!define botIsWallPhaseAllowed actorTeamSlot9
# Super Nano expiry in elapsed seconds; zero means its effects have been cleaned up.
#!define powerUpSuperNanoEndsAt actorTeamSlot9

playervar actorTeamSlot10  # Team 2: botAbilityTarget; Team 1: powerUpUltimateEndsAt. Receivers, not rule teams, own the storage.
# Zombie special-ability target: teleport/grab host, flight target or affected player.
#!define botAbilityTarget actorTeamSlot10
# Ultimate Charger expiry in elapsed seconds; read by the loop and HUD.
#!define powerUpUltimateEndsAt actorTeamSlot10

playervar actorTeamSlot11  # Team 2: botTeleportPosition; Team 1: powerUpStunBouncesRemaining. Receivers, not rule teams, own the storage.
# Zombie teleport candidate/accepted position; bot teleport rules, Egg and spawn-cache updates; zero clears it.
#!define botTeleportPosition actorTeamSlot11
# Remaining stun-chain steps, also scaling the terminal stun duration.
#!define powerUpStunBouncesRemaining actorTeamSlot11

playervar actorTeamSlot13  # Team 2: botIsWallCollisionEnabled; Team 1: powerUpTurretPosition. Receivers, not rule teams, own the storage.
# Cached zombie environment-collision state, restored by abilities and spawn-door handling.
#!define botIsWallCollisionEnabled actorTeamSlot13
# Placed sentry-turret position; zero clears it.
#!define powerUpTurretPosition actorTeamSlot13

playervar actorTeamSlot14  # Team 2: botIsFacingOverridden; Team 1: powerUpStunTarget. Receivers, not rule teams, own the storage.
# Special zombie ability controls facing instead of normal target tracking.
#!define botIsFacingOverridden actorTeamSlot14
# Next zombie hit by the active stun chain.
#!define powerUpStunTarget actorTeamSlot14

playervar actorTeamSlot15  # Team 2: botIsThrottleOverridden; Team 1: powerUpHealBeaconPosition. Receivers, not rule teams, own the storage.
# Special zombie ability controls movement instead of the normal AI throttle.
#!define botIsThrottleOverridden actorTeamSlot15
# Placed healing-beacon position; zero clears it.
#!define powerUpHealBeaconPosition actorTeamSlot15

playervar actorTeamSlot16  # Team 2: botConfiguredHero; Team 1: powerUpForceFieldPosition. Receivers, not rule teams, own the storage.
# Last zombie hero for which bot entity/stat initialization was performed.
#!define botConfiguredHero actorTeamSlot16
# Placed Force Field position; zero clears it.
#!define powerUpForceFieldPosition actorTeamSlot16

playervar actorTeamSlot17  # Team 2: botMutationId; Team 1: placementPreviewHit.
# Selected mutation ID; zero means no mutation.
#!define botMutationId actorTeamSlot17
# Charge Battery and Laser Barricade share the same aim ray. Null hides both previews.
#!define placementPreviewHit actorTeamSlot17

playervar actorTeamSlot18  # Team 2: botIsInitializing; Team 1: powerUpStunOrigin. Receivers, not rule teams, own the storage.
# Zombie respawn/stat initialization is in progress; spawn/teleport/objective rules wait for it.
#!define botIsInitializing actorTeamSlot18
# Current beam origin in the stun chain: wearer first, then previous target.
#!define powerUpStunOrigin actorTeamSlot18

playervar actorTeamSlot19  # Team 2: botKnockbackScale; Team 1: powerUpTurretDirection. Receivers, not rule teams, own the storage.
# Zombie knockback-received multiplier, including Brute/mutation adjustments.
#!define botKnockbackScale actorTeamSlot19
# Cached sentry firing direction for visuals and raycasts; Null makes the barrel follow its owner.
#!define powerUpTurretDirection actorTeamSlot19

playervar actorTeamSlot20  # Team 2: botCustomTeleportPosition; Team 1: powerUpAirStrikePosition. Receivers, not rule teams, own the storage.
# Special zombie replacement position carried from customTeleportPositionList; null when unused.
#!define botCustomTeleportPosition actorTeamSlot20
# Ground center of the active air-strike area.
#!define powerUpAirStrikePosition actorTeamSlot20

playervar actorTeamSlot21  # Team 2: botLastTarget; Team 1: pregame objective vote. Pregame readers/writers end before gameplay.
# Last visible/attacking target retained when zombie line of sight is lost.
#!define botLastTarget actorTeamSlot21
# Human objective vote during pregame only; distinct from the selected global objective mode.
#!define pregameObjectiveVote actorTeamSlot21
# Human only after voting: equipped hero. Only read after using the item, never during voting.
#!define extraHero actorTeamSlot21

playervar actorTeamSlot22  # Boss gas positions on Team 2 or enhancement state on Team 1.
# Boss Behemoth active gas-cloud positions.
#!define botGasPositionList actorTeamSlot22
# Wrestler: absolute pull cooldown deadline, retained across deaths/hero changes.
# Exclusive primary enhancement, human-owned; independent of carry and Augments.
#!define enhancementPullReadyAt actorTeamSlot22
# Zombie Hybrid explosion cooldown in seconds.
#!define enhancementHybridCooldown actorTeamSlot22
# Pyrotechnic hit queue; repeated targets determine fire damage.
#!define enhancementPyroHitList actorTeamSlot22
# Total infection levels cured by Plague Doctor.
#!define enhancementPlagueCureTotal actorTeamSlot22
# Bulking Season: each credited elimination (kill/damage participation) adds one stack. Death applies BULKING_SEASON_DEATH_LOSS_PCT and rounds remaining stacks down.
# Exclusive primary enhancement, owned by this human; safe alongside all independent Augments.
#!define enhancementBulkStacks actorTeamSlot22
# Vital Charge: unspent energy (1 per VITAL_CHARGE_HEAL_ENERGY_DIVISOR HP healed, plus energy from assists), independent of an armed burst.
# Exclusive primary enhancement; its selected human owns the native-stat earnings,
# charge spending and persistent balance; never write it on an enemy target.
#!define vitalChargeEnergy actorTeamSlot22
# Auspex: absolute cooldown deadline, retained across deaths and hero switches.
#!define enhancementAuspexReadyAt actorTeamSlot22
# Grapnel Launcher: absolute cooldown deadline, independent of Augment cooldowns.
#!define enhancementGrapnelReadyAt actorTeamSlot22
# Born to Battle unspent ability resets (0-2, including partial progress); retained through ability waits and reevaluated by its HUD.
#!define enhancementBattleResetCharges actorTeamSlot22
# Placed Charge Battery position; zero clears it.
#!define enhancementBatteryPosition actorTeamSlot22
playervar enhancementAnchorState  # Team 1 only. Charge Battery and Grapnel are mutually exclusive.
# Charge Battery owns its placement flag for live HUD and effects.
#!define hasChargeBatteryPosition enhancementAnchorState
# Grapnel owns its surface anchor through the pull and live beam reevaluation.
#!define enhancementGrapnelSurface enhancementAnchorState
# P.U.P. mode color.
#!define enhancementPupColor actorTeamSlot22
# Engineer: scrap balance up to ENGINEER_SCRAP_MAX, earned from nearby zombie deaths and the income
# rule, spent on armor grants and turret deployment. Survives death and hero
# switches, and starts each match at Workshop's default zero.
#!define enhancementScrap actorTeamSlot22

playervar actorTeamSlot23  # Team 2: botGasRadiusList; Team 1: enhancementStateSlot2. Receivers, not rule teams, own the storage.
# Boss Behemoth gas-cloud radii, aligned with botGasPositionList.
#!define botGasRadiusList actorTeamSlot23
# Wrestler: human-owned WrestlerCarryState, retained for input, HUD and bot release.
# The bot owns the carrier reference; no human-side target reference is needed.
# Pickup sets HOLDING, a second press sets THROW_REQUESTED, release sets NONE.
# Exclusive primary enhancement, independent of all human Augments and bot state.
#!define enhancementCarryState actorTeamSlot23
# Vital Charge: energy spent on the armed/active burst, retained across damage events and HUD reevaluation.
#!define vitalChargeArmedDamage actorTeamSlot23
# Bulking Season: persistent size/pitch toggle on its human; false means stacked
# size (default), true means native size/pitch. Exclusive primary enhancement;
# no chase or asynchronous writer; retained across deaths and hero switches.
#!define enhancementBulkNormalSize actorTeamSlot23
# Born to Battle: edge index across the initial retry wait. After capturing the
# trigger, Infuse on primary uses 3 for cast detection. Read only on dispatch
# and retry, since unchanged snapshots skip index selection.
#!define enhancementBattleButtonIndex actorTeamSlot23
# Battery remaining reuse cooldown.
#!define enhancementBatteryReuseCooldown actorTeamSlot23
# P.U.P. attack beam is active.
#!define enhancementIsPupBeamActive actorTeamSlot23
# Engineer's transfer beam entity; null after BEAM FADE, death and
# disconnect cleanup. Beam state re-cleans on every non-hero-switch spawn.
#!define enhancementScrapBeamEntity actorTeamSlot23
# Grapnel Launcher: caster's hero at launch, retained through movement waits.
#!define enhancementGrapnelLaunchHero actorTeamSlot23

playervar actorTeamSlot24  # Team 2: botSpawnWaypoint; Team 1: enhancementStateSlot3. Receivers, not rule teams, own the storage.
# Movement waypoint associated with the accepted zombie spawn point.
#!define botSpawnWaypoint actorTeamSlot24
# Wrestler / Auspex / Grapnel: attack beam handle, retained through the
# unconditional cleanup wait; departure cleanup also destroys it. No spawn reset.
# Grapnel reevaluates its endpoint from its player-owned target; other beams snapshot both ends.
#!define enhancementAttackBeamEntity actorTeamSlot24
# Vital Charge: absolute burst deadline; zero means armed but waiting for its first hit.
# Set once by the first hit, read by later hits, cleared with the charge on expiry/death.
#!define vitalChargeBurstDeadline actorTeamSlot24
# Current P.U.P. enemy target; null while idle.
#!define enhancementPupTarget actorTeamSlot24
# Engineer's live beam endpoint; the reevaluating beam reads this slot
# until the beam is destroyed. Set synchronously before each beam (re)creation,
# cleared by BEAM FADE and spawn initialization.
#!define enhancementScrapBeamTarget actorTeamSlot24
# Born to Battle: released slots are armed (2) or idle (3). Held (-2) and
# Piledriver-locked (-1) slots cannot start a press. Clear on last spend and swaps.
#!define enhancementBattleResetReady actorTeamSlot24

playervar actorTeamSlot25  # Team 2: objective resistance; Team 1: enhancementStateSlot4. Receivers own the storage.
# Difficulty snapshot for a mission boss or Egg, retained through death recovery and cleared on completion.
#!define botObjectiveResistFraction actorTeamSlot25
# Wrestler: absolute grab deadline, set by bot-owned release on the human carrier.
# Default zero allows the first grab; retained across death/hero changes.
# Exclusive primary enhancement; no wait/chase/HUD owns this slot on Wrestler.
#!define enhancementGrabReadyAt actorTeamSlot25
# Vital Charge: last credited energy total from native Healing Dealt and assists.
# Exclusive primary enhancement; retained across death/hero changes, no wait/chase/HUD ownership.
#!define vitalChargeStatsSnapshot actorTeamSlot25
# Battery remaining placement cooldown.
#!define enhancementBatteryPlacementCooldown actorTeamSlot25
# P.U.P. freezing aura is visible.
#!define enhancementIsPupFreezeAuraActive actorTeamSlot25
# Engineer beam deadline; refreshed on every armor transfer and read live
# by BEAM FADE. No other Engineer use of this slot.
#!define enhancementScrapBeamDeadline actorTeamSlot25
# Grapnel Launcher: target retained across movement waits and read by the live beam until cleanup.
#!define enhancementGrapnelTarget actorTeamSlot25
# Born to Battle: per-hero triggers, stable through retries. Combo heroes use
# Primary instead of Secondary in slot 0. Secondary is their modifier.
#!define enhancementBattleButtons actorTeamSlot25

playervar actorTeamSlot26  # Teleport permission on Team 2 or first barrier corner on Team 1.
# Zombie initialization has enabled teleport processing.
#!define botIsTeleportAllowed actorTeamSlot26
# Barrier first lower corner.
#!define augmentBarrierCorner1 actorTeamSlot26

playervar actorTeamSlot27  # Team 1: second barrier corner; Team 2: Auspex damage bonus.
# Barrier second lower corner.
#!define augmentBarrierCorner2 actorTeamSlot27
# Fraction of the amplified damage contributed by Auspex, cleared with the mark deadline.
#!define botAuspexBonusFraction actorTeamSlot27

playervar actorTeamSlot28  # One Biomorphing resource icon ID per actor, on either team.
#!define objectiveResourceIconId actorTeamSlot28

playervar team1PositionSlot  # Team 1: humans' Pregame/extraction position or Rescue NPC path origin. No chase owns this slot.
# Per-player position in the pregame hero-selection scene.
#!define pregamePosition team1PositionSlot
# Rescue NPC spawn/path origin used by its progress HUD.
#!define rescueStartPosition team1PositionSlot
# Per-player final flight destination, calculated from the shared extraction direction.
#!define extractionDestination team1PositionSlot

playervar objectiveActorKindSlot  # Biomorphing resource type on both teams, or Rescue NPC mood. Goal writers recheck the objective after waits; Rescue completes only after its dummy is destroyed.
# Material type carried by a player or zombie; null when empty and 3 for the blood goal.
#!define biomorphingResourceType objectiveActorKindSlot
# Rescue NPC mood/status icon: halo, sad, dizzy or extraction celebration.
#!define rescueMoodIcon objectiveActorKindSlot
# Team 1 during Snowball Run only. The sampling loop resets this counter on each pickup.
#!define snowballAirSamples objectiveActorKindSlot

playervar menuTradeItemSlot  # Team 1: pregame zombie vote, cleared by START GAME before gameplay.
#!define pregameZombieVote menuTradeItemSlot
# One-based snowball slot, zero for free hands. Negative values request a manual or forced release.
#!define carriedSnowballSlot menuTradeItemSlot

# Chased variables

# Global chase storage.

globalvar objectiveRad                   # Current objective radius; also chased or temporarily expanded by some objective types.

globalvar satelliteLaserPosition         # Chased Satellite laser position; isolated from objective storage.

globalvar extractionZoneRad            # Shrinking extraction-dome radius; initialized to 300 and also checked by defeat rules.

globalvar menuFinaleMotionSlot         # Global hidden countdown (startup/menu/setPrematchTimer), then nukeMap projectile position.
# nukeMap stops the countdown chase before assigning a vector; the separate actorMotionSlot1 player storage has its own role aliases.
#!define pregameCountdown menuFinaleMotionSlot
#!define nukeProjectilePosition menuFinaleMotionSlot

globalvar supplyDropPosition         # Current supply-drop position, animated while it falls.

# Player chase storage.

playervar infectionLevel  # Player infection/vaccine level; negative values represent vaccination.

playervar actorMotionSlot1  # Team 2 hero chases, Rescue NPC flight or human Snowball Run timer.
# Behemoth traveling gas projectile position.
#!define botGasProjectilePosition actorMotionSlot1
# Slimer chased tentacle endpoint.
#!define botTentaclePosition actorMotionSlot1
# Pharah rocket charging progression.
#!define botBlasterCharge actorMotionSlot1
# Illari burst charging progression.
#!define botDaytakerCharge actorMotionSlot1
# Shared charge aura reads the active hero's progression from the same slot.
#!define botChargeVisualScale actorMotionSlot1
# Winston anger/enrage progression; initialized to 2.
#!define botSmolderAnger actorMotionSlot1
# Hazard boss melee aiming offset, chased from -20 to 25.
#!define botEnsnarerMeleeAngle actorMotionSlot1
# Rescue NPC flight position chased upward after reaching extraction.
#!define rescueExtractionPosition actorMotionSlot1
# Human survivors only. Chase while carrying, pause between pickups, reset for each Snowball Run.
#!define snowballCarrySeconds actorMotionSlot1

playervar actorMotionSlot2  # Team 2 toxic-cloud duration or Team 1 extraction flight position.
# Normal Behemoth toxic-cloud duration.
#!define botGasCloudTimeRemaining actorMotionSlot2
# Player position chased through the extraction flight stages.
#!define extractionFlightPosition actorMotionSlot2

playervar damageOverTimeRemaining  # Tracked DoT duration, normally chased on zombies; one Rusher rule writes it on the victim. Preserve that receiver.

playervar botReturnTime  # Team 2: seconds without a boss target, chased to 15.
# Team 1: upper corner above augmentBarrierCorner1, read live by the side and top beams.
#!define barrierTop1 botReturnTime

playervar actorTeamSlot12  # Team 2: botBossHealth; Team 1: powerUpStunBeamPosition. Receivers, not rule teams, own the storage.
# Virtual boss/egg health adjusted by damage events; -1 when not a boss.
#!define botBossHealth actorTeamSlot12
# Chased stun-chain beam endpoint retained across bounces/waits.
#!define powerUpStunBeamPosition actorTeamSlot12

playervar botAbilityCooldown  # Team 2: Hazard's chased cooldown or Sombra's absolute throw deadline.
# Sombra never starts Hazard's chase. This deadline survives environmental respawns of the same bot.
#!define botSombraNextThrowAt botAbilityCooldown
# Team 1: horizontal angles in the same order as barrierPushDirections until the next placement.
#!define barrierHeadings botAbilityCooldown

playervar enhancementPupPosition  # Chased P.U.P. world position; isolated from teleport flags and barrier corners.

playervar botReigniteRisePosition  # Team 2: chased Anran emergence position, forced across the rise wait.
# Team 1: upper corner above augmentBarrierCorner2, read live by the side and top beams.
#!define barrierTop2 botReigniteRisePosition

playervar enhancementPupCooldown  # Chased P.U.P. ability cooldown (1 or 2 seconds); independent of positions.

playervar augmentBarrierHealth  # Chased Laser Barricade health; placement, damage, regeneration and HUD; independent of icon IDs.
playervar augmentBarrierRegenAt  # Team 1: 0 when idle, -1 during contact or the broken-wall wait, otherwise the live wall's recovery deadline.
# Team 2: next time a barricade contact must sample the ground under this zombie.
#!define barrierSlopeUntil augmentBarrierRegenAt
playervar dominaHealthBeforeBarrier  # Player HP saved across Barrier Array placement when the temporary scale lowers max HP.

playervar slimerTentacleReturnCheckIndex  # Team 2: bounds the retraction loop across its waits.
# Team 1: difference of the wall's two push directions, retained across contact passes.
#!define barrierSideAxis slimerTentacleReturnCheckIndex

playervar hmCameraAimInv  # HM camera's smoothed inverse aim depth. Retained while HM is paused and read by live camera reevaluation.

playervar isMissionBoss  # Set and cleared with the Bosses/Egg actor at index zero, before any wait.
playervar isActiveMiniboss  # Set with miniBossList; cleared when that actor leaves the list.

#!include "immutable_variables.opy"

playervar isBarricadeAiming  # Team 1: placement owns the aim latch through release, death or cancellation.
# Team 2: feet position at the last ground-normal sample, shared by all walls.
#!define barrierSlopePosition isBarricadeAiming

# Synchronous tie resolution ends before START GAME builds the shared world and inventory labels.
globalvar phaseSlot11
#!define modeVoteMargin phaseSlot11
#!define powerUpNameListConst phaseSlot11

subroutine applyVelocityImpulse
