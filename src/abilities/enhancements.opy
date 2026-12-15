#!mainFile "../../main.opy"

subroutine startPupDefaultChase
subroutine resetPupColorAndBeam
subroutine applyBulkingSeasonStats
subroutine clearEnhancementAttackBeam

#!include "enhancement_zombie_hybrid.opy"
#!include "enhancement_pyrotechnic.opy"
#!include "enhancement_born_to_battle.opy"
#!include "enhancement_bulking_season.opy"
#!include "enhancement_brain_killer.opy"
#!include "enhancement_vital_charge.opy"
#!include "enhancement_plague_doctor.opy"

# Cast past the 30 m limit so a miss is distinguishable from a hit exactly at the limit.
macro enhancementPlacementHit():
    raycastHitPosition(eventPlayer.getEyePosition(), eventPlayer.getEyePosition() + eventPlayer.getFacingDirection() * 31, null, null, false)


def checkEnhancementPlacement():
    # Preview and release each take a fresh sample. Consume tmp0 and tmp1 before any wait.
    enhancementPlacementPosition = enhancementPlacementHit()
    isEnhancementPlacementInvalid = eventPlayer.isDead() or distance(eventPlayer.getEyePosition(), enhancementPlacementPosition) > 30


macro isBarricadePreviewRequested():
    eventPlayer.isBarricadeAiming and eventPlayer.isHoldingButton(Button.INTERACT)


macro isBatteryPreviewRequested():
    eventPlayer.isHoldingButton(Button.MELEE) and not eventPlayer.enhancementBatteryPlacementCooldown and not eventPlayer.carriedSnowballSlot


rule "CHARGE BATTERY AND LASER BARRICADE PREVIEW":
    @Event eachPlayer
    @Team 1
    @Condition (
        isBarricadePreviewRequested()
        or (isBatteryPreviewRequested()
            and uiPhaseAndId(eventPlayer.enhancementId == Enhancement.CHARGE_BATTERY)
            and eventPlayer.isAlive())
    ) == true

    # Both previews can be active at once. Each effect still checks its own input.
    checkEnhancementPlacement()
    eventPlayer.placementPreviewHit = null if isEnhancementPlacementInvalid else enhancementPlacementPosition
    wait(0.032, Wait.RESTART_WHEN_TRUE)
    if ruleCondition:
        loop()
    eventPlayer.placementPreviewHit = null


#!include "enhancement_pup.opy"


def clearEnhancementAttackBeam():
    destroyEffect(eventPlayer.enhancementAttackBeamEntity)
    eventPlayer.enhancementAttackBeamEntity = null


rule "ENHANCEMENT ATTACK BEAM DISCONNECT CLEANUP":
    @Event playerLeft
    @Team 1

    # Event eligibility stays synchronous; WORKSHOP_NATIVE_UI_CORRUPTION.md.
    if eventPlayer.enhancementId in [Enhancement.WRESTLER, Enhancement.AUSPEX_SCAN, Enhancement.GRAPNEL_LAUNCHER] and eventPlayer.enhancementAttackBeamEntity:
        destroyEffect(eventPlayer.enhancementAttackBeamEntity)

#!include "enhancement_wrestler.opy"
#!include "enhancement_engineer.opy"
#!include "enhancement_auspex_scan.opy"
#!include "enhancement_grapnel_launcher.opy"

rule "ENHANCEMENT DOUBLE CROUCH":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.isHoldingButton(Button.CROUCH) == true
    @Condition eventPlayer.carriedSnowballSlot == 0

    waitUntil(not eventPlayer.isHoldingButton(Button.CROUCH), ENHANCEMENT_CROUCH_TAP_WINDOW)
    if eventPlayer.isHoldingButton(Button.CROUCH):
        return
    waitUntil(eventPlayer.isHoldingButton(Button.CROUCH), ENHANCEMENT_CROUCH_TAP_WINDOW)
    if not ruleCondition:
        return
    if eventPlayer.enhancementId == Enhancement.ENGINEER:
        transferEngineerArmor()
    elif eventPlayer.enhancementId == Enhancement.AUSPEX_SCAN:
        useAuspexScan()
    elif eventPlayer.enhancementId == Enhancement.GRAPNEL_LAUNCHER:
        useGrapnelLauncher()
    elif eventPlayer.enhancementId == Enhancement.VITAL_CHARGE:
        armVitalCharge()
    elif eventPlayer.enhancementId == Enhancement.ZOMBIE_HYBRID:
        useZombieHybridExplosion()
    elif eventPlayer.enhancementId == Enhancement.BULKING_SEASON:
        toggleBulkingSeasonSize()
    elif eventPlayer.enhancementId == Enhancement.WRESTLER:
        useWrestlerPull()

#!include "enhancement_charge_battery.opy"


macro initializePlayerEnhancement():
    if not eventPlayer.enhancementId:
        # No preference and late-join zero state roll once for the current hero.
        # Hybrid/Bulking Season are tank-only and Plague Doctor/Vital Charge are support-only.
        eventPlayer.enhancementId = random.randint(
            Enhancement.ZOMBIE_HYBRID if eventPlayer.getHero() in getTankHeroes() else Enhancement.BRAIN_KILLER,
            Enhancement.VITAL_CHARGE if eventPlayer.getHero() in getSupportHeroes() else Enhancement.GRAPNEL_LAUNCHER
        )
    if eventPlayer.enhancementId != Enhancement.ZOMBIE_HYBRID:
        chaseAtRate(eventPlayer.infectionLevel, 0, 0.015 if eventPlayer.infectionLevel > 0 else 0)
    switch eventPlayer.enhancementId:
        case Enhancement.ZOMBIE_HYBRID:
            initializeZombieHybridMacro()
            break
        case Enhancement.BULKING_SEASON:
            initializeBulkingSeasonMacro()
            break
        case Enhancement.BRAIN_KILLER:
            initializeBrainKillerMacro()
            break
        case Enhancement.PYROTECHNIC:
            initializePyrotechnicMacro()
            break
        case Enhancement.BORN_TO_BATTLE:
            initializeBornToBattleMacro()
            break
        case Enhancement.CHARGE_BATTERY:
            initializeChargeBatteryMacro()
            break
        case Enhancement.PUP:
            initializePupMacro()
            break
        case Enhancement.WRESTLER:
            initializeWrestlerMacro()
            break
        case Enhancement.ENGINEER:
            initializeEngineerMacro()
            break
        case Enhancement.AUSPEX_SCAN:
            initializeAuspexScanMacro()
            break
        case Enhancement.GRAPNEL_LAUNCHER:
            initializeGrapnelLauncherMacro()
            break
        case Enhancement.PLAGUE_DOCTOR:
            initializePlagueDoctorMacro()
            break
        case Enhancement.VITAL_CHARGE:
            initializeVitalChargeMacro()
