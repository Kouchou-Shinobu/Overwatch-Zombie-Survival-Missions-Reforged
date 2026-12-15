#!mainFile "../../main.opy"

# Owned rules and inline fragments; shared storage contracts stay in variables.opy.


macro canPlaceLaserBarricade():
    eventPlayer.augmentId == Augment.LASER_BARRICADE and not eventPlayer.augmentBarrierPlacementCooldown and not eventPlayer.isBarricadeAiming


macro placeLaserBarricadeAugmentMacro():
    # The aim latch is independent of the nonnegative placement cooldown.
    # After entry, placement and cooldown ignore the common input conditions.
    # Clear the placement latch on every exit before starting the normal cooldown.
    eventPlayer.isBarricadeAiming = true
    waitUntil(not eventPlayer.isHoldingButton(Button.INTERACT) or eventPlayer.isDead(), 0.5)
    if not eventPlayer.isHoldingButton(Button.INTERACT) or eventPlayer.isDead():
        eventPlayer.isBarricadeAiming = false
        return
    placementWindupColor = Color.BLUE
    playPlacementWindupFeedback()
    waitUntil(not eventPlayer.isHoldingButton(Button.INTERACT) or eventPlayer.isDead(), Math.INFINITY)
    eventPlayer.isBarricadeAiming = false
    checkEnhancementPlacement()
    if isEnhancementPlacementInvalid:
        return
    #Laser Barrier health
    stopChasing(eventPlayer.augmentBarrierHealth)
    eventPlayer.augmentBarrierRegenAt = 0
    eventPlayer.augmentBarrierHealth = 10000
    #Barrier center point
    eventPlayer.augmentBarrierPosition = enhancementPlacementPosition
    # Compute the rotated half-width once and use it for both corners before any wait.
    #!define barrierCornerOffset tmp0
    barrierCornerOffset = worldVector((0.5 * LASER_BARRICADE_AUGMENT_WIDTH) * Vector.LEFT, eventPlayer, Transform.ROTATION)
    eventPlayer.augmentBarrierCorner1 = eventPlayer.augmentBarrierPosition - barrierCornerOffset
    eventPlayer.augmentBarrierCorner2 = eventPlayer.augmentBarrierPosition + barrierCornerOffset
    eventPlayer.barrierTop1 = eventPlayer.augmentBarrierCorner1 + LASER_BARRICADE_AUGMENT_HEIGHT * Vector.UP
    eventPlayer.barrierTop2 = eventPlayer.augmentBarrierCorner2 + LASER_BARRICADE_AUGMENT_HEIGHT * Vector.UP
    # Both corners have consumed tmp0. Cache the front and back points in that order for push ties.
    #!define barrierPlacementFacing tmp0
    barrierPlacementFacing = directionFromAngles(eventPlayer.getHorizontalFacingAngle(), 0)
    eventPlayer.barrierPushPoints = [
        eventPlayer.augmentBarrierPosition + barrierPlacementFacing,
        eventPlayer.augmentBarrierPosition - barrierPlacementFacing
    ]
    eventPlayer.barrierPushDirections = eventPlayer.barrierPushPoints.map(lambda point: directionTowards(eventPlayer.augmentBarrierPosition, point))
    eventPlayer.barrierHeadings = eventPlayer.barrierPushDirections.map(lambda direction: horizontalAngleOfDirection(direction))
    eventPlayer.barrierSideAxis = eventPlayer.barrierPushDirections[0] - eventPlayer.barrierPushDirections[1]
    # Along-barrier direction, reused by collision checks.
    eventPlayer.augmentBarrierEdgeDirection = directionTowards(eventPlayer.augmentBarrierCorner1, eventPlayer.augmentBarrierCorner2)
    playEffect(getPlayers(Team.1), DynamicEffect.RING_EXPLOSION, Color.BLUE, eventPlayer.augmentBarrierPosition, 2)
    playEffect(getPlayers(Team.1), DynamicEffect.BUFF_EXPLOSION_SOUND, null, eventPlayer.augmentBarrierPosition, 50)
    smallMessage(eventPlayer, "  Barricade placed!")
    #Laser Barrier cooldown
    eventPlayer.augmentBarrierPlacementCooldown = LASER_BARRICADE_AUGMENT_COOLDOWN
    while eventPlayer.augmentBarrierPlacementCooldown:
        wait(1)
        eventPlayer.augmentBarrierPlacementCooldown += -1

macro initializeLaserBarricadeAugmentMacro():
    #Augment: Laser Barricade
    # barrierPushPoints and barrierPushDirections: paired by side until the next successful placement.
    # augmentBarrierEdgeDirection: unit direction from corner 1 to corner 2, cached for zombie collision checks.
    # augmentBarrierPlacementCooldown: remaining placement cooldown in seconds, for checks and HUD.
    # augmentBarrierPosition: placed barrier center in world coordinates, for collision checks, push points and HP text.
    # augmentBarrierCorner1: first lower corner in world coordinates, for beams and collision geometry.
    # augmentBarrierCorner2: second lower corner in world coordinates, for beams and the along-barrier direction.
    # Barrier HP stays nonnegative. Contact damage is capped at the remaining HP.
    # Both beam endpoints follow the same sample, including during the initial hold.
    createBeam(
        eventPlayer.filter(lambda _: isBarricadePreviewRequested() and eventPlayer.placementPreviewHit != null),
        Beam.BAD,
        worldVector(vect(-0.5 * LASER_BARRICADE_AUGMENT_WIDTH, 0.1, 0), eventPlayer, Transform.ROTATION) + eventPlayer.placementPreviewHit,
        worldVector(vect(0.5 * LASER_BARRICADE_AUGMENT_WIDTH, 0.1, 0), eventPlayer, Transform.ROTATION) + eventPlayer.placementPreviewHit,
        Color.GREEN, EffectReeval.VISIBILITY_POSITION_AND_RADIUS
    )
    #Barricade bottom
    createBeam(getPlayers(Team.1) if eventPlayer.augmentBarrierPosition != null else [], Beam.BAD, eventPlayer.augmentBarrierCorner1, eventPlayer.augmentBarrierCorner2, Color.BLUE, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    #Barricade side 1
    createBeam(getPlayers(Team.1) if eventPlayer.augmentBarrierHealth else [], Beam.BAD, eventPlayer.barrierTop1, eventPlayer.augmentBarrierCorner1, Color.BLUE, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    #Barricade side 2
    createBeam(getPlayers(Team.1) if eventPlayer.augmentBarrierHealth else [], Beam.BAD, eventPlayer.augmentBarrierCorner2, eventPlayer.barrierTop2, Color.BLUE, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    #Barricade top
    createBeam(getPlayers(Team.1) if eventPlayer.augmentBarrierHealth else [], Beam.BAD, eventPlayer.barrierTop2, eventPlayer.barrierTop1, Color.BLUE, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    #Barricade health
    createInWorldText(getPlayers(Team.1) if eventPlayer.augmentBarrierHealth else null, "{0}HP".format(ceil(eventPlayer.augmentBarrierHealth)), eventPlayer.augmentBarrierPosition + Vector.UP, 1.5, Clip.SURFACES, WorldTextReeval.VISIBILITY_POSITION_AND_STRING, Color.BLUE)
    createAugmentHud(
        Augment.LASER_BARRICADE, AugmentIcon.LASER_BARRICADE,
        "{0}{1}{2}".format(
            f"Hold [{inputBindingString(Button.CROUCH)}]+[{inputBindingString(Button.INTERACT)}]: aim; release [{inputBindingString(Button.INTERACT)}]: place | " if not eventPlayer.augmentBarrierPlacementCooldown else "",
            f"{ceil(eventPlayer.augmentBarrierHealth)} HP | " if eventPlayer.augmentBarrierHealth else "",
            f"Place: {eventPlayer.augmentBarrierPlacementCooldown}s CD" if eventPlayer.augmentBarrierPlacementCooldown else iconString(Icon.CHECKMARK)
        ),
        Color.RED if eventPlayer.augmentBarrierPlacementCooldown else Color.GREEN,
        HudReeval.STRING_AND_COLOR
    )


macro barrierHorizontalOffset(target, origin):
    (target.getPosition() - origin) * horizontalMaskConst


macro isInBarrierRange(target):
    (
        magnitude(barrierHorizontalOffset(target, eventPlayer.augmentBarrierPosition)) < 0.5 * LASER_BARRICADE_AUGMENT_WIDTH
        and target.getPosition().y < eventPlayer.augmentBarrierPosition.y + LASER_BARRICADE_AUGMENT_HEIGHT
        and target.getEyePosition().y > eventPlayer.augmentBarrierPosition.y
    )


macro isNearBarrierSegment(target):
    # The wall direction keeps its vertical component on slopes. Only the target offset is projected onto XZ.
    magnitude(barrierHorizontalOffset(target, eventPlayer.augmentBarrierCorner1) - eventPlayer.augmentBarrierEdgeDirection * min(
        LASER_BARRICADE_AUGMENT_WIDTH,
        abs(dotProduct(eventPlayer.augmentBarrierEdgeDirection, barrierHorizontalOffset(target, eventPlayer.augmentBarrierCorner1)))
    )) < 1.5


macro barrierWorldThrottle(target):
    worldVector(target.getThrottle(), target, Transform.ROTATION)


macro pushLaserBarricadeContacts():
    # barrierCollisionTargetIndex: barricade target index, to damage and push each zombie crossing the barrier.
    #!define barrierCollisionTargetIndex tmp0
    for barrierCollisionTargetIndex in range(len(eventPlayer.augmentBarrierTargetList)):
        # barrierCollisionTarget: current zombie, consumed by this iteration's damage/push actions before wait.
        #!define barrierCollisionTarget tmp2
        barrierCollisionTarget = eventPlayer.augmentBarrierTargetList[barrierCollisionTargetIndex]
        if not barrierCollisionTarget.hasStatus(Status.ROOTED):
            # Cap contact damage at the wall's remaining HP. Reuse it for the debit and knockdown.
            #!define barrierContactDamage tmp3
            barrierContactDamage = min(eventPlayer.augmentBarrierHealth, barrierCollisionTarget.getMaxHealth() * LASER_BARRICADE_CONTACT_DAMAGE_MULTIPLIER)
            eventPlayer.augmentBarrierHealth -= barrierContactDamage
            barrierCollisionTarget.setStatusEffect(eventPlayer, Status.ROOTED, 0.5)
            # Each full threshold adds 1s of knockdown, capped at 1s for large bosses.
            if barrierContactDamage >= LASER_BARRICADE_KNOCKDOWN_DAMAGE_THRESHOLD:
                barrierCollisionTarget.setStatusEffect(
                    eventPlayer, Status.KNOCKED_DOWN,
                    1 if barrierCollisionTarget.isMissionBoss else floor(barrierContactDamage / LASER_BARRICADE_KNOCKDOWN_DAMAGE_THRESHOLD)
                )
            damage(barrierCollisionTarget, eventPlayer, 20)
        # Reuse the zombie's position for the height check and the ground-normal ray.
        #!define barrierCollisionPosition tmp3
        barrierCollisionPosition = barrierCollisionTarget.getPosition()
        # Share the sample across walls for up to 64 ms. Measure movement from the last ray.
        if (
            getTotalTimeElapsed() >= barrierCollisionTarget.barrierSlopeUntil
            or distance(barrierCollisionPosition, barrierCollisionTarget.barrierSlopePosition) > 0.1
        ):
            barrierCollisionTarget.barrierSlopeAngle = 90 + verticalAngleOfDirection(
                raycastHitNormal(barrierCollisionPosition, barrierCollisionPosition + Vector.DOWN, null, null, false)
            )
            barrierCollisionTarget.barrierSlopePosition = barrierCollisionPosition
            barrierCollisionTarget.barrierSlopeUntil = getTotalTimeElapsed() + 0.064
        # Reuse tmp3 once the height comparison has consumed the position.
        #!define barrierImpulseVertical tmp3
        barrierImpulseVertical = (-1 if barrierCollisionPosition.y > eventPlayer.augmentBarrierPosition.y else 1) * barrierCollisionTarget.barrierSlopeAngle
        if not magnitude(barrierCollisionTarget.getThrottle()):
            # Choose the nearer side. A tie keeps the first reference point.
            barrierCollisionTarget.applyImpulse(directionFromAngles(eventPlayer.barrierHeadings[
                distance(barrierCollisionTarget, eventPlayer.barrierPushPoints[1]) < distance(barrierCollisionTarget, eventPlayer.barrierPushPoints[0])
            ], barrierImpulseVertical), 1, Relativity.TO_WORLD, Impulse.INCORPORATE_CONTRARY_MOTION)
        else:
            # A positive projection selects the back side. Consume tmp1 before the next target.
            #!define barrierSideScore tmp1
            barrierSideScore = dotProduct(barrierWorldThrottle(barrierCollisionTarget), eventPlayer.barrierSideAxis)
            if abs(barrierSideScore) < 0.001:
                # Motion nearly parallel to the wall can round to a tie. Reuse tmp1 for the angle test.
                #!define barrierPushThrottle tmp1
                barrierPushThrottle = barrierWorldThrottle(barrierCollisionTarget)
                barrierSideScore = (
                    angleBetweenVectors(barrierPushThrottle, eventPlayer.barrierPushDirections[1])
                    - angleBetweenVectors(barrierPushThrottle, eventPlayer.barrierPushDirections[0])
                )
            # Ties keep the last reference point.
            barrierCollisionTarget.applyImpulse(directionFromAngles(eventPlayer.barrierHeadings[barrierSideScore >= 0], barrierImpulseVertical), 10, Relativity.TO_WORLD, Impulse.CANCEL_CONTRARY_MOTION)


rule "[LASER_BARRICADE AUGMENT] BLOCKS ZOMBIES":
    @Event eachPlayer
    @Team 1
    @Condition eventPlayer.augmentId == Augment.LASER_BARRICADE
    @Condition eventPlayer.augmentBarrierPosition != null

    if eventPlayer.augmentBarrierHealth:
        # Project only nearby targets at wall height. The push loop reuses tmp0 after copying the contacts.
        #!define barrierContacts tmp0
        barrierContacts = getLivingPlayers(Team.2).filter(
            lambda target: isInBarrierRange(target)
        ).filter(lambda target: isNearBarrierSegment(target))
        if barrierContacts:
            eventPlayer.augmentBarrierTargetList = barrierContacts
            if eventPlayer.augmentBarrierRegenAt != -1:
                stopChasing(eventPlayer.augmentBarrierHealth)
                eventPlayer.augmentBarrierRegenAt = -1
            pushLaserBarricadeContacts()
            wait(0.016, Wait.ABORT_WHEN_FALSE)
            loop()

        # A live wall must keep scanning during the three-second recovery delay.
        if not eventPlayer.augmentBarrierRegenAt:
            goto barrierIdle
        if eventPlayer.augmentBarrierRegenAt == -1:
            eventPlayer.augmentBarrierRegenAt = getTotalTimeElapsed() + 3
        if getTotalTimeElapsed() < eventPlayer.augmentBarrierRegenAt:
            goto barrierIdle
    else:
        # Only a new placement can restore HP during the wait. Scan that wall from scratch.
        waitUntil(eventPlayer.augmentBarrierHealth, 6)
        if not ruleCondition:
            return
        if eventPlayer.augmentBarrierHealth:
            loop()
        eventPlayer.augmentBarrierHealth = 1

    eventPlayer.augmentBarrierRegenAt = 0
    chaseAtRate(eventPlayer.augmentBarrierHealth, 10000, 500, ChaseRateReeval.NONE)

    barrierIdle:
    # Idle walls sample less often. Contacts keep the original minimum wait between impulses.
    wait(0.064, Wait.ABORT_WHEN_FALSE)
    loop()
