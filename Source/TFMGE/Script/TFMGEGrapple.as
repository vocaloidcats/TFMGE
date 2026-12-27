// The grappling hook. The see-through walls stand in front of the map's own walls, so the hook only
// ever met them and never held. Here it goes through them to the real wall right behind. Where there
// is open air or a window behind, it finds nothing.
namespace TFMGEGrapple
{
    // How far behind a see-through wall the real one may be.
    const float64 Behind = 130.0;

    //@HookPrefix(CharacterAbilityGrappleHook::DoesGrappleTraceHit)
    bool BeforeGrappleTrace(ADiscoveryCharacter InPlayerCharacter, const FVector&in SpawnLocation, const FVector&in Direction, const float64 Range, TOptional<FHitResult>&inout __result)
    {
        if (InPlayerCharacter == nullptr || !TFMGECore::IsHere(InPlayerCharacter.GetWorld()))
            return true;
        int32 Spot = TFMGESpots::At(SpawnLocation);
        if (Spot < 0)
            return true;
        __result = Find(InPlayerCharacter, Spot, SpawnLocation, Direction, Range);
        return false;
    }

    TOptional<FHitResult> Find(ADiscoveryCharacter Player, int32 Spot, const FVector&in From, const FVector&in Direction, float64 Range)
    {
        TOptional<FHitResult> Nothing;
        AGravityGunActor Hands = Player.GetGravityGunActor();
        AActor Carried = System::IsValid(Hands) ? Hands.GetCarriedActor() : nullptr;
        FQueryTraceParams Line;
        Line.TraceStart = From;
        Line.TraceEnd = From + Direction * Range;
        Line.bTraceComplex = true;
        bool bPast = false;
        TArray<FHitResult> Hits = TraceUtils::DoRaycastMulti(Line, TraceUtils::MakeProfileTypeQuery(CollisionProfiles::GrappleHookQuery), true, false);
        for (int32 Index = 0; Index < Hits.Num(); Index++)
        {
            FHitResult Hit = Hits[Index];
            AActor Thing = Hit.GetActor();
            if (!Hit.GetbBlockingHit() || Thing == nullptr)
                continue;
            if (TFMGEWalls::IsWall(Thing))
            {
                bPast = true;
                continue;
            }
            // From here on the same as in the game.
            AActor Root = Actor::GetRootAttachParentActor(Thing);
            if (Root == nullptr || Cast<ADiscoveryCharacter>(Root) != nullptr)
                continue;
            if (Carried != nullptr && (Thing == Carried || Root == Carried))
                continue;
            UPickupableComponent Pickup = UPickupableComponent::Get(Root, NAME_None);
            if (Pickup != nullptr && Pickup.bPickupEnabled)
                continue;
            if (!DiscoveryDestructionUtils::IsDestructionGraphTargetValid(Hit.GetComponent(), Hit.BoneName))
                continue;
            if (bPast && (Cast<UCosmeticDestructibleMeshComponent>(Hit.GetComponent()) != nullptr || !TFMGESpots::IsIn(Spot, FVector(Hit.ImpactPoint), Behind)))
                return Nothing;
            return TOptional<FHitResult>(Hit);
        }
        return Nothing;
    }
}
