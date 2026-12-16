#!mainFile "../../main.opy"

rule "SOMBRA THROWS TRANSLOCATOR":
    @Event eachPlayer
    @Team 2
    @Hero sombra
    @Condition eventPlayer.botTarget != null
    @Condition isGameplayActive == true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.botIsInitializing != true
    @Condition eventPlayer.botIsTeleporting != true
    @Condition eventPlayer.botIsFacingOverridden != true
    @Condition eventPlayer.botIsCrowdControlled != true
    @Condition eventPlayer.hasStatus(Status.HACKED) != true
    @Condition eventPlayer.botAbilityTarget == null
    @Condition eventPlayer.isMeleeing() != true
    @Condition getTotalTimeElapsed() >= eventPlayer.botSombraNextThrowAt
    # Anran's 6-30 m window, scaled with the zombie size.
    @Condition abs(distance(eventPlayer, eventPlayer.botTarget) - 18 * eventPlayer.sizeScale) < 12 * eventPlayer.sizeScale
    @Condition eventPlayer.isInViewAngle(eventPlayer.botTarget.getEyePosition(), 20) == true

    waitQuarterSecondWhileActive()
    if not isInLoS(eventPlayer.getEyePosition(), eventPlayer.botTarget.getEyePosition(), BarrierLos.BLOCKED_BY_ALL_BARRIERS):
        # Back off while the throw is blocked. Losing eligibility cancels the retry.
        wait(0.75, Wait.ABORT_WHEN_FALSE)
        loop()
    eventPlayer.botIsFacingOverridden = true
    # Snapshot the throw aim before the wait. Workshop pitch is negative above the horizon.
    #!define sombraThrowDirection tmp0
    sombraThrowDirection = directionTowards(eventPlayer.getEyePosition(), eventPlayer.botTarget.getEyePosition())
    eventPlayer.startFacing(evalOnce(directionFromAngles(
        horizontalAngleOfDirection(sombraThrowDirection) + random.choice([-15, 15]),
        max(-90, verticalAngleOfDirection(sombraThrowDirection) - 20)
    )), 10000)
    eventPlayer.applyImpulse(
        normalize(Vector.UP + worldVector(random.choice([Vector.LEFT, Vector.RIGHT]), eventPlayer, Transform.ROTATION)),
        36 / sqrt(3), Relativity.TO_WORLD, Impulse.CANCEL_CONTRARY_MOTION
    )
    wait(0.064)
    # The facing override and aim change invalidate the original targeting conditions.
    if [
        eventPlayer.isAlive(), eventPlayer.botTarget, not eventPlayer.botAbilityTarget,
        not eventPlayer.botIsTeleporting, not eventPlayer.isMeleeing(),
        not eventPlayer.hasStatus(Status.HACKED), not eventPlayer.isCrowdControlled,
    ].all():
        # Team 2's native cooldown modifier is zero. Block the next throw from this press onward.
        eventPlayer.botSombraNextThrowAt = getTotalTimeElapsed() + 7.5
        pressAbility2()
        wait(0.32)
    eventPlayer.botIsFacingOverridden = false
    if eventPlayer.isAlive() and not eventPlayer.botIsTeleporting:
        restoreDefaultFacingMovement()
    if ruleCondition:
        loop()


rule "SOMBRA HACKS SURVIVOR AFTER MELEE HIT":
    @Event playerDealtDamage
    @Team 2
    @Hero sombra
    @Condition eventAbility == Button.MELEE
    @Condition eventDamage > 0
    @Condition eventPlayer.botAbilityTarget == null
    @Condition getTotalTimeElapsed() >= eventPlayer.botSombraNextHackAt
    @Condition isGameplayActive == true
    @Condition victim.getTeam() == Team.1
    @Condition victim.isAlive() == true
    @Condition victim.isUsingUltimate() != true
    @Condition victim.hasStatus(Status.INVINCIBLE) != true
    @Condition victim.hasStatus(Status.PHASED_OUT) != true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.botIsTeleporting != true
    @Condition eventPlayer.botIsCrowdControlled != true
    @Condition eventPlayer.hasStatus(Status.HACKED) != true
    @Condition isInLoS(eventPlayer.getEyePosition(), victim.getEyePosition(), BarrierLos.BLOCKED_BY_ALL_BARRIERS) == true

    # One Sombra can hold a given survivor at a time, even if they land hits together.
    if getPlayersOnHero(Hero.SOMBRA, Team.2).any(lambda sombra: sombra.botAbilityTarget == victim):
        return
    eventPlayer.botAbilityTarget = victim
    eventPlayer.botSombraHackEndsAt = getTotalTimeElapsed() + 6
    smallMessage(victim, "Sombra hacked you! Damage her to break free!")
    createBeam(getPlayers(Team.1), Beam.BAD, eventPlayer, victim, Color.RED, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    eventPlayer.botSombraHackBeam = getLastCreatedEntity()
    # Keep the barrier-aware line-of-sight check outside the array.
    while [
        getTotalTimeElapsed() < eventPlayer.botSombraHackEndsAt,
        isGameplayActive,
        eventPlayer.isAlive(),
        not eventPlayer.botIsTeleporting,
        not eventPlayer.isCrowdControlled,
        not eventPlayer.hasStatus(Status.HACKED),
        entityExists(victim),
        victim.getTeam() == Team.1,
        victim.isAlive(),
        not victim.hasStatus(Status.INVINCIBLE),
        not victim.hasStatus(Status.PHASED_OUT),
        distance(eventPlayer, victim) < 11,
    ].all() and isInLoS(eventPlayer.getEyePosition(), victim.getEyePosition(), BarrierLos.BLOCKED_BY_ALL_BARRIERS):
        # Short overlapping pulses expire on release without clearing other sources' statuses.
        victim.setStatusEffect(eventPlayer, Status.ROOTED, 0.256)
        victim.setStatusEffect(eventPlayer, Status.HACKED, 0.256)
        wait(0.24)
    destroyEffect(eventPlayer.botSombraHackBeam)
    eventPlayer.botAbilityTarget = null
    eventPlayer.botSombraNextHackAt = getTotalTimeElapsed() + 5


rule "DAMAGE INTERRUPTS SOMBRA HACK":
    @Event playerTookDamage
    @Team 2
    @Hero sombra
    @Condition eventPlayer.botAbilityTarget != null
    @Condition eventDamage > 0

    eventPlayer.botSombraHackEndsAt = 0
