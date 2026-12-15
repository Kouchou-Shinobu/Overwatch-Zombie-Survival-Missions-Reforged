#!mainFile "../../main.opy"

macro initializeScavengerAugment():
    eventPlayer.augmentScavengerBackpack = []
    createAugmentHud(
        Augment.SCAVENGER, AugmentIcon.SCAVENGER,
        f"Backpack: {len(eventPlayer.augmentScavengerBackpack)}/{SCAVENGER_BACKPACK_CAPACITY} | [{inputBindingString(Button.CROUCH)}]+[{inputBindingString(Button.INTERACT)}]: store/swap | Hold [{inputBindingString(Button.RELOAD)}]: drop all",
        [Color.WHITE, Color.SKY_BLUE, Color.GREEN][len(eventPlayer.augmentScavengerBackpack)],
        HudReeval.STRING_AND_COLOR
    )


macro scavengerCrouchHeld():
    eventPlayer.augmentId == Augment.SCAVENGER and eventPlayer.isHoldingButton(Button.CROUCH)


macro scavengerBackpackFull():
    len(eventPlayer.augmentScavengerBackpack) >= SCAVENGER_BACKPACK_CAPACITY


macro stashScavengerPowerUp(itemId):
    eventPlayer.augmentScavengerBackpack.append(itemId)


macro cycleScavengerBackpack():
    # Crouch + Interact with nothing to store swaps the first reserve with the
    # active slot. Reuses the aimed-items scratch from PLAYER INTERACT.
    #!define scavCycleItemId tmp0
    scavCycleItemId = eventPlayer.powerUpItemId
    if eventPlayer.augmentScavengerBackpack:
        eventPlayer.powerUpItemId = eventPlayer.augmentScavengerBackpack[0]
        del eventPlayer.augmentScavengerBackpack[0]
    elif scavCycleItemId:
        eventPlayer.powerUpItemId = PowerUpItem.NONE
    if scavCycleItemId:
        eventPlayer.augmentScavengerBackpack.append(scavCycleItemId)


macro appendDroppedScavengerPowerUps(carriedIds):
    if eventPlayer.augmentId == Augment.SCAVENGER:
        carriedIds = carriedIds.concat(eventPlayer.augmentScavengerBackpack)
        eventPlayer.augmentScavengerBackpack = []


macro collectScavengerLoot(collector):
    # BOT DIES owns tmp0-2 during the shared Engineer/Scavenger scan.
    #!define scavengerLootItemId tmp3
    if collector.augmentId == Augment.SCAVENGER:
        if random.randint(1, 100) <= SCAVENGER_LOOT_CHANCE:
            scavengerLootItemId = random.randint(PowerUpItem.CURE, PowerUpItem.STUN)
            # An empty active slot takes the loot; reserves never activate here.
            if not collector.powerUpItemId:
                collector.powerUpItemId = scavengerLootItemId
                smallMessage(collector, "Scavenger: powerup equipped")
            elif len(collector.augmentScavengerBackpack) < SCAVENGER_BACKPACK_CAPACITY:
                collector.augmentScavengerBackpack.append(scavengerLootItemId)
                smallMessage(collector, "Scavenger: powerup added to backpack")
            else:
                supplyPowerUpIdList.append(scavengerLootItemId)
                supplyPowerUpPositionList.append(nearestWalkablePosition(victim.getPosition()) + offsetUpQuarterConst)
