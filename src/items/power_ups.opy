#!mainFile "../../main.opy"
subroutine useWrestlerGrabOrThrow

subroutine createTimedPowerUpHud

subroutine playerForceField
subroutine airStrike
subroutine instantRevive
subroutine healBeacon
subroutine deploySentryTurret
subroutine sentryTurret
subroutine cloakingDevice
subroutine superNano
subroutine ultimateCharger
subroutine stun
subroutine removeGroundPowerUp

#!define GROUND_POWER_UP_LIMIT 35

macro isStandardPowerUpId(itemId):
    abs(itemId - (PowerUpItem.CURE + PowerUpItem.STUN) / 2) <= (PowerUpItem.STUN - PowerUpItem.CURE) / 2
# Synchronous removal index shared by pickup and eviction.
#!define groundPowerUpRemovalIndex tmp1

# Rows in createTimedPowerUpHud follow this order.
enum PowerUpTimerHud:
    FORCE_FIELD = 0,
    HEALING_BEACON = 1,
    SENTRY_TURRET = 2,
    SUPER_NANO = 3,
    ULTIMATE_CHARGER = 4,

# Synchronous timer type. Only its captured selection can outlive the call.
#!define powerUpTimerHudIndex tmp0

# Render the shared expiry without writing a countdown on every worker tick.
macro powerUpSecondsRemaining(deadline):
    max(0, ceil(deadline - getTotalTimeElapsed()))


#!include "powerup_cure.opy"
#!include "powerup_revive.opy"
#!include "powerup_force_field.opy"
#!include "powerup_no_cooldowns.opy"
#!include "powerup_air_strike.opy"
#!include "powerup_healing_beacon.opy"
#!include "powerup_sentry_turret.opy"
#!include "powerup_cloaking_device.opy"
#!include "powerup_super_nano.opy"
#!include "powerup_ultimate_charger.opy"
#!include "powerup_stun.opy"


macro powerUpUsage():
    if eventPlayer.powerUpItemId in eventPlayer.activePowerUpIds:
        smallMessage(eventPlayer, "This power-up is already active")
        return

    switch eventPlayer.powerUpItemId:
        case PowerUpItem.CURE:
            useCurePowerUp()
            break
        case PowerUpItem.REVIVE:
            useRevivePowerUp()
            break
        case PowerUpItem.FORCE_FIELD:
            useForceFieldPowerUp()
            break
        case PowerUpItem.NO_COOLDOWNS:
            useNoCooldownsPowerUp()
            break
        case PowerUpItem.AIR_STRIKE:
            useAirStrikePowerUp()
            break
        case PowerUpItem.HEALING_BEACON:
            useHealingBeaconPowerUp()
            break
        case PowerUpItem.SENTRY_TURRET:
            deploySentryTurret()
            break
        case PowerUpItem.CLOAKING_DEVICE:
            activateCloakingDevice()
            break
        case PowerUpItem.SUPER_NANO:
            activateSuperNano()
            break
        case PowerUpItem.ULTIMATE_CHARGER:
            useUltimateChargerPowerUp()
            break
        case PowerUpItem.STUN:
            useStunPowerUp()
            break
    if DEBUG_ENABLE_INSPECTOR:
        logToInspector(f"[powerup] {eventPlayer} activated ID {eventPlayer.powerUpItemId}")
    eventPlayer.powerUpItemId = PowerUpItem.NONE


rule "PLAYER INTERACT (1: OPEN SUPPLY DROP, 2: PICK UP POWER UP, 3: USE POWER UP)":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isHoldingButton(Button.INTERACT) == true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.isDummy() == false

    if not isGameplayActive:
        return

    # Zombie and item interactions may share the same press.
    if eventPlayer.enhancementId == Enhancement.WRESTLER:
        useWrestlerGrabOrThrow()

    # Query aimed items only on interaction; reuse this scratch slot for the chosen
    # position below after sorting. No reader retains the candidate array across waits.
    #!define aimedPowerUpPositions tmp0
    aimedPowerUpPositions = supplyPowerUpPositionList.filter(lambda x: distance(x, eventPlayer.getEyePosition() + eventPlayer.getFacingDirection() * distance(eventPlayer.getEyePosition(), x)) < 0.5 and distance(eventPlayer, x) <= 6)

    # Snapshot the Scavenger chord for the synchronous pickup and backpack branches.
    #!define isScavengerCrouchHeld tmp3
    isScavengerCrouchHeld = scavengerCrouchHeld()
    if canOpenSupplyDrop():
        openSupplyDrop()

    elif aimedPowerUpPositions and not (isScavengerCrouchHeld and scavengerBackpackFull()):
        # Commit pickup and all four aligned ground lists without waits: another
        # player's pickup or a Reload drop must never observe a half-finished trade.
        # Synchronous scratch; the removal subroutine only reads the shared index.
        #!define pickedPowerUpPosition tmp0
        #!define tradedPowerUpItemId tmp2
        pickedPowerUpPosition = (sorted(aimedPowerUpPositions, lambda x: angleBetweenVectors(eventPlayer.getFacingDirection(), directionTowards(eventPlayer.getEyePosition(), x))))[0]
        groundPowerUpRemovalIndex = supplyPowerUpPositionList.index(pickedPowerUpPosition)
        tradedPowerUpItemId = eventPlayer.powerUpItemId
        if isScavengerCrouchHeld:
            stashScavengerPowerUp(supplyPowerUpIdList[groundPowerUpRemovalIndex])
            tradedPowerUpItemId = PowerUpItem.NONE
        else:
            eventPlayer.powerUpItemId = supplyPowerUpIdList[groundPowerUpRemovalIndex]
        removeGroundPowerUp()
        if tradedPowerUpItemId:
            supplyPowerUpIdList.append(tradedPowerUpItemId)
            supplyPowerUpPositionList.append(pickedPowerUpPosition)

    elif isScavengerCrouchHeld:
        cycleScavengerBackpack()

    elif eventPlayer.powerUpItemId:
        # Any Crouch during the hold cancels use, regardless of abilities. Ending
        # this invocation on interruption consumes the press even after Crouch is
        # released; no latch variable or polling loop is needed.
        waitUntil(eventPlayer.isHoldingButton(Button.CROUCH) or not ruleCondition, 0.25)
        if not ruleCondition:
            return
        # Gameplay is guarded in Actions, so recheck it after the wait as well.
        if isGameplayActive and not eventPlayer.isHoldingButton(Button.CROUCH):
            powerUpUsage()


rule "NO COOLDOWNS":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.noCooldownsEndTime > 0

    # Own one HUD and reset loop per player, including after a pickup refresh.
    hudHeader(eventPlayer, f"No Cooldowns: {ceil(eventPlayer.noCooldownsEndTime - getTotalTimeElapsed())}s", HudPosition.RIGHT, 0.2, powerUpColorListConst[PowerUpItem.NO_COOLDOWNS], HudReeval.VISIBILITY_AND_STRING)
    eventPlayer.powerUpNoCooldownsHudId = getLastCreatedText()
    while eventPlayer.noCooldownsEndTime > getTotalTimeElapsed():
        eventPlayer.setAbilityCooldown(Button.ABILITY_1, 0)
        eventPlayer.setAbilityCooldown(Button.ABILITY_2, 0)
        eventPlayer.setAbilityCooldown(Button.PRIMARY_FIRE, 0)
        eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)
        eventPlayer.setAbilityCooldown(Button.INTERACT, 0)
        eventPlayer.setAbilityCooldown(Button.CROUCH, 0)
        eventPlayer.setAbilityCooldown(Button.JUMP, 0)
        eventPlayer.setAbilityCharge(Button.ABILITY_1, 2)
        if eventPlayer.getHero() != Hero.REAPER:
            eventPlayer.setAbilityCharge(Button.ABILITY_2, 2)
        eventPlayer.setAbilityCharge(Button.SECONDARY_FIRE, 2)
        eventPlayer.setAbilityCooldown(Button.RELOAD, 0)
        wait(0.096)
    destroyHudText(eventPlayer.powerUpNoCooldownsHudId)
    eventPlayer.noCooldownsEndTime = 0


subroutine dropCarriedPowerUps


macro powerUpAssignmentMacro():
    # Names and colors follow item IDs. Effect and text positions have separate indices.
    # Item type ID, not an effect/text handle; refresh and consume it synchronously on each pass.
    # Only visibility reevaluates, so neither the initial color nor the label retains a scratch dependency.
    #!define groundPowerUpItemId tmp0
    #!define groundPowerUpVisualPosition tmp1
    groundPowerUpItemId = supplyPowerUpIdList[len(supplyPowerUpEffectIdList)]
    if isStandardPowerUpId(groundPowerUpItemId):
        groundPowerUpVisualPosition = supplyPowerUpPositionList[len(supplyPowerUpEffectIdList)]
        createEffect(getPlayers(Team.1), Effect.ORB, powerUpColorListConst[groundPowerUpItemId], groundPowerUpVisualPosition, 1, EffectReeval.VISIBILITY)
        createInWorldText(getPlayers(Team.1), [" ", "Cure++", "Revive", "Force Field", "No Cooldowns", "Air Strike", "Beacon of Healing", "Sentry Turret", "Cloaking Device", "Super Nano", "Ultimate Charger", "Stun"][groundPowerUpItemId], groundPowerUpVisualPosition, 1, Clip.SURFACES, WorldTextReeval.VISIBILITY)


rule "POWER UP EFFECT/TEXT MANAGEMENT":
    @Condition isGameplayActive == true
    @Condition len(supplyPowerUpPositionList) > len(supplyPowerUpEffectIdList)
    
    # Every producer appends to these lists. Evict oldest entries before allocating visuals.
    while len(supplyPowerUpPositionList) > GROUND_POWER_UP_LIMIT:
        groundPowerUpRemovalIndex = 0
        removeGroundPowerUp()
    # The rule starts with pending items. The newest one survives eviction.
    powerUpAssignmentMacro()
    supplyPowerUpEffectIdList.append(getLastCreatedEntity())
    supplyPowerUpTextIdList.append(getLastCreatedText())
    if ruleCondition:
        loop()


def removeGroundPowerUp():
    @Name "removeGroundPowerUp"

    # Only the prefix with created visuals has entries in the two handle lists.
    if groundPowerUpRemovalIndex < len(supplyPowerUpEffectIdList):
        destroyEffect(supplyPowerUpEffectIdList[groundPowerUpRemovalIndex])
        destroyInWorldText(supplyPowerUpTextIdList[groundPowerUpRemovalIndex])
        del supplyPowerUpEffectIdList[groundPowerUpRemovalIndex]
        del supplyPowerUpTextIdList[groundPowerUpRemovalIndex]
    del supplyPowerUpIdList[groundPowerUpRemovalIndex]
    del supplyPowerUpPositionList[groundPowerUpRemovalIndex]


rule "EFFECT/TEXT (PERMANENT)":
    @Condition isGameplayActive == true

    # Show the Interact prompt on the aimed ground powerup.
    createInWorldText(localPlayer if supplyPowerUpPositionList.any(lambda x: distance(x, localPlayer.getEyePosition() + localPlayer.getFacingDirection() * distance(localPlayer.getEyePosition(), x)) < 0.5 and distance(localPlayer, x) <= 6) else null, "[{0}]".format(inputBindingString(Button.INTERACT)), offsetUpHalfConst + ((sorted(supplyPowerUpPositionList.filter(lambda x: distance(x, localPlayer.getEyePosition() + localPlayer.getFacingDirection() * distance(localPlayer.getEyePosition(), x)) < 0.5 and distance(localPlayer, x) <= 6), lambda x: angleBetweenVectors(localPlayer.getFacingDirection(), directionTowards(localPlayer.getEyePosition(), x))))[0]), 2, Clip.NONE, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, Color.GREEN)
    
    # One HUD for all viewers. Text and colors follow each viewer's active item.
    hudText(
        localPlayer if localPlayer.getTeam() == Team.1 and localPlayer.isAlive() and isStandardPowerUpId(localPlayer.powerUpItemId) else null,
        [
            " ",
            "Cure++",
            "REVIVE",
            "Force Field",
            "No Cooldowns",
            "Air Strike",
            "Beacon of Healing",
            "Sentry Turret",
            "Cloaking Device",
            "Super Nano",
            "Ultimate Charger",
            "Stun"
        ][localPlayer.powerUpItemId],
        padLeftHudText("Hold [{0}] to drop your power up".format(inputBindingString(Button.RELOAD))),
        "{0} [{1}] {2}".format(
            "Look at a teammate and hold" if localPlayer.powerUpItemId == PowerUpItem.REVIVE else "Hold",
            inputBindingString(Button.INTERACT),
            [
                " ",
                f"to stop dmg over time, cure or vaccinate, and gain {CURE_BONUS_HP} temp HP",
                "to revive them",
                "to place a force field",
                "to get fast cooldowns",
                "to call in an air strike",
                "to place a healing beacon and gain bonus healing",
                "to place a sentry turret",
                "to become invisible to enemies",
                "to increase your dmg and speed",
                "to rapidly charge your ultimate",
                "to stun nearby enemies"
            ][localPlayer.powerUpItemId]
        ),
        HudPosition.LEFT,
        100,
        powerUpColorListConst[localPlayer.powerUpItemId],
        powerUpColorListConst[localPlayer.powerUpItemId],
        powerUpColorListConst[localPlayer.powerUpItemId],
        HudReeval.VISIBILITY_STRING_AND_COLOR
    )


# Workshop workaround: separate gameplay/alive conditions here can make newer
# heroes disappear when returning to hero selection during voting (map dependent).
# Grouping them with And prevented reproduction in user tests; the cause is unknown.
# OverPy 9.7.20 splits And conditions; disable optimization only for this rule.
# Explicit Null operands below preserve the existing compiled inventory comparisons.
#!disableOptimizations
rule "PLAYER DROPS POWER UP (MANUAL)":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isHoldingButton(Button.RELOAD) == true
    @Condition (isGameplayActive and eventPlayer.isAlive()) == true
    @Condition (eventPlayer.powerUpItemId != null or (eventPlayer.augmentId == Augment.SCAVENGER and len(eventPlayer.augmentScavengerBackpack) > null)) == true
    
    wait(0.25, Wait.ABORT_WHEN_FALSE)
    dropCarriedPowerUps()

#!enableOptimizations

rule "PLAYER DROPS POWER UP (DEATH)":
    @Event playerDied
    @Team 1
    @Condition (eventPlayer.powerUpItemId or (eventPlayer.augmentId == Augment.SCAVENGER and eventPlayer.augmentScavengerBackpack)) == true
    
    # Reserve slots must be emptied before respawn initialization; use a walkable
    # drop position immediately for Scavenger instead of waiting for the corpse.
    if eventPlayer.augmentId != Augment.SCAVENGER:
        while not eventPlayer.isOnGround():
            waitQuarterSecond()
    dropCarriedPowerUps()


def dropCarriedPowerUps():
    @Name "dropCarriedPowerUps"

    # Snapshot all carried IDs and the drop center, then publish and clear them in
    # one execution. All writes are synchronous; no waits in this helper.
    #!define droppedPowerUpIds tmp0
    #!define droppedPowerUpPosition tmp1
    droppedPowerUpIds = [eventPlayer.powerUpItemId] if eventPlayer.powerUpItemId else []
    appendDroppedScavengerPowerUps(droppedPowerUpIds)
    droppedPowerUpPosition = eventPlayer.getPosition() + offsetUpQuarterConst if eventPlayer.isOnGround() else nearestWalkablePosition(eventPlayer.getPosition())
    supplyPowerUpIdList = supplyPowerUpIdList.concat(droppedPowerUpIds)
    # Spread the items so each can be aimed at independently.
    supplyPowerUpPositionList = supplyPowerUpPositionList.concat(droppedPowerUpIds.map(lambda _, index: droppedPowerUpPosition + index * 0.75 * Vector.RIGHT))
    eventPlayer.powerUpItemId = PowerUpItem.NONE
    playEffect(eventPlayer, DynamicEffect.DEBUFF_IMPACT_SOUND, null, eventPlayer, 25)


def createTimedPowerUpHud():
    # Capture the timer type at creation. Reevaluate the owning player's deadline so refreshes extend the timer.
    hudHeader(
        eventPlayer,
        "{0}: {1}s".format(
            evalOnce(["Force Field", "Beacon of Healing", "Sentry Turret", "Super Nano", "Ultimate Charger"][powerUpTimerHudIndex]),
            powerUpSecondsRemaining([
                eventPlayer.powerUpForceFieldEndsAt,
                eventPlayer.powerUpHealBeaconEndsAt,
                eventPlayer.powerUpTurretEndsAt,
                eventPlayer.powerUpSuperNanoEndsAt,
                eventPlayer.powerUpUltimateEndsAt,
            ][evalOnce(powerUpTimerHudIndex)])
        ),
        HudPosition.RIGHT, 0.2,
        powerUpColorListConst[[
            PowerUpItem.FORCE_FIELD,
            PowerUpItem.HEALING_BEACON,
            PowerUpItem.SENTRY_TURRET,
            PowerUpItem.SUPER_NANO,
            PowerUpItem.ULTIMATE_CHARGER,
        ][powerUpTimerHudIndex]],
        HudReeval.VISIBILITY_AND_STRING
    )
