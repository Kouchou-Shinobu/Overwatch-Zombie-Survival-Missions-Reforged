#!mainFile "../../main.opy"

# Combat HUD order on the left: roster (player slot), enhancement (97),
# augment (98), attachment status (98.5), carried powerup (100).

# Telekinesis's augmentMeleePushReadyAt aliases augmentMovementReadyAt's slot;
# the shared movement HUD reads the selected augment's deadline directly.

rule "ENHANCEMENT HUD and AUGMENT HUD (PERMANENT TABLES)":
    @Condition isGameplayActive == true
    # One table-driven call replaces the per-enhancement HUD cases; the
    # subtitle and color entries hold the same conditional expressions, which
    # reevaluate per viewer exactly as the previous per-player calls did.
    hudText(
        # Hide when the viewer has no enhancement state (including zeroed POTG
        # state). Visibility reevaluates alongside the viewer's strings/colors.
        localPlayer if localPlayer.enhancementId else null,
        ENHANCEMENT_ICONS[localPlayer.enhancementId],
        padLeftHudText([
            " ",
            f"Explosion: {ceil(localPlayer.enhancementHybridCooldown)}s CD" if localPlayer.enhancementHybridCooldown else f"2x [{inputBindingString(Button.CROUCH)}]: explode for {floor(localPlayer.infectionLevel * ZOMBIE_HYBRID_DAMAGE_PER_LEVEL)} dmg" if localPlayer.infectionLevel >= 1 else "Build infection",
            f"Stacks: {localPlayer.enhancementBulkStacks} | +{min((BULKING_SEASON_MAX_HP_MULTIPLIER - 1) * 100, localPlayer.enhancementBulkStacks * BULKING_SEASON_HP_PER_STACK_PCT)}% HP | Size: {round(localPlayer.sizeScale * 100) / 100}x | 2x [{inputBindingString(Button.CROUCH)}]: toggle size",
            f"+{BRAIN_KILLER_CRIT_BONUS_PCT}% crit dmg (+{BRAIN_KILLER_BOSS_CRIT_BONUS_PCT}% vs bosses)",
            f"Hits in {PYROTECHNIC_IGNITE_RANGE}m ignite zombies",
            f"Ability resets: {floor(localPlayer.enhancementBattleResetCharges * 100) / 100}/{BORN_TO_BATTLE_MAX_RESETS}",
            f"Place: {ceil(localPlayer.enhancementBatteryPlacementCooldown)}s CD" if localPlayer.enhancementBatteryPlacementCooldown else f"Hold [{inputBindingString(Button.MELEE)}]: aim | Release: place",
            "Attacking" if localPlayer.enhancementIsPupBeamActive else "Drone idle",
            "{1} | {0}".format(f"Pull: {ceil(localPlayer.enhancementPullReadyAt - getTotalTimeElapsed())}s CD" if getTotalTimeElapsed() < localPlayer.enhancementPullReadyAt else f"2x [{inputBindingString(Button.CROUCH)}]: pull", f"[{inputBindingString(Button.INTERACT)}]: {'throw' if localPlayer.enhancementCarryState else 'grab'}"),
            f"Frost Strike: {ceil(localPlayer.enhancementFrostStrikeReadyAt - getTotalTimeElapsed())}s CD" if getTotalTimeElapsed() < localPlayer.enhancementFrostStrikeReadyAt else f"2x [{inputBindingString(Button.CROUCH)}]: Frost Strike",
            f"Scrap: {floor(localPlayer.enhancementScrap)}/{ENGINEER_SCRAP_MAX} | 2x [{inputBindingString(Button.CROUCH)}]: +{ENGINEER_ARMOR_STACK} armor ({ENGINEER_ARMOR_ALLY_COST} ally/{ENGINEER_ARMOR_SELF_COST} self) | Hold [{inputBindingString(Button.MELEE)}]: turret ({ENGINEER_TURRET_COST})",
            f"Scan: {ceil(localPlayer.enhancementAuspexReadyAt - getTotalTimeElapsed())}s CD" if getTotalTimeElapsed() < localPlayer.enhancementAuspexReadyAt else f"2x [{inputBindingString(Button.CROUCH)}]: scan",
            f"Grapple: {ceil(localPlayer.enhancementGrapnelReadyAt - getTotalTimeElapsed())}s CD" if getTotalTimeElapsed() < localPlayer.enhancementGrapnelReadyAt else f"2x [{inputBindingString(Button.CROUCH)}]: grapple | {GRAPNEL_RANGE}m max",
            f"Infection removed: {round(localPlayer.enhancementPlagueCureTotal)}",
            "{0} | {1}".format(f"Energy: {floor(localPlayer.vitalChargeEnergy)}", f"Armed: +{floor(localPlayer.vitalChargeArmedDamage)} dmg/hit" if localPlayer.vitalChargeArmedDamage else f"2x [{inputBindingString(Button.CROUCH)}]: arm")
        ][localPlayer.enhancementId]),
        ENHANCEMENT_NAMES[localPlayer.enhancementId],
        HudPosition.LEFT, 97, Color.WHITE, Color.WHITE,
        [
            Color.WHITE,
            Color.RED if localPlayer.enhancementHybridCooldown else Color.GREEN if localPlayer.infectionLevel >= 1 else Color.WHITE,
            Color.WHITE,
            Color.WHITE,
            Color.WHITE,
            [Color.WHITE, Color.SKY_BLUE, Color.GREEN][floor(localPlayer.enhancementBattleResetCharges)],
            Color.RED if localPlayer.enhancementBatteryPlacementCooldown else Color.GREEN,
            Color.RED if localPlayer.enhancementIsPupBeamActive else Color.WHITE,
            null, # Wrestler shares the cooldown slot with Frost Strike and Auspex.
            Color.RED if getTotalTimeElapsed() < localPlayer.enhancementFrostStrikeReadyAt else Color.GREEN,
            # White below ally armor cost; sky blue when ally armor is affordable; green
            # when scrap also covers a turret. Keep thresholds tied to costs.
            Color.WHITE if localPlayer.enhancementScrap < ENGINEER_ARMOR_ALLY_COST else Color.SKY_BLUE if localPlayer.enhancementScrap < ENGINEER_TURRET_COST else Color.GREEN,
            null, # Auspex uses the Frost Strike color because they share a deadline slot.
            null, # Grapnel also uses that deadline slot.
            Color.WHITE,
            Color.YELLOW if localPlayer.vitalChargeArmedDamage else Color.GREEN if localPlayer.vitalChargeEnergy >= VITAL_CHARGE_MAX_CHARGE else Color.SKY_BLUE if localPlayer.vitalChargeEnergy >= 50 else Color.WHITE
        ][Enhancement.FROST_STRIKE if localPlayer.enhancementId in [Enhancement.WRESTLER, Enhancement.AUSPEX_SCAN, Enhancement.GRAPNEL_LAUNCHER] else localPlayer.enhancementId],
        HudReeval.VISIBILITY_STRING_AND_COLOR
    )

    # Both tables follow Augment ID order. Keep player state and cooldowns live for each viewer.
    hudText(
        # Gate on the same viewer-owned ID that selects the HUD contents.
        localPlayer if localPlayer.augmentId else null,
        AUGMENT_ICONS[localPlayer.augmentId],
        "{0}{1}{2}".format([
            " ",
            f"+{AUGMENT_KEVLAR_ARMOR} armor | {AUGMENT_KEVLAR_RANGED_DMG_RESIST}% ranged/ability dmg resist",
            "{0}{1}".format(
                f"Dash: {localPlayer.augmentDashCharges}/{DASH_MAX_CHARGES} | 2x [{inputBindingString(Button.JUMP)}] + Move",
                f" | {ceil(localPlayer.augmentDashReadyAt - getTotalTimeElapsed())}s CD" if localPlayer.augmentDashCharges < DASH_MAX_CHARGES else ""
            ),
            (f"Launch: {ceil(localPlayer.augmentMovementReadyAt - getTotalTimeElapsed())}s CD" if getTotalTimeElapsed() < localPlayer.augmentMovementReadyAt else f"2x [{inputBindingString(Button.JUMP)}]: launch"),
            f"Extended melee reach | [{inputBindingString(Button.CROUCH)}]+[{inputBindingString(Button.JUMP)}]: push forward",
            f"{AMMO_PACK_CAPACITY_MULTIPLIER}x magazine | Reload or ult to refill",
            "{0}{1}{2}".format(
                f"Hold [{inputBindingString(Button.CROUCH)}]+[{inputBindingString(Button.INTERACT)}]: aim; release [{inputBindingString(Button.INTERACT)}]: place | " if not localPlayer.augmentBarrierPlacementCooldown else "",
                f"{ceil(localPlayer.augmentBarrierHealth)} HP | " if localPlayer.augmentBarrierHealth else "",
                f"Place: {localPlayer.augmentBarrierPlacementCooldown}s CD" if localPlayer.augmentBarrierPlacementCooldown else iconString(Icon.CHECKMARK)
            ),
            f"Backpack: {len(localPlayer.augmentScavengerBackpack)}/{SCAVENGER_BACKPACK_CAPACITY} | [{inputBindingString(Button.CROUCH)}]+[{inputBindingString(Button.INTERACT)}]: store/swap | Hold [{inputBindingString(Button.RELOAD)}]: drop all",
            f"{SURVIVALIST_LIFESTEAL_PCT}% lifesteal | +{SURVIVALIST_BONUS_HP} HP",
            f"[{inputBindingString(Button.CROUCH)}]+[{inputBindingString(Button.JUMP)}]: {'detach' if localPlayer.hitchhikerAttached else 'attach near ally'}",
        ][localPlayer.augmentId],
            (f" | {ceil(localPlayer.augmentMovementReadyAt - getTotalTimeElapsed())}s CD" if getTotalTimeElapsed() < localPlayer.augmentMovementReadyAt else f" | {iconString(Icon.CHECKMARK)}")
            if localPlayer.augmentId == Augment.TELEKINESIS else "",
            leftHudPaddingConst
        ),
        AUGMENT_NAMES[localPlayer.augmentId],
        HudPosition.LEFT, 98, Color.WHITE, Color.WHITE,
        (Color.RED if getTotalTimeElapsed() < localPlayer.augmentMovementReadyAt else Color.GREEN)
        if localPlayer.augmentId in [Augment.HIGHRISE, Augment.TELEKINESIS] else [
            Color.WHITE,
            Color.WHITE,
            [Color.RED, Color.SKY_BLUE, Color.GREEN][localPlayer.augmentDashCharges],
            null,
            null,
            Color.WHITE,
            Color.RED if localPlayer.augmentBarrierPlacementCooldown else Color.GREEN,
            [Color.WHITE, Color.SKY_BLUE, Color.GREEN][len(localPlayer.augmentScavengerBackpack)],
            Color.WHITE,
            Color.WHITE,
        ][localPlayer.augmentId],
        HudReeval.VISIBILITY_STRING_AND_COLOR
    )

    createHitchhikerHudMacro()


macro initializePlayerAugment():
    if not eventPlayer.augmentId:
        # Use the winning challenge for both initial spawns and late joins.
        eventPlayer.augmentId = Augment.KEVLAR if challengeAllowsZombieGunfire else random.randint(Augment.KEVLAR, Augment.SURVIVALIST)
    if DEBUG_ENABLE_INSPECTOR:
        # Use IDs so the log needs no additional table or phase-owned state.
        logToInspector(f"[loadout] {eventPlayer}: enhancement={eventPlayer.enhancementId} / {AUGMENT_NAMES[eventPlayer.augmentId]}")
    if eventPlayer.augmentId == Augment.SCAVENGER:
        initializeScavengerAugment()
    if eventPlayer.augmentId == Augment.DASH:
        initializeDashAugment()
    if eventPlayer.augmentId == Augment.LASER_BARRICADE:
        initializeLaserBarricadeAugmentMacro()
    # HUD lives in AUGMENT HUD (PERMANENT TABLE).
    if eventPlayer.augmentId in [Augment.KEVLAR, Augment.SURVIVALIST]:
        # Share the native-health readiness gate; keep both pools recoverable.
        waitUntil(eventPlayer.initialMaxHealth > 0, Math.INFINITY)
        if eventPlayer.augmentId == Augment.KEVLAR:
            initializeKevlarAugment()
        else:
            initializeSurvivalistAugment()


rule "PLAYER ENHANCEMENT AND AUGMENT INITIALIZATION":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.hasSpawned() == true
    @Condition isGameplayActive == true
    @Condition eventPlayer.isDummy() == false
    @Condition eventPlayer.isHeroSwitchRespawn == false

    # Initialize the enhancement before the augment's health-readiness wait.
    initializePlayerEnhancement()
    initializePlayerAugment()
