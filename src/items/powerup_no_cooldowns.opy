#!mainFile "../../main.opy"


macro useNoCooldownsPowerUp():
    noCooldownsDuration = 15
    noCooldowns()


def noCooldowns():
    @Name "noCooldowns"

    # Consume the duration before any other call. A pickup refreshes the running timer.
    eventPlayer.noCooldownsEndTime = getTotalTimeElapsed() + noCooldownsDuration
    playPersonalBuffSound()
    playEffect(eventPlayer, DynamicEffect.GOOD_PICKUP_EFFECT, powerUpColorListConst[PowerUpItem.NO_COOLDOWNS], eventPlayer, 50)
