#!mainFile "../../main.opy"

macro initializeSurvivalistAugment():
    createAugmentHud(
        Augment.SURVIVALIST, AugmentIcon.SURVIVALIST,
        f"{SURVIVALIST_LIFESTEAL_PCT}% lifesteal | +{SURVIVALIST_BONUS_HP} HP",
        Color.WHITE, HudReeval.NONE
    )
    waitUntil(eventPlayer.initialMaxHealth > 0, Math.INFINITY)
    eventPlayer.addHealthPool(Health.NORMAL, SURVIVALIST_BONUS_HP, true, false)


subroutine applyEnvironmentLifesteal

# Synchronous input from BOT DIES or BOSS DIES, consumed before any wait.
#!define creditedEnvironmentDamage tmp0

macro applySurvivalistLifesteal(player, damageAmount):
    if player.augmentId == Augment.SURVIVALIST:
        heal(player, player, damageAmount * (SURVIVALIST_LIFESTEAL_PCT / 100))


def applyEnvironmentLifesteal():
    # Call Subroutine inherits Attacker from the death event.
    applySurvivalistLifesteal(attacker, creditedEnvironmentDamage)
