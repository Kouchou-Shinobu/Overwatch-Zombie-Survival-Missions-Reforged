#!mainFile "../../main.opy"

# Combat HUD order on the left: roster (player slot), enhancement (97),
# augment (98), attachment status (98.5), carried powerup (100).

# Like the roster card, create these in the owner's Each Player rule so Workshop
# can remove them on disconnect. The first hudText argument only selects viewers.
macro createEnhancementHud(abilityId, icon, description, color, reevaluation):
    hudText(
        eventPlayer, icon, padLeftHudText(description), ENHANCEMENT_NAMES[abilityId],
        HudPosition.LEFT, 97, Color.WHITE, Color.WHITE, color, reevaluation
    )


macro createAugmentHud(abilityId, icon, description, color, reevaluation):
    hudText(
        eventPlayer, icon, padLeftHudText(description), AUGMENT_NAMES[abilityId],
        HudPosition.LEFT, 98, Color.WHITE, Color.WHITE, color, reevaluation
    )
