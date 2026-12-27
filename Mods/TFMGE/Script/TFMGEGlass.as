// The only things that can be broken: the glass of the doors, and windows between two rooms of the
// same spot, but not the panes above them. Every match starts with all of it whole again.
class UTFMGEGlassState : UObject
{
    TArray<TWeakObjectPtr<UDiscoveryStaticMeshComponent>> Broken;
}

namespace TFMGEGlass
{
    UTFMGEGlassState State()
    {
        return Cast<UTFMGEGlassState>(UTFMGEGlassState.GetDefaultObject());
    }

    bool CanBreak(const UDiscoveryStaticMeshComponent Part)
    {
        // Other things of the same kind, such as bollards, are not glass.
        if (Cast<UCosmeticDestructibleMeshComponent>(Part) == nullptr || Part.StaticMesh == nullptr || !Part.StaticMesh.GetName().ToString().Contains("Glass"))
            return false;
        // Its glass is a part of its own, the door itself stays.
        if (Cast<ADiscoveryDoorActorBase>(Part.GetOwner()) != nullptr)
            return true;
        FVector Middle = Part.GetBoundsOrigin();
        FVector Half = Part.GetBoundsExtent();
        FVector Across = Half.X < Half.Y ? FVector(70.0, 0.0, 0.0) : FVector(0.0, 70.0, 0.0);
        int32 Spot = TFMGESpots::At(Middle + Across);
        if (Spot < 0 || TFMGESpots::At(Middle - Across) != Spot)
            return false;
        // It has to begin at the floor.
        return Middle.Z - Half.Z < TFMGECore::State().Spots[Spot].StartA.Z + 50.0;
    }

    //@HookPostfix(UDiscoveryStaticMeshComponent::SetIsBroken)
    void AfterSetIsBroken(UDiscoveryStaticMeshComponent __instance, const bool bNewIsBroken)
    {
        if (bNewIsBroken && TFMGECore::IsHere(__instance.GetWorld()) && CanBreak(__instance))
            State().Broken.AddUnique(__instance);
    }

    // Runs on the server, and then also on the PC of whoever is at the spot (TFMGEScreen.as).
    void Mend(int32 Spot)
    {
        TFMGESpots::Fill();
        TArray<TWeakObjectPtr<UDiscoveryStaticMeshComponent>> Left;
        for (TWeakObjectPtr<UDiscoveryStaticMeshComponent>& Entry : State().Broken)
        {
            UDiscoveryStaticMeshComponent Part = Entry.Get();
            if (!System::IsValid(Part))
                continue;
            if (TFMGESpots::IsIn(Spot, Part.GetBoundsOrigin(), 130.0))
                Part.OnReset();
            else
                Left.Add(Part);
        }
        State().Broken = Left;
    }
}
