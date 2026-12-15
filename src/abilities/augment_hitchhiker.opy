#!mainFile "../../main.opy"

macro initializeHitchhikerAugment():
    createAugmentHud(
        Augment.HITCHHIKER, AugmentIcon.HITCHHIKER,
        f"[{inputBindingString(Button.CROUCH)}]+[{inputBindingString(Button.JUMP)}]: {'detach' if eventPlayer.hitchhikerAttached else 'attach near ally'}",
        Color.WHITE, HudReeval.STRING
    )


macro createHitchhikerHudMacro():
    # Attachment status subheaders: one persistent call each for the passenger
    # and the carrier, reevaluated per viewer; the carrier-side text reads the
    # passenger back-reference instead of scanning for it.
    hudSubheader(
        getPlayers(Team.1).filter(lambda player: player.hitchhikerAttached),
        padLeftHudText(f"Attached to {heroIcon(localPlayer.hitchhikerCarrier.getHero())} {localPlayer.hitchhikerCarrier}"),
        HudPosition.LEFT, 98.5, Color.WHITE, HudReeval.VISIBILITY_AND_STRING
    )
    hudSubheader(
        getPlayers(Team.1).filter(lambda player: player.hitchhikerPassenger
            and player.hitchhikerPassenger.hitchhikerAttached),
        padLeftHudText(f"{heroIcon(localPlayer.hitchhikerPassenger.getHero())} {localPlayer.hitchhikerPassenger} is attached"),
        HudPosition.LEFT, 98.5, Color.WHITE, HudReeval.VISIBILITY_AND_STRING
    )


macro toggleHitchhikerAttachment():
    if eventPlayer.hitchhikerAttached:
        hitchhikerLandAtCarrier = true
        detachHitchhikerPassenger()
        return

    if eventPlayer.hitchhikerCarrierPool or getTotalTimeElapsed() < eventPlayer.hitchhikerAttachReadyAt:
        return

    # Pick the eligible carrier nearest the passenger's aim.
    aimSortedEyeTarget = playerTargetList.exclude(eventPlayer).filter(lambda x: not x.isAttached and not x.hitchhikerCarrierPool and not x.isCrowdControlled and distance(eventPlayer, x) < x.sizeScale * HITCHHIKER_ATTACH_RANGE_SCALE)
    chooseAimSortedEyeTarget()
    eventPlayer.hitchhikerCarrier = aimSortedEyeTarget
    if not entityExists(eventPlayer.hitchhikerCarrier):
        return

    # hitchhikerLocalAttachmentOffset: rotate the relative displacement into carrier space before any wait.
    #!define hitchhikerLocalAttachmentOffset tmp0
    hitchhikerLocalAttachmentOffset = localVector(
        (directionFromAngles(horizontalAngleOfDirection(directionTowards(eventPlayer.hitchhikerCarrier, eventPlayer)), 0) + Vector.UP) * eventPlayer.hitchhikerCarrier.sizeScale,
        eventPlayer.hitchhikerCarrier, Transform.ROTATION
    )
    # Place passenger behind the carrier.
    if hitchhikerLocalAttachmentOffset.z > 0:
        # hitchhikerLocalAttachmentOffset: mirror a forward offset behind the carrier.
        hitchhikerLocalAttachmentOffset *= vect(1, 1, -1)
    # hitchhikerLocalAttachmentOffset: raise the final local offset before capturing it in attachTo.
    hitchhikerLocalAttachmentOffset += Vector.UP
    eventPlayer.hitchhikerAttached = true
    # Cryo-Freeze while attached breaks the attachment, so Mei may not use Ability 1 while hitchhiking.
    if eventPlayer.getHero() == Hero.MEI:
        eventPlayer.disallowButton(Button.ABILITY_1)
    eventPlayer.attachTo(eventPlayer.hitchhikerCarrier, evalOnce(hitchhikerLocalAttachmentOffset))
    smallMessage(eventPlayer, "You are attached")
    eventPlayer.addHealthPool(Health.NORMAL, eventPlayer.hitchhikerCarrier.initialMaxHealth, true, false)
    eventPlayer.hitchhikerPassengerPoolId = getLastCreatedHealthPool()
    # Reserve the carrier in the same synchronous segment as the two grants.
    eventPlayer.hitchhikerCarrier.addHealthPool(Health.NORMAL, eventPlayer.initialMaxHealth, true, false)
    eventPlayer.hitchhikerCarrier.hitchhikerCarrierPool = [getLastCreatedHealthPool()]
    eventPlayer.hitchhikerCarrier.hitchhikerPassenger = eventPlayer


rule "[HITCHHIKER] FORCE DETACH":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.hitchhikerAttached == true
    @Condition (not entityExists(eventPlayer.hitchhikerCarrier)
        or eventPlayer.concat(eventPlayer.hitchhikerCarrier).any(lambda player: player.isDead() or not player.hasSpawned() or player.hasStatus(Status.KNOCKED_DOWN))
        or distance(eventPlayer, eventPlayer.hitchhikerCarrier) > HITCHHIKER_DETACH_RANGE_SCALE * eventPlayer.hitchhikerCarrier.sizeScale
    ) == true

    hitchhikerLandAtCarrier = true
    detachHitchhikerPassenger()


def detachHitchhikerPassenger():
    @Name "detachHitchhikerPassenger"
    # Synchronous: consume hitchhikerLandAtCarrier without yielding or retaining it.
    if not eventPlayer.hitchhikerAttached:
        return

    eventPlayer.detach()
    if hitchhikerLandAtCarrier and entityExists(eventPlayer.hitchhikerCarrier) and eventPlayer.hasSpawned() and distance(eventPlayer, eventPlayer.hitchhikerCarrier) < HITCHHIKER_DETACH_RANGE_SCALE * eventPlayer.hitchhikerCarrier.sizeScale:
        eventPlayer.teleport(eventPlayer.hitchhikerCarrier.getPosition())
    smallMessage(eventPlayer, "You have detached")
    eventPlayer.hitchhikerAttached = false
    if eventPlayer.getHero() == Hero.MEI:
        eventPlayer.allowButton(Button.ABILITY_1)
    eventPlayer.hitchhikerCarrier = 0
    removeHealthPool(eventPlayer.hitchhikerPassengerPoolId)
    eventPlayer.hitchhikerAttachReadyAt = getTotalTimeElapsed() + HITCHHIKER_DETACH_COOLDOWN


rule "[HITCHHIKER] RELEASE CARRIER HEALTH POOL":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.hitchhikerCarrierPool != null

    waitUntil(not entityExists(eventPlayer.hitchhikerPassenger) or eventPlayer.hitchhikerPassenger.hitchhikerCarrier != eventPlayer, Math.INFINITY)
    removeHealthPool(eventPlayer.hitchhikerCarrierPool[0])
    eventPlayer.hitchhikerPassenger = null
    eventPlayer.hitchhikerCarrierPool = null
    # Catch a new passenger who boards before this rule can rearm on a false condition.
    wait()
    if ruleCondition:
        loop()


rule "[HITCHHIKER] BALANCE LINKED HEALTH":
    @Event eachPlayer
    @Team 1
    # Hitchhiker owns the attachment flag on Team 1.
    @Condition eventPlayer.hitchhikerAttached == true
    @Condition eventPlayer.isAlive() == true
    @Condition eventPlayer.hitchhikerCarrier.isAlive() == true
    @Condition abs(eventPlayer.getNormalizedHealth() - eventPlayer.hitchhikerCarrier.getNormalizedHealth()) > HITCHHIKER_HEALTH_DIFFERENCE_THRESHOLD

    # Carrier reference stays live until the health-sorted pair replaces it in tmp3.
    #!define hitchhikerHealthCarrier tmp3
    hitchhikerHealthCarrier = eventPlayer.hitchhikerCarrier
    # hitchhikerSharedHealthRatio: conserve combined HP at a shared health fraction.
    #!define hitchhikerSharedHealthRatio tmp0
    hitchhikerSharedHealthRatio = (eventPlayer.getHealth() + hitchhikerHealthCarrier.getHealth()) / (eventPlayer.getMaxHealth() + hitchhikerHealthCarrier.getMaxHealth())
    # hitchhikerHealthOrder: capture both players before either update. Give HP before taking it.
    #!define hitchhikerHealthOrder tmp3
    hitchhikerHealthOrder = sorted(eventPlayer.concat(hitchhikerHealthCarrier), lambda x: x.getNormalizedHealth())
    #!define hitchhikerHealthIndex tmp1
    #!define hitchhikerHealthRecipient tmp2
    for hitchhikerHealthIndex in range(2):
        hitchhikerHealthRecipient = hitchhikerHealthOrder[hitchhikerHealthIndex]
        hitchhikerHealthRecipient.setHealth(hitchhikerHealthRecipient.getMaxHealth() * hitchhikerSharedHealthRatio)
    wait()
    if ruleCondition:
        loop()
