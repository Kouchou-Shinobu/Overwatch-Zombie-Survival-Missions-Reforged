#!mainFile "../../main.opy"

# Double-tap launch input lives in augments.opy.


macro initializeHighriseAugment():
    createAugmentHud(
        Augment.HIGHRISE, AugmentIcon.HIGHRISE,
        f"Launch: {ceil(eventPlayer.augmentMovementReadyAt - getTotalTimeElapsed())}s CD" if getTotalTimeElapsed() < eventPlayer.augmentMovementReadyAt else
        f"2x [{inputBindingString(Button.JUMP)}]: launch",
        Color.RED if getTotalTimeElapsed() < eventPlayer.augmentMovementReadyAt else Color.GREEN,
        HudReeval.STRING_AND_COLOR
    )


macro useHighriseAirActionMacro():
    if getTotalTimeElapsed() >= eventPlayer.augmentMovementReadyAt:
        eventPlayer.augmentMovementReadyAt = getTotalTimeElapsed() + HIGHRISE_COOLDOWN
        eventPlayer.applyImpulse(Vector.UP, HIGHRISE_JUMP_IMPULSE, Relativity.TO_WORLD, Impulse.CANCEL_CONTRARY_MOTION_XYZ)
        # Arm the airborne damage bonus; the flight rule keeps it active
        # until landing or the flight timeout, then grants the grace period.
        eventPlayer.augmentJumpDamageActive = true


rule "[HIGHRISE] AIRBORNE DAMAGE":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.augmentId == Augment.HIGHRISE
    @Condition eventPlayer.augmentJumpDamageActive == true
    @Condition eventPlayer.isAlive() == true

    # Armed on activation. A grounded activation still lifts off from its own
    # impulse, so hold for that liftoff first. Landing/death or the duration
    # timeout ends the flight window; keep the bonus for the grace period.
    waitUntil(eventPlayer.isOnGround() == false or not eventPlayer.isAlive(), Math.INFINITY)
    eventPlayer.setDamageDealt(100 + HIGHRISE_DAMAGE_BONUS if eventPlayer.augmentId == Augment.HIGHRISE and eventPlayer.isAlive() and eventPlayer.augmentJumpDamageActive else 100)
    waitUntil(eventPlayer.isOnGround() or not eventPlayer.isAlive(), HIGHRISE_DAMAGE_DURATION)
    wait(HIGHRISE_DAMAGE_GRACE_PERIOD)
    eventPlayer.augmentJumpDamageActive = false
    eventPlayer.setDamageDealt(100)


rule "[HIGHRISE] GLIDE AT APEX":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.augmentId == Augment.HIGHRISE
    @Condition eventPlayer.augmentJumpDamageActive == true
    @Condition eventPlayer.getVerticalSpeed() > 0

    # Sample Jump on the first frame that is no longer rising.
    waitUntil(not eventPlayer.augmentJumpDamageActive or eventPlayer.getVerticalSpeed() <= 0, Math.INFINITY)
    if eventPlayer.augmentJumpDamageActive and eventPlayer.isHoldingButton(Button.JUMP) and not eventPlayer.zombieGravityActive:
        eventPlayer.setGravity(HIGHRISE_GLIDE_GRAVITY)
        waitUntil(not isGameplayActive or not eventPlayer.augmentJumpDamageActive or not eventPlayer.isAlive(), HIGHRISE_GLIDE_DURATION)
        if not eventPlayer.zombieGravityActive:
            eventPlayer.setGravity(100)
    # Check only the first apex of each launch, even if Jump was released.
    waitUntil(not eventPlayer.augmentJumpDamageActive, Math.INFINITY)
