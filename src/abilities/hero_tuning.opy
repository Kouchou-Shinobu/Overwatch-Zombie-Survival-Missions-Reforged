#!mainFile "../../main.opy"

subroutine applyDamageReceivedModifier

rule "CC COOLDOWN FROM DOWNFALLEN/BRUTE":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isCrowdControlCooldownActive == true
    
    wait(8)
    eventPlayer.stopFacing()
    eventPlayer.isCrowdControlCooldownActive = false
    if ruleCondition:
        loop()


rule "SOMBRA USES TRANSLOCATOR":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isUsingAbility2() == true
    # Keep cleanup running when Extra Hero switches away from Sombra.
    @Condition eventPlayer.getHero() == Hero.SOMBRA

    wait(0.1, Wait.ABORT_WHEN_FALSE)
    eventPlayer.invisibilityCount++
    waitUntil(
        eventPlayer.getHero() != Hero.SOMBRA
        or eventPlayer.isUsingUltimate()
        or [Button.PRIMARY_FIRE, Button.ABILITY_1, Button.MELEE].any(lambda x: eventPlayer.isHoldingButton(x) and not eventPlayer.getAbilityCooldown(x)),
        6.8
    )
    # A normal respawn may already have cleared the shared counter.
    if eventPlayer.invisibilityCount:
        eventPlayer.invisibilityCount--


rule "DOOMFIST INVIS WHILE ULTING":
    @Event eachPlayer
    @Team 1
    @Hero doomfist
    @Condition isGameplayActive == true
    @Condition eventPlayer.isUsingUltimate() == true
    
    eventPlayer.invisibilityCount++
    waitForUltimateEnd()
    eventPlayer.invisibilityCount--


rule "MOIRA & VENTURE INVIS WHILE USING SKILL":
    @Event eachPlayer
    @Team 1
    @Condition isGameplayActive == true
    @Condition eventPlayer.isUsingAbility1() == true
    @Condition eventPlayer.getHero() in [Hero.MOIRA, Hero.VENTURE] == true
    
    eventPlayer.invisibilityCount++
    waitUntil(not eventPlayer.isUsingAbility1(), Math.INFINITY)
    eventPlayer.invisibilityCount--


rule "TRACER INVIS WHILE RECALLING":
    @Event eachPlayer
    @Team 1
    @Hero tracer
    @Condition isGameplayActive == true
    @Condition eventPlayer.isUsingAbility2() == true
    
    eventPlayer.invisibilityCount++
    waitUntil(not eventPlayer.isUsingAbility2(), Math.INFINITY)
    eventPlayer.invisibilityCount--


rule "PLAYER ULTIMATE DAMAGE RESIST":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.isUsingUltimate() == true

    applyDamageReceivedModifier()
    waitForUltimateEnd()
    applyDamageReceivedModifier()


rule "REINHARDT SHIELD SLAM STUN":
    @Event playerDealtDamage
    @Team 1
    @Hero reinhardt

    # Event eligibility stays synchronous; WORKSHOP_NATIVE_UI_CORRUPTION.md.
    if (eventPlayer.isFiringSecondaryFire() == true) and (victim != attacker):
        # Shield-active damage is sufficient; no perk or event-ability check.
        victim.setStatusEffect(attacker, Status.STUNNED, 0.6)


rule "DMON SHIELD DOWN":
    @Event eachPlayer
    @Hero dmon
    @Team 1
    @Condition not eventPlayer.isFiringSecondaryFire()
    eventPlayer.dmonShieldDownTime = getTotalTimeElapsed()

rule "BRIGITTE AND DMON SHIELD STRIKE STUN":
    @Event playerDealtDamage
    @Team 1
    @Condition eventAbility == Button.PRIMARY_FIRE
    @Condition victim != attacker

    # Surging Strike hits just after Power Barrier drops; Shield Bash keeps it active.
    # The ability filter excludes scripted damage and other abilities.
    # Keep hero eligibility synchronous; WORKSHOP_NATIVE_UI_CORRUPTION.md.
    if eventPlayer.getHero() == Hero.DMON and getTotalTimeElapsed() - eventPlayer.dmonShieldDownTime < 0.3:
        victim.setStatusEffect(attacker, Status.STUNNED, 0.6)
    elif eventPlayer.getHero() == Hero.BRIGITTE and eventPlayer.isFiringSecondaryFire() == true:
        victim.setStatusEffect(attacker, Status.STUNNED, 0.8)


rule "CASSIDY FLASHBANG STUN":
    @Event playerDealtDamage
    @Team 1
    @Hero cassidy

    # Event eligibility stays synchronous; WORKSHOP_NATIVE_UI_CORRUPTION.md.
    if (eventAbility == Button.ABILITY_2) and (victim != attacker):
        victim.setStatusEffect(attacker, Status.STUNNED, 0.8)


rule "HUDSON LIGHTS OUT DISORIENT":
    @Event playerDealtDamage
    @Team 1
    @Hero hudson
    @Condition eventAbility == Button.ULTIMATE
    @Condition victim.getTeam() == Team.2

    # Each hit refreshes the deadline on the zombie, without delayed cleanup.
    victim.botDisorientEndsAt = getTotalTimeElapsed() + 3
    victim.botTarget = null
