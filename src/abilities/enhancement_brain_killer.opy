#!mainFile "../../main.opy"


macro applyBrainKillerCritMacro():
    # Scripted damage reapplies Auspex and objective resistance. Undo those factors on the triggering crit first.
    damage(victim, eventPlayer,
        eventDamage * (1 - (victim.botAuspexBonusFraction if victim.botAuspexExpiry else 0))
        * (BRAIN_KILLER_BOSS_CRIT_BONUS_PCT / 100 / (1 - victim.botObjectiveResistFraction)
            if victim.isMissionBoss else BRAIN_KILLER_CRIT_BONUS_PCT / 100))
    playEffect(eventPlayer, DynamicEffect.BAD_EXPLOSION, Color.RED, victim.getEyePosition() + directionTowards(eventPlayer.getEyePosition(), victim.getEyePosition()) * victim.sizeScale, 0.1 * victim.sizeScale)
