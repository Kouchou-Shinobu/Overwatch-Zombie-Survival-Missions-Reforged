#!mainFile "../../main.opy"

subroutine refillAmmoPack

# Synchronous input. Magazine setup sets true, and reload and ultimate refills set false.
#!define ammoPackApplyCapacity tmp1

macro initializeAmmoPackAugment():
    createAugmentHud(
        Augment.AMMO_PACK, AugmentIcon.AMMO_PACK,
        f"{AMMO_PACK_CAPACITY_MULTIPLIER}x magazine | Reload or ult to refill",
        Color.WHITE, HudReeval.NONE
    )


macro ammoPackCapacity():
    # An unlisted hero has index -1 and uses the leading zero.
    numbersList[(NL_AMMO_PACK_OFFSET + 1) + heroCatalogConst.index(eventPlayer.getHero())]

macro ammoPackClip():
    # Kunai and Thorn Volley use the second clip.
    1 if eventPlayer.getHero() in [Hero.KIRIKO, Hero.LIFEWEAVER] else 0

macro isAmmoPackReloading():
    # Cassidy's Combat Roll also reloads the weapon.
    eventPlayer.isReloading() or (eventPlayer.getHero() == Hero.CASSIDY and eventPlayer.isUsingAbility1())

rule "AMMO PACK MAGAZINES":
    @Event eachPlayer
    @Team 1
    # Native UI workaround: retain one phase/ID Condition.
    @Condition eventPlayer.augmentId == Augment.AMMO_PACK
    @Condition eventPlayer.hasSpawned() == true
    @Condition eventPlayer.isAlive() == true
    @Condition ammoPackCapacity() >= 1

    ammoPackApplyCapacity = true
    refillAmmoPack()

rule "AMMO PACK REFILL":
    @Event eachPlayer
    @Team 1
    # Native UI workaround: retain one phase/ID Condition.
    @Condition eventPlayer.augmentId == Augment.AMMO_PACK
    @Condition eventPlayer.hasSpawned() == true
    @Condition eventPlayer.isAlive() == true
    @Condition isAmmoPackReloading() == true

    waitUntil(not isAmmoPackReloading(), Math.INFINITY)
    if eventPlayer.isAlive() and eventPlayer.hasSpawned():
        ammoPackApplyCapacity = false
        refillAmmoPack()


def refillAmmoPack():
    # Use one lookup per refill. The scratch slot is consumed without a wait.
    #!define ammoPackRefillCapacity tmp0
    ammoPackRefillCapacity = ammoPackCapacity()
    # Resolve clip and capacity once, before the two synchronous writes.
    #!define ammoPackRefillClip tmp2
    ammoPackRefillClip = ammoPackClip()
    if ammoPackApplyCapacity:
        eventPlayer.setMaxAmmo(evalOnce(ammoPackRefillClip), evalOnce(ammoPackRefillCapacity))
    if ammoPackRefillCapacity >= 1:
        eventPlayer.setAmmo(ammoPackRefillClip, ammoPackRefillCapacity)
