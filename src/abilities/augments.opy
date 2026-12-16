#!mainFile "../../main.opy"

def playAugmentPushRing():
    playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.RED, playerBodyCenter(eventPlayer), AUGMENT_PUSH_EFFECT_RADIUS)
    playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION_SOUND, null, eventPlayer.getEyePosition() + eventPlayer.getFacingDirection(), 100)


#!include "augment_telekinesis.opy"
#!include "augment_highrise.opy"
#!include "augment_dash.opy"
#!include "augment_laser_barricade.opy"
#!include "augment_hitchhiker.opy"

rule "PLAYER MENU CONTROLS (INTERACT, AUGMENT SELECTION)":
    @Event eachPlayer
    @Team 1
    @Condition isPregameSetup == true
    @Condition eventPlayer.hasSpawned() == true
    @Condition eventPlayer.isHoldingButton(Button.INTERACT) == true

    eventPlayer.augmentId = (eventPlayer.augmentId + (Augment.HITCHHIKER if eventPlayer.isHoldingButton(Button.SECONDARY_FIRE) else 1)) % (Augment.HITCHHIKER + 1)


rule "CROUCH + INTERACT (LASER BARRICADE)":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.isHoldingButton(Button.CROUCH) == true
    @Condition eventPlayer.isHoldingButton(Button.INTERACT) == true
    @Condition (eventPlayer.enhancementId != Enhancement.WRESTLER or not eventPlayer.enhancementCarryState) == true
    @Condition canPlaceLaserBarricade() == true

    # Consume the chord even when the snowball is released before Interact is let go.
    if eventPlayer.carriedSnowballSlot and isGameplayActive:
        return
    placeLaserBarricadeAugmentMacro()


#!include "augment_kevlar.opy"


rule "DOUBLE TAP JUMP (DASH / HIGHRISE)":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isHoldingButton(Button.JUMP) == true
    @Condition eventPlayer.isAlive() == true
    # Keep the native UI phase/ID workaround after the button check.
    @Condition uiPhaseAndId(eventPlayer.augmentId in [Augment.DASH, Augment.HIGHRISE])

    waitUntil(not eventPlayer.isHoldingButton(Button.JUMP), AUGMENT_JUMP_TAP_WINDOW)
    if eventPlayer.isHoldingButton(Button.JUMP):
        return
    waitUntil(eventPlayer.isHoldingButton(Button.JUMP), AUGMENT_JUMP_TAP_WINDOW)
    if not ruleCondition:
        return

    if not survivorMovementBlocked and not eventPlayer.carriedSnowballSlot:
        if eventPlayer.augmentId == Augment.DASH:
            useDashAirActionMacro()
        else:
            useHighriseAirActionMacro()
    # Consume the second press before accepting a fresh pair.
    waitUntil(not eventPlayer.isHoldingButton(Button.JUMP), Math.INFINITY)


rule "CROUCH + JUMP (AUGMENTS)":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.isHoldingButton(Button.CROUCH) == true
    @Condition eventPlayer.isHoldingButton(Button.JUMP) == true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.carriedSnowballSlot == 0

    if eventPlayer.augmentId == Augment.TELEKINESIS:
        useTelekinesisPushMacro()
    elif eventPlayer.augmentId == Augment.HITCHHIKER:
        toggleHitchhikerAttachment()


#!include "augment_ammo_pack.opy"
