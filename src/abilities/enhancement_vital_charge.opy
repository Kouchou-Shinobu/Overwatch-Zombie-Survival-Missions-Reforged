#!mainFile "../../main.opy"

subroutine refreshVitalChargeEnergy


macro vitalChargeEarnedEnergyTotal(player):
    (
        player.getStatistic(Stat.HEALING_DEALT) / VITAL_CHARGE_HEAL_ENERGY_DIVISOR
        + VITAL_CHARGE_ENERGY_PER_ASSIST * earnedAssists(player)
    )


macro initializeVitalChargeMacro():
    eventPlayer.setHealingDealt(100 + VITAL_CHARGE_HEAL_BONUS_PCT)
    eventPlayer.vitalChargeEnergy = 0
    eventPlayer.vitalChargeArmedDamage = 0
    eventPlayer.vitalChargeBurstDeadline = 0
    # Start from existing match stats so earlier healing and assists grant no energy.
    eventPlayer.vitalChargeStatsSnapshot = vitalChargeEarnedEnergyTotal(eventPlayer)
    createEnhancementHud(
        Enhancement.VITAL_CHARGE, EnhancementIcon.VITAL_CHARGE,
        "{0} | {1}".format(
            f"Energy: {floor(eventPlayer.vitalChargeEnergy)}",
            f"Armed: +{floor(eventPlayer.vitalChargeArmedDamage)} dmg/hit" if eventPlayer.vitalChargeArmedDamage else f"2x [{inputBindingString(Button.CROUCH)}]: arm"
        ),
        Color.YELLOW if eventPlayer.vitalChargeArmedDamage else
        Color.GREEN if eventPlayer.vitalChargeEnergy >= VITAL_CHARGE_MAX_CHARGE else
        Color.SKY_BLUE if eventPlayer.vitalChargeEnergy >= 50 else Color.WHITE,
        HudReeval.STRING_AND_COLOR
    )


macro applyVitalChargeHitMacro(hitTarget):
    if eventPlayer.vitalChargeArmedDamage:
        if not eventPlayer.vitalChargeBurstDeadline:
            eventPlayer.vitalChargeBurstDeadline = getTotalTimeElapsed() + VITAL_CHARGE_BURST_DURATION
        if getTotalTimeElapsed() < eventPlayer.vitalChargeBurstDeadline:
            damage(hitTarget, eventPlayer, eventPlayer.vitalChargeArmedDamage * (VITAL_CHARGE_BOSS_DAMAGE_PCT / 100 if hitTarget in bossStateList else 1))


macro creditVitalChargeHealthPackMacro():
    if isGameplayActive and eventPlayer.enhancementId == Enhancement.VITAL_CHARGE:
        eventPlayer.vitalChargeEnergy += eventHealing / VITAL_CHARGE_HEAL_ENERGY_DIVISOR


macro armVitalCharge():
    if eventPlayer.vitalChargeArmedDamage:
        return
    # Spend from the current balance even between background samples.
    refreshVitalChargeEnergy()
    if eventPlayer.vitalChargeEnergy <= 0:
        return
    eventPlayer.vitalChargeArmedDamage = min(eventPlayer.vitalChargeEnergy, VITAL_CHARGE_MAX_CHARGE)
    eventPlayer.vitalChargeEnergy -= eventPlayer.vitalChargeArmedDamage


rule "VITAL CHARGE STORES HEALING AND ASSISTS":
    @Event eachPlayer
    @Team 1
    # Native UI workaround: retain one phase/ID Condition; WORKSHOP_NATIVE_UI_CORRUPTION.md.
    @Condition uiPhaseAndId(eventPlayer.enhancementId == Enhancement.VITAL_CHARGE)

    wait(VITAL_CHARGE_ENERGY_REFRESH_INTERVAL, Wait.ABORT_WHEN_FALSE)
    refreshVitalChargeEnergy()
    loop()


def refreshVitalChargeEnergy():
    @Name "refreshVitalChargeEnergy"

    # Sample native Healing Dealt and assists together. tmp0 is synchronous scratch.
    #!define vitalChargeCurrentEarnedEnergy tmp0
    vitalChargeCurrentEarnedEnergy = vitalChargeEarnedEnergyTotal(eventPlayer)
    if vitalChargeCurrentEarnedEnergy != eventPlayer.vitalChargeStatsSnapshot:
        eventPlayer.vitalChargeEnergy += max(
            0, vitalChargeCurrentEarnedEnergy - eventPlayer.vitalChargeStatsSnapshot
        )
        # A stat reset establishes a new baseline without reducing the balance.
        eventPlayer.vitalChargeStatsSnapshot = vitalChargeCurrentEarnedEnergy


rule "VITAL CHARGE CLEARS BURST":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.vitalChargeArmedDamage > 0
    @Condition (eventPlayer.isDead() or eventPlayer.vitalChargeBurstDeadline > 0 and getTotalTimeElapsed() >= eventPlayer.vitalChargeBurstDeadline) == true

    if eventPlayer.enhancementId != Enhancement.VITAL_CHARGE:
        return

    eventPlayer.vitalChargeArmedDamage = 0
    eventPlayer.vitalChargeBurstDeadline = 0
