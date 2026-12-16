#!mainFile "../../main.opy"

macro clearDashProtection():
    # Expiry and death both clear the window before recomputing damage received.
    eventPlayer.augmentDashEndsAt = 0
    eventPlayer.enablePlayerCollision()
    eventPlayer.setKnockbackReceived(100)


# Dash samples movement on the second Jump press. Reuse the same scratch for
# the velocity correction. Both values are consumed before any wait.
#!define augmentDashDirection tmp0
#!define augmentDashVelocityDelta tmp0

macro useDashAirActionMacro():
    if eventPlayer.augmentDashSpent < DASH_MAX_CHARGES:
        eventPlayer.augmentDashSpent++
        augmentDashDirection = eventPlayer.getThrottle()
        # Reduce each axis to -1/0/1: adjacent inputs always make a 45-degree
        # diagonal, independent of their relative strength. Opposite inputs
        # cancel in Workshop's movement vector. Divide returns zero for a zero axis.
        augmentDashDirection = vect(
            augmentDashDirection.x / abs(augmentDashDirection.x),
            0,
            augmentDashDirection.z / abs(augmentDashDirection.z)
        )
        eventPlayer.disablePlayerCollision()
        # Resistance avoids triggering the INVINCIBLE rule that clears existing DoTs.
        eventPlayer.augmentDashEndsAt = getTotalTimeElapsed() + DASH_PHASE_DURATION
        applyDamageReceivedModifier()
        # The window also nulls knockback received. Set Knockback Received
        # ignores scripted Apply Impulse pushes, which keep their own scaling.
        eventPlayer.setKnockbackReceived(0)
        # A zero throttle vector compares equal to False and opens only the
        # protection window. Otherwise subtract current velocity to cancel
        # falling and prevent repeated dashes from stacking speed.
        if augmentDashDirection:
            augmentDashVelocityDelta = directionFromAngles(eventPlayer.getHorizontalFacingAngle() + horizontalAngleOfDirection(augmentDashDirection), DASH_LAUNCH_PITCH) * DASH_LAUNCH_SPEED - eventPlayer.getVelocity()
            applyVelocityImpulse()


rule "[DASH] CHARGE RECHARGE":
    @Event eachPlayer
    @Team 1
    # Menu selection passes through Dash; never seed another augment's shared cooldown.
    # Native UI workaround: retain one phase/ID Condition; WORKSHOP_NATIVE_UI_CORRUPTION.md.
    @Condition uiPhaseAndId(eventPlayer.augmentId == Augment.DASH)
    @Condition eventPlayer.augmentDashSpent > 0

    # Spending a second charge leaves the first wait running.
    eventPlayer.augmentDashReadyAt = getTotalTimeElapsed() + DASH_COOLDOWN
    wait(DASH_COOLDOWN)
    eventPlayer.augmentDashSpent--
    if ruleCondition:
        loop()
    eventPlayer.augmentDashReadyAt = 0
    # Catch a new spend on the same frame the meter filled.
    wait()
    if ruleCondition:
        loop()


rule "[DASH] PROTECTION EXPIRES":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.augmentDashEndsAt > 0
    @Condition getTotalTimeElapsed() >= eventPlayer.augmentDashEndsAt
    @Condition eventPlayer.isAlive() == true

    playEffect(eventPlayer, DynamicEffect.DEBUFF_IMPACT_SOUND, null, eventPlayer, 50)
    clearDashProtection()
    # Preserve Super Nano or ultimate resistance underneath Dash.
    applyDamageReceivedModifier()


macro initializeDashAugment():
    createEffect(
        eventPlayer if eventPlayer.augmentDashEndsAt else [], Effect.BAD_AURA, Color.BLUE,
        eventPlayer, DASH_MIST_RADIUS, EffectReeval.VISIBILITY_POSITION_AND_RADIUS
    )
    createAugmentHud(
        Augment.DASH, AugmentIcon.DASH,
        "{0}{1}".format(
            f"Dash: {DASH_MAX_CHARGES - eventPlayer.augmentDashSpent}/{DASH_MAX_CHARGES} | 2x [{inputBindingString(Button.JUMP)}] + Move",
            f" | {ceil(eventPlayer.augmentDashReadyAt - getTotalTimeElapsed())}s CD" if eventPlayer.augmentDashReadyAt else ""
        ),
        [Color.GREEN, Color.SKY_BLUE, Color.RED][eventPlayer.augmentDashSpent],
        HudReeval.STRING_AND_COLOR
    )
