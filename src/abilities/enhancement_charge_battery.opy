#!mainFile "../../main.opy"

# Charge Battery behavior and initialization.
# Shared enum IDs, icons and storage contracts remain in variables.opy.
# noCooldowns and checkEnhancementPlacement are shared with other systems.

macro initializeChargeBatteryMacro():
    #Enhancement: Charge Battery
    # enhancementBatteryPosition: placed battery position in world coordinates, for effects and player proximity checks.
    # enhancementBatteryReuseCooldown: remaining battery reuse cooldown in seconds, for the progress bar and availability visuals.
    # enhancementBatteryPlacementCooldown: remaining placement cooldown in seconds (20 on placement), for placement checks and HUD.
    # The green ring follows the shared preview. The deployed battery keeps its own position.
    createEffect(
        eventPlayer if isBatteryPreviewRequested() and eventPlayer.placementPreviewHit != null else [],
        Effect.RING, Color.GREEN,
        worldVector(0.1 * Vector.UP, eventPlayer, Transform.ROTATION) + eventPlayer.placementPreviewHit,
        0.45, EffectReeval.VISIBILITY_POSITION_AND_RADIUS
    )
    #Battery ring
    createEffect(getPlayers(Team.1) if eventPlayer.hasChargeBatteryPosition else [], Effect.RING, Color.YELLOW, eventPlayer.enhancementBatteryPosition, 0.45, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    #Battery sphere
    createEffect(getPlayers(Team.1) if eventPlayer.hasChargeBatteryPosition and eventPlayer.enhancementBatteryReuseCooldown <= 0 else [], Effect.ORB, Color.GRAY, eventPlayer.enhancementBatteryPosition + ((0.5 + sin(getTotalTimeElapsed() * 1) * 0.15) * Vector.UP), 0.3, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    #Charge battery text
    createInWorldText(getPlayers(Team.1).filter(lambda player: distance(player, eventPlayer.enhancementBatteryPosition) < 6) if eventPlayer.hasChargeBatteryPosition and eventPlayer.enhancementBatteryReuseCooldown <= 0 else [], "Charge Battery", eventPlayer.enhancementBatteryPosition + ((0.5 + sin(getTotalTimeElapsed() * 1) * 0.15) * Vector.UP), 1, Clip.SURFACES, WorldTextReeval.VISIBILITY_AND_POSITION)
    #Charge battery progress bar
    createProgressBarInWorldText(getPlayers(Team.1).filter(lambda player: distance(player, eventPlayer.enhancementBatteryPosition) < 6) if eventPlayer.hasChargeBatteryPosition and eventPlayer.enhancementBatteryReuseCooldown > 0 else [], 100 - eventPlayer.enhancementBatteryReuseCooldown / CHARGE_BATTERY_RECHARGE_DURATION * 100, [], eventPlayer.enhancementBatteryPosition + 0.4 * Vector.UP, 0.5, Clip.SURFACES, Color.WHITE, Color.WHITE, ProgressWorldTextReeval.VISIBILITY_POSITION_AND_VALUES)
    createEnhancementHud(
        Enhancement.CHARGE_BATTERY, EnhancementIcon.CHARGE_BATTERY,
        f"Place: {ceil(eventPlayer.enhancementBatteryPlacementCooldown)}s CD" if eventPlayer.enhancementBatteryPlacementCooldown else
        f"Hold [{inputBindingString(Button.MELEE)}]: aim | Release: place",
        Color.RED if eventPlayer.enhancementBatteryPlacementCooldown else Color.GREEN,
        HudReeval.STRING_AND_COLOR
    )


rule "[CHARGE_BATTERY] PLACE BATTERY":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isHoldingButton(Button.MELEE) == true
    @Condition eventPlayer.enhancementId == Enhancement.CHARGE_BATTERY
    @Condition isGameplayActive == true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.enhancementBatteryPlacementCooldown <= 0
    @Condition eventPlayer.carriedSnowballSlot == 0
    
    wait(0.5, Wait.ABORT_WHEN_FALSE)
    placementWindupColor = Color.YELLOW
    playPlacementWindupFeedback()
    waitUntil(not eventPlayer.isHoldingButton(Button.MELEE) or eventPlayer.isDead() or eventPlayer.carriedSnowballSlot != 0, Math.INFINITY)
    if eventPlayer.carriedSnowballSlot:
        return
    checkEnhancementPlacement()
    if isEnhancementPlacementInvalid:
        return
    eventPlayer.enhancementBatteryPosition = enhancementPlacementPosition
    eventPlayer.hasChargeBatteryPosition = eventPlayer.enhancementBatteryPosition != 0
    #Charge Battery cooldown
    eventPlayer.enhancementBatteryPlacementCooldown = CHARGE_BATTERY_PLACEMENT_COOLDOWN
    playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.YELLOW, eventPlayer.enhancementBatteryPosition, 2)
    playEffect(getPlayers(Team.1), DynamicEffect.BUFF_EXPLOSION_SOUND, null, eventPlayer.enhancementBatteryPosition, 50)
    smallMessage(eventPlayer, "  Battery placed!")
    eventPlayer.enhancementBatteryReuseCooldown = 0
    while eventPlayer.enhancementBatteryPlacementCooldown:
        wait(1)
        eventPlayer.enhancementBatteryPlacementCooldown += -1


# Share eligibility between activation and selection; playerTargetList can briefly retain dead/unspawned players.
#!define isBatteryChargeEligible(player) player.hasSpawned() and player.isAlive() and player.getUltCharge() < 100 and distance(player, eventPlayer.enhancementBatteryPosition) < 1.5 * player.sizeScale

rule "[CHARGE_BATTERY] USAGE AND COOLDOWNS":
    @Event eachPlayer
    @Team 1
    # Native UI workaround: retain one phase/ID Condition; WORKSHOP_NATIVE_UI_CORRUPTION.md.
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.CHARGE_BATTERY)
    @Condition eventPlayer.enhancementBatteryPosition
    @Condition playerTargetList.any(lambda player: isBatteryChargeEligible(player)) == true
    
    # batteryChargeRecipient: survivor using the battery, to play feedback and grant ultimate charge before cooldown waits.
    #!define batteryChargeRecipient tmp0
    batteryChargeRecipient = (playerTargetList.filter(lambda player: isBatteryChargeEligible(player)))[0]
    # Recheck at action time: no feedback, charge or cooldown if eligibility changed since activation.
    if not batteryChargeRecipient:
        return
    playEffect(batteryChargeRecipient, DynamicEffect.BUFF_IMPACT_SOUND, null, batteryChargeRecipient, 50)
    playEffect(batteryChargeRecipient, DynamicEffect.GOOD_EXPLOSION, Color.GRAY, eventPlayer.enhancementBatteryPosition, 3)
    playEffect(getPlayers(Team.1), DynamicEffect.GOOD_PICKUP_EFFECT, Color.YELLOW, batteryChargeRecipient, 1)
    batteryChargeRecipient.setUltCharge(batteryChargeRecipient.getUltCharge() + CHARGE_BATTERY_ULT_CHARGE_PCT)
    eventPlayer.enhancementBatteryReuseCooldown = CHARGE_BATTERY_RECHARGE_DURATION
    while eventPlayer.enhancementBatteryReuseCooldown > 0:
        waitHalfSecond()
        eventPlayer.enhancementBatteryReuseCooldown += -0.5
    if ruleCondition:
        loop()


