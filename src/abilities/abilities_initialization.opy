#!mainFile "../../main.opy"

rule "HITCHHIKER ATTACHMENT HUD":
    @Condition isGameplayActive == true

    createHitchhikerHudMacro()


macro initializePlayerAugment():
    if not eventPlayer.augmentId:
        # Use the winning challenge for both initial spawns and late joins.
        eventPlayer.augmentId = Augment.KEVLAR if challengeAllowsZombieGunfire else random.randint(Augment.KEVLAR, Augment.SURVIVALIST)
    if DEBUG_ENABLE_INSPECTOR:
        # Use IDs so the log needs no additional table or phase-owned state.
        logToInspector(f"[loadout] {eventPlayer}: enhancement={eventPlayer.enhancementId} / {AUGMENT_NAMES[eventPlayer.augmentId]}")
    switch eventPlayer.augmentId:
        case Augment.KEVLAR:
            initializeKevlarAugment()
            break
        case Augment.DASH:
            initializeDashAugment()
            break
        case Augment.HIGHRISE:
            initializeHighriseAugment()
            break
        case Augment.TELEKINESIS:
            initializeTelekinesisAugment()
            break
        case Augment.AMMO_PACK:
            initializeAmmoPackAugment()
            break
        case Augment.LASER_BARRICADE:
            initializeLaserBarricadeAugmentMacro()
            break
        case Augment.SCAVENGER:
            initializeScavengerAugment()
            break
        case Augment.SURVIVALIST:
            initializeSurvivalistAugment()
            break
        case Augment.HITCHHIKER:
            initializeHitchhikerAugment()


rule "PLAYER ENHANCEMENT AND AUGMENT INITIALIZATION":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.hasSpawned() == true
    @Condition isGameplayActive == true
    @Condition eventPlayer.isDummy() == false
    @Condition eventPlayer.isHeroSwitchRespawn == false

    # Create the carried item HUD in its owner's rule, like the ability cards.
    createCarriedItemHud()
    # Initialize the enhancement before the augment's health-readiness wait.
    initializePlayerEnhancement()
    initializePlayerAugment()
