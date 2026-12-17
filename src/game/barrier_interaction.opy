#!mainFile "../../main.opy"


macro canHandleBotBarrierContact():
    (
        not (eventPlayer.isMissionBoss or eventPlayer.botIsAttached or eventPlayer.botIsThrottleOverridden)
        # and not eventPlayer.botIsCrowdControlled
        # and not eventPlayer.hasStatus(Status.ROOTED)
        and magnitude(eventPlayer.getThrottle())
    )


macro handleBotBarrierContact():
    # A player LoS origin supplies Team 2 and starts 2 m above the feet.
    # Scratch values are consumed here before any wait or subroutine.
    #!define botBarrierProbeEnd tmp0
    #!define botBarrierRecoilVector tmp1
    #!define botBarrierProbeOrigin tmp2
    botBarrierProbeOrigin = eventPlayer.getPosition() + 2 * Vector.UP
    botBarrierRecoilVector = botBarrierProbeOrigin - eventPlayer.botTarget.getEyePosition()
    botBarrierProbeEnd = botBarrierProbeOrigin - botBarrierRecoilVector * (1.5 / max(1.5, magnitude(botBarrierRecoilVector)))
    # The target LoS starts at a different height. Exclude map geometry on
    # this exact segment only when the barrier-aware check is blocked.
    if not isInLoS(eventPlayer, botBarrierProbeEnd, BarrierLos.BLOCKED_BY_ENEMY_BARRIERS) and isInLoS(eventPlayer, botBarrierProbeEnd):
        # Keep Team 2 ownership for shield collision and offset the owner's damage multiplier.
        if eventPlayer.botDamageDealtPct > 0 and getTotalTimeElapsed() >= eventPlayer.botBarrierOrbBlockedUntil:
            # At 12 m/s the orb reaches 1.5 m in 0.125 s, with 0.019 s left before expiry.
            createProjectile(
                Projectile.ORB, eventPlayer, botBarrierProbeOrigin, normalize(-botBarrierRecoilVector),
                Relativity.TO_WORLD, ModifyHealth.DAMAGE, Team.1, ZOMBIE_BARRIER_ORB_BASE_DAMAGE * 100 / eventPlayer.botDamageDealtPct, 0, 0,
                DynamicEffect.BAD_EXPLOSION, DynamicEffect.EXPLOSION_SOUND, 0, 12, 0.144
            )
        eventPlayer.forceButtonPress(Button.PRIMARY_FIRE if eventPlayer.getHero() == Hero.REINHARDT else Button.MELEE)
        # A pitch of -2.862 and magnitude of 20.025 give 20 back and 1 up before resistance.
        eventPlayer.applyImpulse(directionFromAngles(horizontalAngleOfDirection(botBarrierRecoilVector), -2.862), 20.025 * eventPlayer.botKnockbackScale, Relativity.TO_WORLD, Impulse.CANCEL_CONTRARY_MOTION)


rule "DOMINA PANOPTICON BLOCKS BARRIER ORBS":
    @Event playerDealtDamage
    @Team 1
    @Hero domina
    @Condition eventAbility == Button.ULTIMATE
    @Condition victim.getTeam() == Team.2
    @Condition eventDamage > 0

    victim.botBarrierOrbBlockedUntil = getTotalTimeElapsed() + 4.5


macro isDominaBarrierCastPlayerValid():
    eventPlayer.isAlive() and eventPlayer.getHero() == Hero.DOMINA


rule "DOMINA BARRIER ARRAY DURABILITY":
    @Event eachPlayer
    @Hero domina
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.isHoldingButton(Button.SECONDARY_FIRE) == true
    @Condition eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) <= 0

    calculateBulkingHealthScale()
    if bulkingHealthScalePct > DOMINA_BARRIER_HEALTH_PCT:
        return

    waitUntil(not eventPlayer.isHoldingButton(Button.SECONDARY_FIRE), Math.INFINITY)
    if not isDominaBarrierCastPlayerValid():
        return

    # Barrier strength uses the temporary native health scale at deployment.
    calculateBulkingHealthScale()
    eventPlayer.dominaHealthBeforeBarrier = eventPlayer.getHealth() if eventPlayer.enhancementId == Enhancement.BULKING_SEASON and bulkingHealthScalePct > DOMINA_BARRIER_HEALTH_PCT else 0
    eventPlayer.setMaxHealth(DOMINA_BARRIER_HEALTH_PCT)

    waitUntil(eventPlayer.getAbilityCooldown(Button.SECONDARY_FIRE) > 0, 0.2)
    wait(0.08)
    # Recompute after the waits so changes to Bulking Season stacks take effect.
    calculateBulkingHealthScale()
    eventPlayer.setMaxHealth(bulkingHealthScalePct if eventPlayer.enhancementId == Enhancement.BULKING_SEASON else 100)
    if eventPlayer.dominaHealthBeforeBarrier:
        eventPlayer.setHealth(min(eventPlayer.dominaHealthBeforeBarrier, eventPlayer.getMaxHealth()))
