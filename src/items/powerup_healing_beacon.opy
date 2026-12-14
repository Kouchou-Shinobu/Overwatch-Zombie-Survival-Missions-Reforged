#!mainFile "../../main.opy"


macro useHealingBeaconPowerUp():
    eventPlayer.powerUpHealBeaconPosition = eventPlayer.getPosition()
    eventPlayer.powerUpHealBeaconEndsAt = getTotalTimeElapsed() + 30
    playEffect(getPlayers(Team.1), DynamicEffect.GOOD_EXPLOSION, Color.YELLOW, eventPlayer.powerUpHealBeaconPosition, 10)
    playEffect(getPlayers(Team.1), DynamicEffect.BUFF_IMPACT_SOUND, null, eventPlayer.powerUpHealBeaconPosition, 50)
    # Beacon adds 50 percentage points to permanent Plague Doctor / Vital Charge bonuses.
    eventPlayer.setHealingDealt(150 + PLAGUE_DOCTOR_HEAL_BONUS_PCT if eventPlayer.enhancementId == Enhancement.PLAGUE_DOCTOR else 150 + VITAL_CHARGE_HEAL_BONUS_PCT if eventPlayer.enhancementId == Enhancement.VITAL_CHARGE else 150)
    startRule(healBeacon, StartRuleBehavior.NOOP)


def healBeacon():
    @Name "beaconofHealing (40-49)"

    createEffect(getPlayers(Team.1), Effect.LIGHT_SHAFT, Color.YELLOW, eventPlayer.powerUpHealBeaconPosition + -2 * Vector.UP, 0.5, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    eventPlayer.powerUpHealBeaconLightShaftId = getLastCreatedEntity()
    createEffect(getPlayers(Team.1), Effect.RING, Color.YELLOW, eventPlayer.powerUpHealBeaconPosition, 10, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.HEAL_BEACON_RING] = getLastCreatedEntity()
    powerUpTimerHudIndex = PowerUpTimerHud.HEALING_BEACON
    createTimedPowerUpHud()
    eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.HEAL_BEACON_HUD] = getLastCreatedText()
    createEffect(getPlayers(Team.1), Effect.BAD_AURA, Color.YELLOW, eventPlayer, PLAYER_BUFF_AURA_RADIUS, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.HEAL_BEACON_AURA] = getLastCreatedEntity()
    while getTotalTimeElapsed() < eventPlayer.powerUpHealBeaconEndsAt:
        wait(1)
        playEffect(getPlayers(Team.1), DynamicEffect.GOOD_EXPLOSION, Color.YELLOW, eventPlayer.powerUpHealBeaconPosition + Vector.UP, 0.1)
        getPlayersInRadius(eventPlayer.powerUpHealBeaconPosition, 10, eventPlayer.getTeam()).startHealingOverTime(eventPlayer, 2, 30)
    destroyEffect(eventPlayer.powerUpHealBeaconLightShaftId)
    destroyEffect(eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.HEAL_BEACON_RING])
    destroyHudText(eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.HEAL_BEACON_HUD])
    destroyEffect(eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.HEAL_BEACON_AURA])
    eventPlayer.setHealingDealt(100 + PLAGUE_DOCTOR_HEAL_BONUS_PCT if eventPlayer.enhancementId == Enhancement.PLAGUE_DOCTOR else 100 + VITAL_CHARGE_HEAL_BONUS_PCT if eventPlayer.enhancementId == Enhancement.VITAL_CHARGE else 100)
    eventPlayer.powerUpHealBeaconPosition = 0
