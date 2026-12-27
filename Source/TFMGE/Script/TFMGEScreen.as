// The panel in the top left corner: keys, rounds, opponent, spot and gun. Layout: Assets/WBP_Keys,
// made by make_mge.py. Runs on the player's own PC.
class UTFMGEScreenSubsystem : UScriptWorldSubsystem
{
    private ATFMGELink Link;
    private float NextLook = 0.0f;
    private UTFMGEWidget Keys;
    private FString Shown = "none";
    // The spot, and how often it got its broken glass back.
    private FString Mended;
    // What this player plays on, and for how long it has been something else.
    private int32 Device = 0;
    private float DeviceTime = 0.0f;

    UFUNCTION(BlueprintOverride, NotBlueprintCallable)
    bool ShouldCreateSubsystem(UObject SubsystemOuter) const
    {
        UWorld World = Cast<UWorld>(SubsystemOuter);
        return World != nullptr && World.IsGameWorld() && World.GetNetMode() != ENetMode::NM_DedicatedServer;
    }

    private void LookUp(APlayerController Local, float DeltaTime)
    {
        NextLook -= DeltaTime;
        if (NextLook > 0.0f || System::IsValid(Link))
            return;
        NextLook = 0.5f;
        TArray<ATFMGELink> Links;
        GetAllActorsOfClass(Links);
        for (ATFMGELink Entry : Links)
        {
            if (Entry.GetOwner() == Local)
            {
                Link = Entry;
                Device = 0;
            }
        }
    }

    // Controller or mouse and keyboard, whichever was used last. The game's aim assist asks the same way.
    private void UpdateDevice(APlayerController Local, float DeltaTime)
    {
        int32 Now = UIEmbarkInputSystemHelper::IsUsingGamepad(Local) ? 2 : 1;
        DeviceTime = Now == Device ? 0.0f : DeviceTime + DeltaTime;
        // A bump against the mouse does not count.
        if (DeviceTime < 1.0f)
            return;
        Device = Now;
        DeviceTime = 0.0f;
        Link.ServerDevice(Now);
    }

    private void Draw(APlayerController Local)
    {
        if (Link.Rows == Shown)
            return;
        TArray<FString> Cells;
        Link.Rows.ParseIntoArray(Cells, "\t", false);
        if (Cells.Num() != 10)
            return;
        FString Now = Cells[7] + " " + Cells[8];
        if (Now != Mended)
            TFMGEGlass::Mend(String::Conv_StringToInt(Cells[7]));
        Mended = Now;
        if (!System::IsValid(Keys))
        {
            UClass Found = FSoftClassPath("/TFMGE/WBP_Keys.WBP_Keys_C").TryLoadClass();
            Keys = Found == nullptr ? nullptr : Cast<UTFMGEWidget>(WidgetBlueprint::CreateWidget(Found, Local));
            if (!System::IsValid(Keys))
                return;
            Keys.Dress("WBP_Keys");
            Keys.AddToViewport(80);
        }
        Shown = Link.Rows;
        bool bMatch = Cells[6] == "1";
        FString Rival = Cells[1].Len() > 18 ? Cells[1].Left(16) + "..." : Cells[1];
        Keys.Put("KeysHead", Cells[0]);
        Keys.ShowPart("KeysScore", bMatch);
        Keys.Put("KeysScore", Cells[2] + " - " + Cells[3]);
        Keys.Put("KeysVersus", bMatch ? "vs " + Rival : FString("Waiting for an opponent"));
        Keys.Put("KeysDevice", TFMGECore::DeviceName(String::Conv_StringToInt(Cells[9])));
        Keys.ShowPart("KeysGoal", bMatch);
        Keys.Put("KeysGoal", "First to " + Cells[4]);
        Keys.Put("KeysGun", Cells[5]);
    }

    UFUNCTION(BlueprintOverride, NotBlueprintCallable)
    void Tick(float DeltaTime)
    {
        APlayerController Local = Gameplay::GetPlayerController(0);
        if (!System::IsValid(Local) || !TFMGECore::IsHere(Local.GetWorld()))
            return;
        LookUp(Local, DeltaTime);
        if (!System::IsValid(Link))
            return;
        if (Local.WasInputKeyJustPressed(EKeys::F2))
            Link.ServerMove(-1);
        else if (Local.WasInputKeyJustPressed(EKeys::F3))
            Link.ServerMove(1);
        UpdateDevice(Local, DeltaTime);
        Draw(Local);
    }
}
