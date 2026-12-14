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
#!include "enhancement_frost_strike.opy"
#!include "enhancement_plague_doctor.opy"

def checkEnhancementPlacement():
    # Synchronous outputs in tmp0 and tmp1. Callers must check validity before reading the position.
    # Keep the 31 m validation ray and 30 m placement ray separate: their player filters differ.
    isEnhancementPlacementInvalid = distance(eventPlayer.getEyePosition(), raycastHitPosition(eventPlayer.getEyePosition(), eventPlayer.getEyePosition() + eventPlayer.getFacingDirection() * 31, null, null, false)) > 30 or eventPlayer.isDead()
    if not isEnhancementPlacementInvalid:
        enhancementPlacementPosition = raycastHitPosition(eventPlayer.getEyePosition(), eventPlayer.getEyePosition() + eventPlayer.getFacingDirection() * 30, null, null, false)


#!include "enhancement_pup.opy"


def clearEnhancementAttackBeam():
    destroyEffect(eventPlayer.enhancementAttackBeamEntity)
    eventPlayer.enhancementAttackBeamEntity = null


rule "ENHANCEMENT ATTACK BEAM DISCONNECT CLEANUP":
    @Event playerLeft
    @Team 1

    # Event eligibility stays synchronous; WORKSHOP_NATIVE_UI_CORRUPTION.md.
    if eventPlayer.enhancementId in [Enhancement.WRESTLER, Enhancement.FROST_STRIKE, Enhancement.AUSPEX_SCAN, Enhancement.GRAPNEL_LAUNCHER] and eventPlayer.enhancementAttackBeamEntity:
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

    waitUntil(not eventPlayer.isHoldingButton(Button.CROUCH), ENHANCEMENT_CROUCH_TAP_WINDOW)
    if eventPlayer.isHoldingButton(Button.CROUCH):
        return
    waitUntil(eventPlayer.isHoldingButton(Button.CROUCH), ENHANCEMENT_CROUCH_TAP_WINDOW)
    if not ruleCondition:
        return
    if eventPlayer.enhancementId == Enhancement.FROST_STRIKE:
        useFrostStrike()
    elif eventPlayer.enhancementId == Enhancement.ENGINEER:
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
    #Zombie Hybrid
    if eventPlayer.enhancementId == Enhancement.ZOMBIE_HYBRID:
        initializeZombieHybridMacro()
    #Infection reduced if not selected
    else:
        chaseAtRate(eventPlayer.infectionLevel, 0, 0.015 if eventPlayer.infectionLevel > 0 else 0)
    switch eventPlayer.enhancementId:
        #Pyrotechnic
        case Enhancement.PYROTECHNIC:
            initializePyrotechnicMacro()
            break
        #Plague Doctor
        case Enhancement.PLAGUE_DOCTOR:
            initializePlagueDoctorMacro()
            break
        case Enhancement.VITAL_CHARGE:
            initializeVitalChargeMacro()
            break
        case Enhancement.BULKING_SEASON:
            initializeBulkingSeasonMacro()
            break
        case Enhancement.WRESTLER:
            initializeWrestlerMacro()
            break
        #Engineer
        case Enhancement.ENGINEER:
            initializeEngineerMacro()
            break
        #Born to Battle
        case Enhancement.BORN_TO_BATTLE:
            initializeBornToBattleMacro()
            break
        #Charge Battery
        case Enhancement.CHARGE_BATTERY:
            initializeChargeBatteryMacro()
            break
        #P.U.P.
        case Enhancement.PUP:
            initializePupMacro()
