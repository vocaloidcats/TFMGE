// Straight 1v1 duels, like MGE. Two players share a spot (TFMGESpots.as) and fight round after
// round, every round with another class and gun, always the same for both. The first to win enough
// rounds wins the match; then the pair moves on to another spot. Somebody without an opponent can
// walk around their spot until one comes. Everything here runs on the server, except the link.

struct FTFMGEGear
{
    EArchetypeSize Size = EArchetypeSize::Medium;
    TWeakObjectPtr<UDiscoveryItemCardDataAsset> Gun;
    TWeakObjectPtr<UDiscoveryItemCardDataAsset> Spec;
    TArray<TWeakObjectPtr<UDiscoveryItemCardDataAsset>> Gadgets;
}

struct FTFMGEFighter
{
    TWeakObjectPtr<AController> Controller;
    TWeakObjectPtr<ATFMGELink> Link;
    // -1 = has no place yet
    int32 Spot = -1;
    // 0 or 1, the two never share one.
    int32 Side = 0;
    int32 Score = 0;
    // 1 = mouse and keyboard, 2 = controller, 0 = not known yet, or a bot
    int32 Device = 0;
    bool bNeedsSpawn = false;
    // Had a living body this round. Without one a round never counts.
    bool bAppeared = false;
    // Since when they have been without an opponent.
    float64 AloneSince = 0.0;
}

// What goes on at one spot.
struct FTFMGEFight
{
    // 0 = nobody or one player, 1 = a round, 2 = the pause after it
    int32 Phase = 0;
    int32 Round = 0;
    // When the countdown is over.
    float64 LiveAt = 0.0;
    // When the pause is over.
    float64 PauseUntil = 0.0;
    bool bMatchOver = false;
    FTFMGEGear Gear;
}

// One per player, only sent to that player.
class ATFMGELink : AActor
{
    // Spot, opponent, own rounds, their rounds, rounds to win, gun, 0 = alone / 1 = in a match,
    // number of the spot, how often it got its glass back, what the opponent plays on.
    UPROPERTY(Replicated, BlueprintReadWrite, EditAnywhere)
    FString Rows;
    private float64 NextPress = 0.0;

    default
    {
        SetbReplicates(Value: true);
        SetbOnlyRelevantToOwner(true);
        SetbReplicateMovement(false);
    }

    // 1 = the next spot, -1 = the one before.
    UFUNCTION(Server, BlueprintCallable)
    void ServerMove(int32 Way)
    {
        float64 Now = Gameplay::GetRealTimeSeconds();
        if (!System::IsServer() || Now < NextPress)
            return;
        NextPress = Now + 1.0;
        TFMGECore::Move(Cast<AController>(GetOwner()), Way < 0 ? -1 : 1);
    }

    // What this player plays on, see FTFMGEFighter::Device.
    UFUNCTION(Server, BlueprintCallable)
    void ServerDevice(int32 Device)
    {
        int32 Index = TFMGECore::IndexOf(Cast<AController>(GetOwner()));
        if (System::IsServer() && Index >= 0 && (Device == 1 || Device == 2))
            TFMGECore::State().Fighters[Index].Device = Device;
    }
}

class UTFMGECoreState : UObject
{
    FString WorldName;
    TArray<FTFMGEFighter> Fighters;
    TArray<FTFMGEFight> Fights;
    TArray<FTFMGESpot> Spots;
    // Goes up whenever a spot gets its broken glass back, one per spot.
    TArray<int32> Mended;
}

namespace TFMGECore
{
    // Nobody can be hurt during the first seconds of a round.
    const float64 CountdownSeconds = 2.0;
    const float64 PauseSeconds = 1.5;
    const float64 MatchPauseSeconds = 4.0;
    // After this the healthier player wins the round.
    const float64 RoundSeconds = 90.0;

    UTFMGECoreState State()
    {
        return Cast<UTFMGECoreState>(UTFMGECoreState.GetDefaultObject());
    }

    // The map belongs to the game, so its name alone is not enough.
    bool IsHere(const UWorld World)
    {
        return World != nullptr && World.GetPathName().Contains("MP_Arena_02") && Cast<ADevelopmentGameState>(DiscoveryGameState::GetGameState()) != nullptr;
    }

    ADiscoveryPlayerState PlayerOf(const AController Controller)
    {
        return Controller == nullptr ? nullptr : Cast<ADiscoveryPlayerState>(Controller.GetPlayerState());
    }

    // Players who are still loading get no place yet.
    bool IsReady(const AController Controller)
    {
        ADiscoveryPlayerState Player = PlayerOf(Controller);
        return Player != nullptr && (Player.IsABot() || Player.bPlayerHasFinishedInitSteps);
    }

    FString DeviceName(int32 Device)
    {
        return Device == 2 ? FString("Controller") : (Device == 1 ? FString("MNK") : FString(""));
    }

    int32 IndexOf(const AController Controller)
    {
        for (int32 Index = 0; Index < State().Fighters.Num(); Index++)
        {
            if (Controller != nullptr && State().Fighters[Index].Controller.Get() == Controller)
                return Index;
        }
        return -1;
    }

    int32 OpponentOf(int32 Fighter)
    {
        for (int32 Index = 0; Index < State().Fighters.Num(); Index++)
        {
            if (Index != Fighter && State().Fighters[Fighter].Spot >= 0 && State().Fighters[Index].Spot == State().Fighters[Fighter].Spot)
                return Index;
        }
        return -1;
    }

    int32 CountAt(int32 Spot)
    {
        int32 Count = 0;
        for (FTFMGEFighter& Fighter : State().Fighters)
        {
            if (Fighter.Spot == Spot)
                Count++;
        }
        return Count;
    }

    bool IsLive(int32 Fighter)
    {
        int32 Spot = State().Fighters[Fighter].Spot;
        return Spot >= 0 && State().Fights[Spot].Phase == 1 && Gameplay::GetTimeSeconds() >= State().Fights[Spot].LiveAt;
    }

    void Say(int32 Fighter, const FString&in Text, float64 Seconds)
    {
        AController To = Fighter < 0 ? nullptr : State().Fighters[Fighter].Controller.Get();
        if (Cast<APlayerController>(To) == nullptr)
            return;
        FDiscoveryClientAnnouncement Message;
        Message.Message = FText::AsCultureInvariant(Text);
        Message.UIDuration = Seconds;
        Message.Type = EAnnouncementType::Important;
        DiscoveryGameModeAnnouncement::AnnounceToPlayer(Message, To);
    }

    // ---- Class, gun, specialization and gadgets ----

    bool IsAllowedGun(const UDiscoveryItemCardDataAsset Card, const UDiscoveryItemDataAsset Item)
    {
        if (Item.ItemType != EDiscoveryItemType::Weapon || Item.ItemCategory != EDiscoveryItemCategory::RangedWeapon)
            return false;
        if (Card.ItemCardVisibility != EItemCardVisibility::FrontendAndIngame)
            return false;
        // Counted as ranged weapons by the game, but not guns.
        FString Name = Card.GetName().ToString();
        if (Name.Contains("ThrowingKnives") || Name.Contains("Bow_01") || Name.Contains("Crossbow"))
            return false;
        // The same ones that TFDuels leaves out: shotguns, the MGL32, the minigun and the
        // flamethrower. The lightning gun belongs to TFDuels.
        return !Name.Contains("Shotgun") && !Name.Contains("Launcher_03") && !Name.Contains("Minigun") && !Name.Contains("Flamethrower") && !Name.Contains("LightningGun");
    }

    bool IsOneOf(const FString&in Names, const UDiscoveryItemCardDataAsset Card)
    {
        return (" " + Names + " ").Contains(" " + Card.GetName().ToString().Replace("DA_ItemCard_", "") + " ");
    }

    // Left out: the healing beam and thermal vision do nothing for one player, the dematerializer
    // opens walls, and the turret and the goo gun leave things behind for the next round.
    bool IsAllowedSpec(const UDiscoveryItemCardDataAsset Card, const UDiscoveryItemDataAsset Item)
    {
        return Item.ItemType == EDiscoveryItemType::Skill && IsOneOf("EvasiveDash GrappleHook Invisibility Shockwave ChargeAndSlam DirectionalShield Melee_Harpoon", Card);
    }

    // Left out: what opens walls or leads through them, and what only helps teammates.
    bool IsAllowedGadget(const UDiscoveryItemCardDataAsset Card, const UDiscoveryItemDataAsset Item)
    {
        return Item.ItemType == EDiscoveryItemType::Gadget && Card.ItemCardVisibility == EItemCardVisibility::FrontendAndIngame
            && !IsOneOf("Gadget_DrillBreach_01 TacticalBreach Gadget_LinkedPortals Gadget_ObjectTransmuter Defibrillator SMG_Friendly_01", Card);
    }

    // Kind: 0 = guns, 1 = specializations, 2 = gadgets.
    TArray<UDiscoveryItemCardDataAsset> CardsFor(EArchetypeSize Size, int32 Kind)
    {
        TArray<UDiscoveryItemCardDataAsset> Cards;
        for (UDiscoveryItemCardDataAsset Card : ItemSubsystem::Get().GetAllItemCards())
        {
            UDiscoveryItemDataAsset Item = Card != nullptr ? Card.GetItem() : nullptr;
            if (Item == nullptr || !Item.GetUsableByArchetypes().Contains(Size))
                continue;
            if (Kind == 0 ? IsAllowedGun(Card, Item) : (Kind == 1 ? IsAllowedSpec(Card, Item) : IsAllowedGadget(Card, Item)))
                Cards.Add(Card);
        }
        return Cards;
    }

    FTFMGEGear RandomGear()
    {
        FTFMGEGear Gear;
        int32 Roll = FMath::RandRange(0, 2);
        Gear.Size = Roll == 0 ? EArchetypeSize::Light : (Roll == 1 ? EArchetypeSize::Medium : EArchetypeSize::Heavy);
        TArray<UDiscoveryItemCardDataAsset> Guns = CardsFor(Gear.Size, 0);
        if (Guns.Num() > 0)
            Gear.Gun = Guns[FMath::RandRange(0, Guns.Num() - 1)];
        TArray<UDiscoveryItemCardDataAsset> Specs;
        if (RD_ModSettings::GetBool("specs", true))
            Specs = CardsFor(Gear.Size, 1);
        if (Specs.Num() > 0)
            Gear.Spec = Specs[FMath::RandRange(0, Specs.Num() - 1)];
        // Off unless the server's settings say otherwise.
        TArray<UDiscoveryItemCardDataAsset> Gadgets;
        if (RD_ModSettings::GetBool("gadgets", false))
            Gadgets = CardsFor(Gear.Size, 2);
        while (Gadgets.Num() > 0 && Gear.Gadgets.Num() < 3)
        {
            int32 Pick = FMath::RandRange(0, Gadgets.Num() - 1);
            Gear.Gadgets.Add(Gadgets[Pick]);
            Gadgets.RemoveAt(Pick);
        }
        return Gear;
    }

    FString NameOf(UDiscoveryItemCardDataAsset Card)
    {
        if (Card == nullptr)
            return "";
        UInventoryItemMetaData Info = UIMetaDataHelper::GetInventoryItemMetaData(Card.PersistenceDataAsset);
        if (Info != nullptr && !Info.ItemName.IsEmpty())
            return Info.ItemName.ToString();
        return Card.GetName().ToString().Replace("DA_ItemCard_", "");
    }

    void Equip(AController Controller, const FTFMGEGear&in Gear)
    {
        ADiscoveryPlayerState Player = PlayerOf(Controller);
        if (Player == nullptr)
            return;
        FContestantPack Pack = Player.GetSelectedContestantPack();
        if (!Pack.IsPopulated())
            Pack = ContestantPackUtils::CreateEmptyContestantPack(Gear.Size);
        Pack.SetArchetype(ContestantPackUtils::GetArchetypeAsset(Gear.Size));
        Pack.Deck = ContestantPackUtils::CreateEmptyDeck();
        int32 Gadget = 0;
        for (FDeckSlot& Slot : Pack.Deck.LoadoutSlots)
        {
            if (Slot.SlotItemTypes.Contains(EDiscoveryItemType::Weapon))
                Slot.ItemCard = Gear.Gun.Get();
            else if (Slot.SlotItemTypes.Contains(EDiscoveryItemType::Skill))
                Slot.ItemCard = Gear.Spec.Get();
            else if (Slot.SlotItemTypes.Contains(EDiscoveryItemType::Gadget) && Gadget < Gear.Gadgets.Num())
            {
                Slot.ItemCard = Gear.Gadgets[Gadget].Get();
                Gadget++;
            }
        }
        Player.PlayerPackSelectionComponent.SetPlayerPackSelectionMode_Server(EContestantPackSelectionMode::None);
        Player.SetContestantPack_Server(Pack, false, true);
    }

    // ---- Bodies ----

    // Alive and still inside the spot.
    ADiscoveryCharacter BodyOf(int32 Fighter)
    {
        AController Controller = State().Fighters[Fighter].Controller.Get();
        ADiscoveryCharacter Body = Controller == nullptr ? nullptr : Cast<ADiscoveryCharacter>(Controller.GetControlledPawn());
        if (Body == nullptr || !Health::IsAlive(Body))
            return nullptr;
        FTFMGESpot& Spot = State().Spots[State().Fighters[Fighter].Spot];
        FVector Place = Body.GetActorLocation();
        const float64 Room = 250.0;
        if (Place.X < Spot.Low.X - Room || Place.X > Spot.High.X + Room || Place.Y < Spot.Low.Y - Room || Place.Y > Spot.High.Y + Room || Place.Z < Spot.Low.Z - Room || Place.Z > Spot.High.Z + Room)
            return nullptr;
        return Body;
    }

    void Spawn(int32 Index)
    {
        FTFMGEFighter& Fighter = State().Fighters[Index];
        AController Controller = Fighter.Controller.Get();
        AAmortizedRespawnSystem Respawns = DiscoveryGAF::GetInstance().GetAmortizedRespawnSystem();
        if (Controller == nullptr || Respawns == nullptr || Fighter.Spot < 0 || Respawns.HasRequestForPlayer(Controller))
            return;
        FTFMGEFight& Fight = State().Fights[Fighter.Spot];
        FTFMGESpot& Spot = State().Spots[Fighter.Spot];
        Equip(Controller, Fight.Gear);
        APawn Old = Controller.GetControlledPawn();
        if (Old != nullptr)
        {
            DiscoveryPawnManager::DeactivatePawn(Controller, Old);
            Controller.UnPossess();
        }
        // They change ends every round.
        bool bFirst = (Fighter.Side + Fight.Round) % 2 == 0;
        FVector Place = (bFirst ? Spot.StartA : Spot.StartB) + FVector(0.0, 0.0, 110.0);
        Respawns.RestartPlayerAtTransform(Controller, FTransform(FRotator(0.0, bFirst ? Spot.FacingA : Spot.FacingB, 0.0), Place));
        Fighter.bNeedsSpawn = false;
        Fighter.bAppeared = false;
    }

    // ---- Who is where ----

    // A spot nobody is at. Not = one that does not count, or -1.
    int32 FreeSpot(int32 Not)
    {
        TArray<int32> Free;
        for (int32 Spot = 0; Spot < TFMGESpots::Count; Spot++)
        {
            if (Spot != Not && CountAt(Spot) == 0)
                Free.Add(Spot);
        }
        return Free.Num() == 0 ? -1 : Free[FMath::RandRange(0, Free.Num() - 1)];
    }

    void Put(int32 Index, int32 Spot)
    {
        FTFMGEFighter& Fighter = State().Fighters[Index];
        Fighter.Spot = Spot;
        Fighter.Side = 0;
        int32 Other = OpponentOf(Index);
        if (Other >= 0)
            Fighter.Side = 1 - State().Fighters[Other].Side;
        Fighter.bNeedsSpawn = true;
        Fighter.bAppeared = false;
        Fighter.AloneSince = Gameplay::GetTimeSeconds();
    }

    void Mend(int32 Spot)
    {
        TFMGEGlass::Mend(Spot);
        State().Mended[Spot]++;
    }

    // Everybody at this spot starts from nothing.
    void Reset(int32 Spot)
    {
        Mend(Spot);
        FTFMGEFight Fresh;
        Fresh.Gear = RandomGear();
        State().Fights[Spot] = Fresh;
        for (FTFMGEFighter& Fighter : State().Fighters)
        {
            if (Fighter.Spot != Spot)
                continue;
            Fighter.Score = 0;
            Fighter.bNeedsSpawn = true;
            Fighter.AloneSince = Gameplay::GetTimeSeconds();
        }
    }

    // Takes a player, and with them their opponent, to another free spot. Their rounds stay.
    void Travel(int32 Index, int32 To)
    {
        int32 From = State().Fighters[Index].Spot;
        int32 Other = OpponentOf(Index);
        FTFMGEFight Fight = State().Fights[From];
        Fight.Phase = 0;
        Fight.Gear = RandomGear();
        State().Fights[To] = Fight;
        State().Fighters[Index].Spot = To;
        State().Fighters[Index].bNeedsSpawn = true;
        if (Other >= 0)
        {
            State().Fighters[Other].Spot = To;
            State().Fighters[Other].bNeedsSpawn = true;
        }
        State().Fights[From] = FTFMGEFight();
        Mend(To);
    }

    void Move(AController From, int32 Way)
    {
        int32 Index = IndexOf(From);
        if (Index < 0 || State().Fighters[Index].Spot < 0 || State().Fights[State().Fighters[Index].Spot].bMatchOver)
            return;
        int32 Spot = State().Fighters[Index].Spot;
        for (int32 Step = 1; Step < TFMGESpots::Count; Step++)
        {
            int32 To = (Spot + Way * Step + TFMGESpots::Count * 2) % TFMGESpots::Count;
            if (CountAt(To) > 0)
                continue;
            Travel(Index, To);
            return;
        }
    }

    void UpdatePlayers(ADiscoveryGameState GameState)
    {
        UTFMGECoreState Now = State();
        TArray<AController> Present;
        for (AController Controller : GameState.Players)
        {
            ADiscoveryPlayerState Player = PlayerOf(Controller);
            if (Player == nullptr || Player.Squad == nullptr || Player.Squad.ParticipationType != ESquadParticipationType::Playing || !IsReady(Controller))
                continue;
            AAIBotController Bot = Cast<AAIBotController>(Controller);
            if (Bot == nullptr || (Bot.StateModel != nullptr && !Bot.StateModel.bDestroyRequestExecuted))
                Present.Add(Controller);
        }
        for (int32 Index = Now.Fighters.Num() - 1; Index >= 0; Index--)
        {
            AController Controller = Now.Fighters[Index].Controller.Get();
            if (Controller != nullptr && Present.Contains(Controller))
                continue;
            int32 Spot = Now.Fighters[Index].Spot;
            if (Now.Fighters[Index].Link.Get() != nullptr)
                Now.Fighters[Index].Link.Get().DestroyActor();
            Now.Fighters.RemoveAt(Index);
            if (Spot < 0)
                continue;
            Reset(Spot);
            for (int32 Left = 0; Left < Now.Fighters.Num(); Left++)
            {
                if (Now.Fighters[Left].Spot == Spot)
                    Say(Left, "OPPONENT LEFT", 2.0);
            }
        }
        for (AController Controller : Present)
        {
            if (IndexOf(Controller) >= 0)
                continue;
            FTFMGEFighter Fighter;
            Fighter.Controller = Controller;
            Now.Fighters.Add(Fighter);
        }
    }

    // Whoever has waited longest without an opponent, or -1.
    int32 Lonely(int32 Not)
    {
        int32 Found = -1;
        for (int32 Index = 0; Index < State().Fighters.Num(); Index++)
        {
            FTFMGEFighter& Fighter = State().Fighters[Index];
            if (Index == Not || Fighter.Spot < 0 || CountAt(Fighter.Spot) != 1)
                continue;
            if (Found < 0 || Fighter.AloneSince < State().Fighters[Found].AloneSince)
                Found = Index;
        }
        return Found;
    }

    // Brings together everybody who has no opponent.
    void Match()
    {
        UTFMGECoreState Now = State();
        for (int32 Index = 0; Index < Now.Fighters.Num(); Index++)
        {
            int32 Spot = Now.Fighters[Index].Spot;
            if (Spot >= 0 && CountAt(Spot) != 1)
                continue;
            int32 Other = Lonely(Index);
            if (Other < 0)
            {
                if (Spot >= 0)
                    continue;
                int32 Free = FreeSpot(-1);
                if (Free < 0)
                    continue;
                Put(Index, Free);
                Reset(Free);
                continue;
            }
            // Whoever came later goes to the other.
            if (Spot >= 0 && Now.Fighters[Index].AloneSince < Now.Fighters[Other].AloneSince)
                continue;
            int32 To = Now.Fighters[Other].Spot;
            Put(Index, To);
            Reset(To);
            if (Spot >= 0)
                Now.Fights[Spot] = FTFMGEFight();
        }
    }

    // ---- Rounds ----

    float64 HealthShare(int32 Fighter)
    {
        UHealthComponent Health = UHealthComponent::Get(State().Fighters[Fighter].Controller.Get().GetControlledPawn(), NAME_None);
        return Health == nullptr ? 0.0 : float64(Health.GetHealth()) / FMath::Max(1.0, float64(Health.GetMaxHealth()));
    }

    void StartRound(int32 Spot, int32 A, int32 B)
    {
        FTFMGEFight& Fight = State().Fights[Spot];
        Fight.Phase = 1;
        Fight.Round++;
        Fight.LiveAt = Gameplay::GetTimeSeconds() + CountdownSeconds;
        Fight.Gear = RandomGear();
        State().Fighters[A].bNeedsSpawn = true;
        State().Fighters[B].bNeedsSpawn = true;
    }

    void Decide(int32 Spot, int32 Winner, int32 Loser)
    {
        FTFMGEFight& Fight = State().Fights[Spot];
        State().Fighters[Winner].Score++;
        Fight.Phase = 2;
        Fight.bMatchOver = State().Fighters[Winner].Score >= FMath::Clamp(RD_ModSettings::GetInt("wins", 5), 1, 20);
        Fight.PauseUntil = Gameplay::GetTimeSeconds() + (Fight.bMatchOver ? MatchPauseSeconds : PauseSeconds);
        Say(Winner, Fight.bMatchOver ? "YOU WON THE MATCH" : "YOU WON", Fight.bMatchOver ? 3.0 : 1.5);
        Say(Loser, Fight.bMatchOver ? "YOU LOST THE MATCH" : "YOU LOST", Fight.bMatchOver ? 3.0 : 1.5);
    }

    // The winner stays in. If somebody is waiting, the loser makes room for them.
    void FinishMatch(int32 Spot, int32 A, int32 B)
    {
        UTFMGECoreState Now = State();
        int32 Winner = Now.Fighters[A].Score >= Now.Fighters[B].Score ? A : B;
        int32 Loser = Winner == A ? B : A;
        int32 Next = Lonely(-1);
        if (Next >= 0)
        {
            int32 Their = Now.Fighters[Next].Spot;
            Put(Loser, Their);
            Put(Next, Spot);
            Reset(Their);
            Reset(Spot);
            Now.Fighters[Next].Side = 1 - Now.Fighters[Winner].Side;
            return;
        }
        int32 To = FreeSpot(Spot);
        if (To >= 0)
            Travel(Winner, To);
        Reset(To >= 0 ? To : Spot);
    }

    void UpdateSpot(int32 Spot)
    {
        FTFMGEFight& Fight = State().Fights[Spot];
        int32 A = -1;
        int32 B = -1;
        for (int32 Index = 0; Index < State().Fighters.Num(); Index++)
        {
            if (State().Fighters[Index].Spot != Spot)
                continue;
            if (A < 0)
                A = Index;
            else
                B = Index;
        }
        if (A < 0)
            return;
        AAmortizedRespawnSystem Respawns = DiscoveryGAF::GetInstance().GetAmortizedRespawnSystem();
        float64 Now = Gameplay::GetTimeSeconds();
        bool bDownA = IsDown(A, Respawns);
        bool bDownB = B >= 0 && IsDown(B, Respawns);
        if (B < 0)
        {
            Fight.Phase = 0;
            if (bDownA)
                State().Fighters[A].bNeedsSpawn = true;
        }
        else if (Fight.Phase == 0)
            StartRound(Spot, A, B);
        else if (Fight.Phase == 1)
        {
            bool bLive = Now >= Fight.LiveAt;
            bool bSeen = State().Fighters[A].bAppeared && State().Fighters[B].bAppeared;
            if ((bDownA || bDownB) && bLive && bSeen)
            {
                // Both in the same moment: nobody gets the round.
                if (bDownA && bDownB)
                    StartRound(Spot, A, B);
                else
                    Decide(Spot, bDownA ? B : A, bDownA ? A : B);
            }
            else if (bDownA || bDownB)
            {
                State().Fighters[A].bNeedsSpawn = State().Fighters[A].bNeedsSpawn || bDownA;
                State().Fighters[B].bNeedsSpawn = State().Fighters[B].bNeedsSpawn || bDownB;
            }
            else if (bSeen && Now >= Fight.LiveAt + RoundSeconds)
            {
                bool bFirst = HealthShare(A) >= HealthShare(B);
                Decide(Spot, bFirst ? A : B, bFirst ? B : A);
            }
        }
        else if (Now >= Fight.PauseUntil)
        {
            if (Fight.bMatchOver)
                FinishMatch(Spot, A, B);
            else
                StartRound(Spot, A, B);
        }
    }

    bool IsDown(int32 Fighter, AAmortizedRespawnSystem Respawns)
    {
        if (State().Fighters[Fighter].bNeedsSpawn || Respawns == nullptr || Respawns.HasRequestForPlayer(State().Fighters[Fighter].Controller.Get()))
            return false;
        if (BodyOf(Fighter) == nullptr)
            return true;
        State().Fighters[Fighter].bAppeared = true;
        return false;
    }

    // ---- What the player sees ----

    void AddCell(FString&inout Text, int32 Value)
    {
        Text += "\t";
        Text.Append(Value);
    }

    void UpdateLink(int32 Index)
    {
        FTFMGEFighter& Fighter = State().Fighters[Index];
        APlayerController Player = Cast<APlayerController>(Fighter.Controller.Get());
        if (Player == nullptr || Fighter.Spot < 0)
            return;
        ATFMGELink Link = Fighter.Link.Get();
        if (Link == nullptr)
        {
            Link = SpawnActor(ATFMGELink, FVector::ZeroVector, FRotator::ZeroRotator, NAME_None, false, Cast<ULevel>(nullptr), Player, Cast<APawn>(nullptr));
            if (Link == nullptr)
                return;
            Link.SetOwner(Player);
            Fighter.Link = Link;
        }
        int32 Other = OpponentOf(Index);
        FString Rival = Other < 0 ? FString("-") : PlayerOf(State().Fighters[Other].Controller.Get()).GetPlayerName().Replace("\t", " ");
        if (Rival.IsEmpty())
            Rival = "?";
        FString Rows = State().Spots[Fighter.Spot].Name + "\t" + Rival;
        AddCell(Rows, Fighter.Score);
        AddCell(Rows, Other < 0 ? 0 : State().Fighters[Other].Score);
        AddCell(Rows, FMath::Clamp(RD_ModSettings::GetInt("wins", 5), 1, 20));
        Rows += "\t" + NameOf(State().Fights[Fighter.Spot].Gear.Gun.Get());
        AddCell(Rows, Other < 0 ? 0 : 1);
        AddCell(Rows, Fighter.Spot);
        AddCell(Rows, State().Mended[Fighter.Spot]);
        AddCell(Rows, Other < 0 ? 0 : State().Fighters[Other].Device);
        if (Link.Rows == Rows)
            return;
        Link.Rows = Rows;
        Link.ForceNetUpdate();
    }

    void Update(ADiscoveryGameState GameState)
    {
        UTFMGECoreState Now = State();
        FString WorldName = GameState.GetWorld().GetPathName() + GameState.GetName().ToString();
        if (Now.WorldName != WorldName)
        {
            Now.WorldName = WorldName;
            Now.Fighters.Empty();
            Now.Spots = TFMGESpots::List();
            Now.Fights.Empty();
            Now.Fights.SetNum(TFMGESpots::Count);
            Now.Mended.Empty();
            Now.Mended.SetNum(TFMGESpots::Count);
        }
        UpdatePlayers(GameState);
        Match();
        for (int32 Spot = 0; Spot < TFMGESpots::Count; Spot++)
            UpdateSpot(Spot);
        for (int32 Index = 0; Index < Now.Fighters.Num(); Index++)
        {
            if (Now.Fighters[Index].bNeedsSpawn)
                Spawn(Index);
            UpdateLink(Index);
        }
    }

    // Replaces the Development mode's own loop.
    //@HookPrefix(UDevelopmentGameplayState::Tick)
    bool BeforeGameplayTick(ADiscoveryGameState ___GameState, ADiscoveryGameMode ___GameMode)
    {
        if (___GameState == nullptr || !IsHere(___GameState.GetWorld()))
            return true;
        if (___GameMode != nullptr && ___GameMode.GameModeSettings != nullptr)
        {
            // They would hold up the respawn, and send late players to the loadout screen.
            ___GameMode.GameModeSettings.bUseKillcam = false;
            ___GameMode.GameModeSettings.bEnableRespawnStatues = false;
            ___GameMode.GameModeSettings.bExecuteBackfillFlowIfGameIsInProgress = false;
        }
        Update(___GameState);
        return false;
    }

    //@HookPrefix(UDevelopmentGameplayState::HandleKillCamEnded)
    bool BeforeKillCamEnded(ADiscoveryGameState ___GameState)
    {
        return ___GameState == nullptr || !IsHere(___GameState.GetWorld());
    }

    // The mod chooses the loadouts, so never let the game open its loadout screen.
    //@HookPrefix(UPlayerContestantPackSelectionComponent::SetPlayerPackSelectionMode_Server)
    bool BeforeSetPackSelectionMode(UPlayerContestantPackSelectionComponent __instance, const EContestantPackSelectionMode InMode)
    {
        return InMode == EContestantPackSelectionMode::None || !IsHere(__instance.GetWorld());
    }

    // ---- Damage ----

    // Everything that was there from the start, not what players carry or put down.
    bool IsPartOfMap(const AActor Thing)
    {
        return Thing != nullptr && Cast<ADiscoveryCharacter>(Thing) == nullptr && Thing.GetOwner() == nullptr && Thing.GetInstigator() == nullptr;
    }

    // Players can only hurt themselves and their opponent, and only during a round. Furniture and
    // barrels cannot be hurt at all, so a spot stays the way it is.
    //@HookPrefix(UHealthComponent::ApplyDamage)
    bool BeforeApplyDamage(UHealthComponent __instance, FDiscoveryDamageTakenData&inout DamageTaken)
    {
        AActor Owner = __instance.GetOwner();
        if (Owner == nullptr || !IsHere(Owner.GetWorld()))
            return true;
        ADiscoveryCharacter Victim = Cast<ADiscoveryCharacter>(Owner);
        if (Victim == nullptr)
            return !IsPartOfMap(Owner);
        int32 V = IndexOf(Victim.GetController());
        int32 A = IndexOf(InstigatorUtilities::GetController(DamageTaken.InstigatorData));
        if (V < 0 || !IsLive(V))
            return false;
        return A < 0 || A == V || OpponentOf(V) == A;
    }

    // The game protects everybody for a few seconds after a spawn, longer than the countdown.
    //@HookPrefix(ADiscoveryGameMode::ApplySpawnInvulnerability)
    bool BeforeSpawnInvulnerability(ADiscoveryCharacter Character)
    {
        return Character == nullptr || !IsHere(Character.GetWorld());
    }

    // ---- Leaving and coming back, see TFDuels ----

    //@HookPrefix(ADiscoveryGameMode::OnLogout)
    void BeforeLogout(ADiscoveryGameMode __instance, AController Controller)
    {
        if (Controller == nullptr || !IsHere(__instance.GetWorld()) || __instance.GetWorld().IsTearingDown())
            return;
        ADiscoveryPlayerState Player = PlayerOf(Controller);
        APawn Body = Controller.GetControlledPawn();
        if (Body == nullptr && Player != nullptr)
            Body = Player.GetDiscoveryCharacter();
        if (Body == nullptr)
            return;
        if (Controller.GetControlledPawn() != nullptr)
            Controller.UnPossess();
        Body.DestroyActor();
    }

    // The game would hand that body back to a player who returns, who then never finishes loading.
    //@HookPrefix(UPawnManagerComponent::HandlePlayerConnection)
    void BeforeReconnect(UPawnManagerComponent __instance, AController Controller, TMap<APlayerState, FControllerPawnData>&inout ___PawnMappings)
    {
        if (Controller == nullptr || !IsHere(__instance.GetWorld()))
            return;
        APlayerState Player = Controller.GetPlayerState();
        if (Player == nullptr || !___PawnMappings.Contains(Player))
            return;
        bool bDeleted = false;
        for (TMapIterator<FGameplayTag, UManagedPawnComponent>& Entry : ___PawnMappings[Player].Pawns)
        {
            UManagedPawnComponent Managed = Entry.GetValue();
            if (!System::IsValid(Managed) || !System::IsValid(Managed.GetPawn()))
                bDeleted = true;
        }
        if (bDeleted)
            ___PawnMappings.Remove(Player);
    }
}
