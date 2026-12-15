#!mainFile "../../main.opy"


macro useZombieHybridExplosion():
    if eventPlayer.enhancementHybridCooldown or eventPlayer.infectionLevel < 1:
        return
    explosionSequence()
    stopDamageOverTime(eventPlayer.infectionDamageOverTimeId)
    eventPlayer.infectionLevel = 0
    eventPlayer.enhancementHybridCooldown = ZOMBIE_HYBRID_EXPLOSION_COOLDOWN
    while eventPlayer.enhancementHybridCooldown:
        wait(1)
        eventPlayer.enhancementHybridCooldown += -1


macro initializeZombieHybridMacro():
    # enhancementHybridCooldown: remaining explosion cooldown in seconds (20 on use), for activation checks and HUD.
    startDamageModification(eventPlayer, getPlayers(Team.2), 90)
    eventPlayer.explosionScale = 1.25
    eventPlayer.explosionInnerColor = Color.GRAY
    eventPlayer.explosionOuterColor = Color.LIME_GREEN
    createEnhancementHud(
        Enhancement.ZOMBIE_HYBRID, EnhancementIcon.ZOMBIE_HYBRID,
        f"Explosion: {ceil(eventPlayer.enhancementHybridCooldown)}s CD" if eventPlayer.enhancementHybridCooldown else
        f"2x [{inputBindingString(Button.CROUCH)}]: explode for {floor(eventPlayer.infectionLevel * ZOMBIE_HYBRID_DAMAGE_PER_LEVEL)} dmg" if eventPlayer.infectionLevel >= 1 else
        "Build infection",
        Color.RED if eventPlayer.enhancementHybridCooldown else
        Color.GREEN if eventPlayer.infectionLevel >= 1 else Color.WHITE,
        HudReeval.STRING_AND_COLOR
    )
