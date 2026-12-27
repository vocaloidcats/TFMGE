// The see-through walls around every spot. The server and each player's own PC make the same ones,
// so that both agree on where somebody can go.
namespace TFMGEWalls
{
    const FName Tag = n"TFMGEWall";

    bool IsWall(const AActor Thing)
    {
        return Thing != nullptr && Thing.ActorHasTag(Tag);
    }
}

class UTFMGEWallsSubsystem : UScriptWorldSubsystem
{
    UPROPERTY(Transient)
    private TArray<AStaticMeshActor> Walls;
    private bool bMade = false;
    private float Wait = 0.0f;

    UFUNCTION(BlueprintOverride, NotBlueprintCallable)
    bool ShouldCreateSubsystem(UObject SubsystemOuter) const
    {
        UWorld World = Cast<UWorld>(SubsystemOuter);
        return World != nullptr && World.IsGameWorld();
    }

    private void Add(UStaticMesh Mesh, const FVector&in Low, const FVector&in High, bool bSeen)
    {
        // The mesh is a cube of 1 m, standing on its origin.
        AStaticMeshActor Wall = SpawnActor(AStaticMeshActor, FVector((Low.X + High.X) * 0.5, (Low.Y + High.Y) * 0.5, Low.Z), FRotator::ZeroRotator);
        if (Wall == nullptr)
        {
            Error("[TFMGE] Could not make a wall.");
            return;
        }
        Wall.StaticMeshComponent.SetMobility(EComponentMobility::Movable);
        Wall.StaticMeshComponent.SetStaticMesh(Mesh);
        Wall.StaticMeshComponent.SetCollisionProfileName(n"BlockAll");
        Wall.StaticMeshComponent.SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
        Wall.StaticMeshComponent.SetCastShadow(false);
        Wall.StaticMeshComponent.SetVisibility(bSeen, false);
        Wall.Tags.Add(TFMGEWalls::Tag);
        Wall.SetActorScale3D(FVector(High.X - Low.X, High.Y - Low.Y, High.Z - Low.Z) * 0.01);
        Walls.Add(Wall);
    }

    UFUNCTION(BlueprintOverride, NotBlueprintCallable)
    void Tick(float DeltaTime)
    {
        if (bMade)
            return;
        Wait -= DeltaTime;
        if (Wait > 0.0f)
            return;
        Wait = 0.5f;
        if (!TFMGECore::IsHere(GetWorld()))
            return;
        bMade = true;
        UStaticMesh Mesh = Cast<UStaticMesh>(FSoftObjectPath("/TFMGE/Meshes/SM_Wall.SM_Wall").TryLoad());
        if (Mesh == nullptr)
        {
            Error("[TFMGE] The wall mesh is missing.");
            return;
        }
        TArray<FTFMGESpot> Spots = TFMGESpots::List();
        for (int32 Spot = 0; Spot < Spots.Num(); Spot++)
        {
            for (int32 Index = 0; Index < Spots[Spot].Blocks.Num(); Index++)
                Add(Mesh, Spots[Spot].Blocks[Index].Low, Spots[Spot].Blocks[Index].High, Spots[Spot].Blocks[Index].bSeen);
        }
        FString Line = "[TFMGE] Walls made: ";
        Line.Append(Walls.Num());
        Log(Line);
    }
}
