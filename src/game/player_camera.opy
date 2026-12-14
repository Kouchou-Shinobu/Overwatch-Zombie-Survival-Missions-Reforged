#!mainFile "../../main.opy"

macro cameraHotkeyText():
    f"[{inputBindingString(Button.RELOAD)}] + [{inputBindingString(Button.CROUCH)}] + [{inputBindingString(Button.JUMP)}]"

# Freja's Take Aim needs the secondary-fire input even before she fires a bolt.
macro isAimingWithScope():
    eventPlayer.isHoldingButton(Button.SECONDARY_FIRE) if eventPlayer.getHero() == Hero.FREJA else eventPlayer.isFiringSecondaryFire()


# String conversion preserves the Workshop distinction between idle 0 and an active emote.
macro shouldPausePlayerCamera():
    eventPlayer.isDead() or f"{eventPlayer.isCommunicatingEmote()}" != "0" or (
        eventPlayer.isUsingUltimate() and eventPlayer.getHero() in [Hero.BASTION, Hero.JUNKRAT, Hero.DOOMFIST]
    ) or (
        eventPlayer.getHero() in [Hero.ANA, Hero.ASHE, Hero.WIDOWMAKER, Hero.EMRE, Hero.FREJA] and isAimingWithScope()
    )


#!define CAMERA_ORIGIN (eventPlayer + Vector.UP * (distance(eventPlayer.getEyePosition(), eventPlayer) + 0.5 * eventPlayer.sizeScale))

macro isPlayerCameraRunning():
    eventPlayer.cameraMode <= CameraMode.THIRD_PERSON


macro hmCameraPosition():
    [CAMERA_ORIGIN].map(lambda origin: raycastHitPosition(
        origin,
        raycastHitPosition(origin, origin + eventPlayer.getFacingDirection() * -3 * eventPlayer.sizeScale, null, eventPlayer, true),
        null, eventPlayer, true
    ))[0]


rule "UPDATE THIRD-PERSON CAMERA":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.cameraMode != CameraMode.NORMAL
    @Condition isPlayerCameraRunning() == shouldPausePlayerCamera()

    # Among enabled modes, only act when the current view disagrees with the pause condition.
    eventPlayer.cameraMode *= -1
    if not isPlayerCameraRunning():
        eventPlayer.stopCamera()
    else:
        if eventPlayer.cameraMode == CameraMode.HM:
            # ZSM_RE_alt_3P_camera: reuse the wall-clipped position within each live look-target evaluation.
            eventPlayer.startCamera(
                hmCameraPosition(),
                [hmCameraPosition()].map(lambda cameraPosition: cameraPosition + directionTowards(
                    cameraPosition,
                    eventPlayer.getEyePosition() + eventPlayer.getFacingDirection() / eventPlayer.hmCameraAimInv
                ) * 25)[0],
                100
            )
        else:
            # ZSMM-remixed: preserve both nested wall rays and the fast tracking speed.
            eventPlayer.startCamera(
                [CAMERA_ORIGIN].map(lambda origin: raycastHitPosition(
                    origin,
                    raycastHitPosition(origin, origin + eventPlayer.getFacingDirection() * (-3 * eventPlayer.sizeScale), null, eventPlayer, true),
                    null, eventPlayer, true
                ))[0],
                eventPlayer + eventPlayer.getFacingDirection() * 100,
                100
            )

    # Recheck after the next tick in case inputs change before the condition ever reads false.
    wait()
    if ruleCondition:
        loop()


rule "CYCLE PLAYER CAMERA":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.isPlayerActive == true
    @Condition eventPlayer.isDummy() == false
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.isHoldingButton(Button.RELOAD) == true
    @Condition eventPlayer.isHoldingButton(Button.CROUCH) == true
    @Condition eventPlayer.isHoldingButton(Button.JUMP) == true

    # Ongoing rule retriggers only after a condition becomes false and true again.
    if eventPlayer.cameraMode == CameraMode.NORMAL:
        eventPlayer.cameraMode = CameraMode.THIRD_PERSON_PAUSED
    elif abs(eventPlayer.cameraMode) == CameraMode.THIRD_PERSON_PAUSED:
        eventPlayer.stopCamera()
        # Start the donor chase when HM is selected, including while its view is paused.
        eventPlayer.hmCameraAimInv = 0.04
        chaseAtRate(eventPlayer.hmCameraAimInv, 1 / max(2, distance(
            eventPlayer.getEyePosition(),
            raycastHitPosition(
                eventPlayer.getEyePosition(), eventPlayer.getEyePosition() + eventPlayer.getFacingDirection() * 200,
                getPlayers(Team.2), eventPlayer, true
            )
        )), 1)
        eventPlayer.cameraMode = CameraMode.HM_PAUSED
    else:
        eventPlayer.cameraMode = CameraMode.NORMAL
        eventPlayer.stopCamera()
        stopChasingVariable(eventPlayer.hmCameraAimInv)

    # Player initialization disables messages. Enable them only for the switch notification.
    eventPlayer.enableMessages()
    smallMessage(eventPlayer, ["1P саmera", "3P саmera", "3P HM саmera"][eventPlayer.cameraMode])
    eventPlayer.disableMessages()
