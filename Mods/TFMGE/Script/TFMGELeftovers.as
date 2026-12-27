// Guns that stay behind after a death. The game reuses a player's body for the next round and swaps
// its gun, but deletes the old gun only in a later step, which a death can skip. The old gun then
// stayed in the arena for good.
// The server deletes such guns; each player's own PC also stops showing any gun that nobody holds.
class UTFMGELeftoversSubsystem : UScriptWorldSubsystem
{
    // Found in the last look. Only what is still wrong in the next look is dealt with, because a
    // gun that is just being handed over is in nobody's hands for a moment too.
    UPROPERTY(Transient)
    private TArray<AItem> LooseItems;
    UPROPERTY(Transient)
    private TArray<AItemStyleActor> LooseLooks;
    UPROPERTY(Transient)
    private TArray<AItemStyleActor> HiddenLooks;
    private float64 UntilItems = 2.0;
    private float64 UntilLooks = 0.2;

    UFUNCTION(BlueprintOverride, NotBlueprintCallable)
    bool ShouldCreateSubsystem(UObject SubsystemOuter) const
    {
        UWorld World = Cast<UWorld>(SubsystemOuter);
        return World != nullptr && World.IsGameWorld();
    }

    private bool IsCarried(AItem Item) const
    {
        ADiscoveryCharacter Holder = Cast<ADiscoveryCharacter>(Item.GetOwner());
        if (!System::IsValid(Holder) || !System::IsValid(Holder.InventoryComponent))
            return false;
        FInventorySlot Slot;
        return Holder.InventoryComponent.FindSlotOfItem(Item, Slot);
    }

    private void DeleteItems()
    {
        TArray<AItem> Found;
        GetAllActorsOfClass(Found);
        TArray<AItem> Loose;
        for (int32 Index = 0; Index < Found.Num(); Index++)
        {
            AItem Item = Found[Index];
            // Only guns the game itself has already taken away from their player.
            if (!System::IsValid(Item) || Item.GetItemGivenEquippedState() != EItemGivenEquippedState::None || IsCarried(Item))
                continue;
            if (LooseItems.Contains(Item))
            {
                Item.TeardownItem_Server();
                Item.DestroyActor();
            }
            else
                Loose.Add(Item);
        }
        LooseItems = Loose;
    }

    // The map's canisters: they heal, explode, burn or block, and can be picked up and thrown.
    private void DeleteCanisters()
    {
        TArray<AExplosiveBarrelActor> Found;
        GetAllActorsOfClass(Found);
        for (int32 Index = 0; Index < Found.Num(); Index++)
        {
            if (System::IsValid(Found[Index]))
                Found[Index].DestroyActor();
        }
    }

    private bool IsLoose(AItemStyleActor Look) const
    {
        AItem Item = Cast<AItem>(Look.GetOwner());
        if (!System::IsValid(Item) || Item.GetItemStyleActor() != Look || !IsCarried(Item))
            return true;
        return !Health::IsAlive(Item.GetOwner());
    }

    private void HideLooks()
    {
        TArray<AItemStyleActor> Found;
        GetAllActorsOfClass(Found);
        TArray<AItemStyleActor> Loose;
        TArray<AItemStyleActor> Hidden;
        for (int32 Index = 0; Index < Found.Num(); Index++)
        {
            AItemStyleActor Look = Found[Index];
            if (!System::IsValid(Look))
                continue;
            bool bWasHidden = HiddenLooks.Contains(Look);
            if (!IsLoose(Look))
            {
                if (bWasHidden)
                    Look.SetActorHiddenInGame(false);
                continue;
            }
            Loose.Add(Look);
            if (!bWasHidden && !LooseLooks.Contains(Look))
                continue;
            if (!bWasHidden)
                Look.SetActorHiddenInGame(true);
            Hidden.Add(Look);
        }
        LooseLooks = Loose;
        HiddenLooks = Hidden;
    }

    UFUNCTION(BlueprintOverride, NotBlueprintCallable)
    void Tick(float DeltaTime)
    {
        UWorld Here = GetWorld();
        if (Here == nullptr || Here.IsTearingDown() || !TFMGECore::IsHere(Here))
            return;
        UntilItems -= DeltaTime;
        if (UntilItems <= 0.0)
        {
            UntilItems = 2.0;
            if (System::IsServer())
            {
                DeleteItems();
                DeleteCanisters();
            }
        }
        UntilLooks -= DeltaTime;
        if (UntilLooks <= 0.0)
        {
            UntilLooks = 0.2;
            if (Here.GetNetMode() != ENetMode::NM_DedicatedServer)
                HideLooks();
        }
    }
}
