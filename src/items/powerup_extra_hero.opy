#!mainFile "../../main.opy"

#!define EXTRA_HERO_USES 2
#!define EXTRA_HERO_SECONDS 20


macro extraHeroHudStatus():
    f"{powerUpSecondsRemaining(eventPlayer.extraHeroEndsAt)}s" if eventPlayer.extraHeroEndsAt else f"[{inputBindingString(Button.ULTIMATE)}] Swap below 100% ult"


macro switchExtraHeroTo(hero):
    # Release passenger HP and Mei's button lock on the outgoing hero, as for a manual swap.
    hitchhikerLandAtCarrier = false
    detachHitchhikerPassenger()
    eventPlayer.startForcingHero(hero)
    wait()


macro equipExtraHero():
    # A replacement changes the next swap, never the active swap's saved hero or charge.
    eventPlayer.extraHero = getAllHeroes()[eventPlayer.powerUpItemId - PowerUpItem.EXTRA_HERO]
    if not eventPlayer.extraHeroCharges and not eventPlayer.extraHeroEndsAt:
        hudText(
            eventPlayer,
            f"{heroIcon(eventPlayer.extraHero)} ×{eventPlayer.extraHeroCharges} | {extraHeroHudStatus()}",
            null, f"[{inputBindingString(Button.ULTIMATE)}] Return" if eventPlayer.extraHeroEndsAt > 0 and eventPlayer.getUltCharge() < 100 else [],
            HudPosition.RIGHT, 0.2, Color.PURPLE, null, Color.PURPLE, HudReeval.STRING
        )
        eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.EXTRA_HERO_HUD] = getLastCreatedText()
    eventPlayer.extraHeroCharges = EXTRA_HERO_USES
    playPersonalBuffSound()


rule "EXTRA HERO: ULTIMATE BUTTON":
    @Event eachPlayer
    @Team 1
    @Condition (eventPlayer.isHoldingButton(Button.ULTIMATE) or eventPlayer.getUltCharge() >= 100) == true

    # Full charge already satisfies the rule. Spending it on an instant ult (Widowmaker)
    # keeps the condition true until Q is released, so only a new press can swap heroes.
    if eventPlayer.getUltCharge() >= 100 or not isGameplayActive or not eventPlayer.isAlive() or not eventPlayer.hasSpawned():
        return
    # Keep the swap occupied until return finishes. Repeated presses must preserve the death marker.
    if eventPlayer.extraHeroEndsAt:
        eventPlayer.extraHeroEndsAt = min(eventPlayer.extraHeroEndsAt, getTotalTimeElapsed())
        wait(0.064)
        return
    # A lingering ultimate such as Infra-Sight only blocks starting a swap, never returning.
    if not eventPlayer.extraHeroCharges or eventPlayer.carriedSnowballSlot or eventPlayer.isUsingUltimate():
        return
    eventPlayer.extraHeroOriginal = eventPlayer.getHero()
    eventPlayer.extraHeroSavedUlt = eventPlayer.getUltCharge()
    eventPlayer.extraHeroCharges--
    eventPlayer.isHeroSwitchRespawn = -1
    eventPlayer.disallowButton(Button.ULTIMATE)
    eventPlayer.extraHeroEndsAt = getTotalTimeElapsed() + EXTRA_HERO_SECONDS


rule "EXTRA HERO: TEMPORARY SWAP":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.extraHeroEndsAt > 0

    switchExtraHeroTo(eventPlayer.extraHero)
    eventPlayer.setUltCharge(100)
    # The deadline turns negative on death, even if resurrection precedes the next button check.
    waitUntil(not eventPlayer.isHoldingButton(Button.ULTIMATE) or eventPlayer.extraHeroEndsAt < 0, EXTRA_HERO_SECONDS)
    # A snowball picked up while Q was held now owns the button lock.
    if not eventPlayer.carriedSnowballSlot:
        eventPlayer.allowButton(Button.ULTIMATE)
    waitUntil(getTotalTimeElapsed() >= eventPlayer.extraHeroEndsAt, Math.INFINITY)
    # PLAYER GETS DOWNED recovers falls and resurrects in place before the forced return.
    waitUntil(eventPlayer.isAlive(), Math.INFINITY)
    switchExtraHeroTo(eventPlayer.extraHeroOriginal)
    if eventPlayer.extraHeroEndsAt < 0:
        eventPlayer.setHealth(eventPlayer.getMaxHealth() * 0.1)
    eventPlayer.extraHeroEndsAt = 0
    # A swap can expire mid-carry. Only Jetpack Cat loses secondary fire.
    if eventPlayer.carriedSnowballSlot:
        eventPlayer.setSecondaryFireEnabled(eventPlayer.getHero() != Hero.JETPACK_CAT)
    eventPlayer.isHeroSwitchRespawn = true
    eventPlayer.stopForcingCurrentHero()
    eventPlayer.setUltCharge(eventPlayer.extraHeroSavedUlt)
    if not eventPlayer.extraHeroCharges:
        destroyHudText(eventPlayer.powerUpEntityIdList[PowerUpEntitySlot.EXTRA_HERO_HUD])
