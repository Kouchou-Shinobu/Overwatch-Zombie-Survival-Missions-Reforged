#!mainFile "../../main.opy"

#!define CURE_BONUS_HP 100


macro useCurePowerUp():
    playEffect(getPlayers(Team.1), DynamicEffect.GOOD_PICKUP_EFFECT, Color.GREEN, eventPlayer, 1)
    eventPlayer.setStatusEffect(null, Status.PHASED_OUT, 1)
    if eventPlayer.isInfected:
        eventPlayer.isInfected = false
        eventPlayer.infectionLevel = 0
        smallMessage(eventPlayer, "You are cured!")
    else:
        eventPlayer.infectionLevel -= 1.5
        smallMessage(eventPlayer, "Your resistance to infection increased!")
    # Each use adds a separate pool that shrinks as it takes damage.
    eventPlayer.addHealthPool(Health.NORMAL, CURE_BONUS_HP, false, false)
    eventPlayer.startHealingOverTime(eventPlayer, 5, 20)
    playPersonalBuffSound()
