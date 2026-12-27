// What the game itself has to do differently in this mode.
namespace TFMGEMode
{
    // The Development mode sets up squads before it hands its settings to the game state, and
    // always fills them with placeholder squads. A hosted server gets its real ones from the match
    // settings.
    //@HookPrefix(UDiscoverySquadsInitializerComponent::InitializeDummyValues)
    bool BeforeInitializeDummyValues(UDiscoverySquadsInitializerComponent __instance, bool&inout __result)
    {
        ADiscoveryGameModeDevelopment Mode = Cast<ADiscoveryGameModeDevelopment>(__instance.GetOwner());
        ADiscoveryGameState State = DiscoveryGameState::GetGameState();
        if (Mode == nullptr || State == nullptr)
            return true;
        if (State.GameModeSettings == nullptr)
            State.SetGameModeSettings_Server(Mode.GameModeSettings);
        if (!System::IsDedicatedServer())
            return true;
        Log("[TFMGE] Using the server's squads.");
        __result = false;
        return false;
    }

    // An empty server would end the match, and whoever joins after that never gets a character.
    //@HookPrefix(UAllPlayersHaveAbandonedMatchTransition::CanEnter)
    bool BeforeAllPlayersHaveAbandonedMatch(ADiscoveryGameState ___GameState, bool&inout __result)
    {
        if (___GameState == nullptr || !TFMGECore::IsHere(___GameState.GetWorld()))
            return true;
        __result = false;
        return false;
    }

    // ---- Nothing of the map but some glass (TFMGEGlass.as) can be broken: no holes to the floor below ----

    bool IsFixed(const UDiscoveryStaticMeshComponent Part)
    {
        return TFMGECore::IsHere(Part.GetWorld()) && TFMGECore::IsPartOfMap(Part.GetOwner()) && !TFMGEGlass::CanBreak(Part);
    }

    //@HookPrefix(UDiscoveryStaticMeshComponent::CanTakeDamage)
    bool BeforeCanTakeDamage(const UDiscoveryStaticMeshComponent __instance, bool&inout __result)
    {
        if (!IsFixed(__instance))
            return true;
        __result = false;
        return false;
    }

    //@HookPrefix(UDiscoveryStaticMeshComponent::CanTakeRadialDamage)
    bool BeforeCanTakeRadialDamage(const UDiscoveryStaticMeshComponent __instance, bool&inout __result)
    {
        if (!IsFixed(__instance))
            return true;
        __result = false;
        return false;
    }

    //@HookPrefix(UDiscoveryStaticMeshComponent::ApplyDamage_Server)
    bool BeforeMapDamage(UDiscoveryStaticMeshComponent __instance)
    {
        return !IsFixed(__instance);
    }

    //@HookPrefix(UDiscoveryStaticMeshComponent::ApplyDamage_Client)
    bool BeforeMapDamageClient(UDiscoveryStaticMeshComponent __instance)
    {
        return !IsFixed(__instance);
    }

    // Walls, floors, windows and stairs of the buildings take their damage another way.
    //@HookPrefix(DiscoveryDamageExecutionHelpers::ApplyFracturedMeshPointDamage)
    bool BeforeBuildingShot(UEmbarkFracturedDestructibleMeshComponent FracturedDestructibleMeshComponent)
    {
        return FracturedDestructibleMeshComponent == nullptr || !TFMGECore::IsHere(FracturedDestructibleMeshComponent.GetWorld());
    }

    //@HookPrefix(DiscoveryDamageExecutionHelpers::ApplyFracturedMeshRadialDamage)
    bool BeforeBuildingBlast(AActor TargetOwner, bool&inout __result)
    {
        if (TargetOwner == nullptr || !TFMGECore::IsHere(TargetOwner.GetWorld()))
            return true;
        __result = false;
        return false;
    }

    // Blasts also loosen what holds a building together.
    //@HookPrefix(DiscoveryConnectionDamage::ApplyRadialConnectionDamageImmediate_Server)
    bool BeforeBuildingLoosened()
    {
        ADiscoveryGameState State = DiscoveryGameState::GetGameState();
        return State == nullptr || !TFMGECore::IsHere(State.GetWorld());
    }

    // ---- Nobody leaves a floor by ladder or zipline ----

    //@HookPrefix(ULadderMovementComponent::CanClimbLadder_Server)
    bool BeforeCanClimbLadder(const ULadderMovementComponent __instance, bool&inout __result)
    {
        if (!TFMGECore::IsHere(__instance.GetWorld()))
            return true;
        __result = false;
        return false;
    }

    //@HookPrefix(ULadderMovementComponent::BeginAttaching_Server)
    bool BeforeClimbLadder(ULadderMovementComponent __instance)
    {
        return !TFMGECore::IsHere(__instance.GetWorld());
    }

    //@HookPrefix(AZiplineSystem::QueueAttachPassenger)
    bool BeforeRideZipline(AZiplineSystem __instance)
    {
        return !TFMGECore::IsHere(__instance.GetWorld());
    }

    bool IsWayOut(const UDiscoveryInteractorComponent Player, const FDiscoveryInteractionContext&in Interaction)
    {
        if (Player == nullptr || !TFMGECore::IsHere(Player.GetWorld()) || !System::IsValid(Interaction.Interactable))
            return false;
        AActor Thing = Interaction.Interactable.GetOwner();
        return Cast<AZiplineActor>(Thing) != nullptr || Cast<ADestructibleLadder>(Thing) != nullptr || Cast<ADestructibleLadderSegment>(Thing) != nullptr;
    }

    //@HookPrefix(UDiscoveryInteractorComponent::CanInteractWithTarget)
    bool BeforeCanInteract(const UDiscoveryInteractorComponent __instance, const FDiscoveryInteractionContext&inout Interaction, bool&inout __result)
    {
        if (!IsWayOut(__instance, Interaction))
            return true;
        __result = false;
        return false;
    }

    //@HookPrefix(UDiscoveryInteractorComponent::CanHoverWithTarget)
    bool BeforeCanHover(const UDiscoveryInteractorComponent __instance, const FDiscoveryInteractionContext&inout Interaction, bool&inout __result)
    {
        if (!IsWayOut(__instance, Interaction))
            return true;
        __result = false;
        return false;
    }

    // ---- No blinding effects when a player spawns ----

    //@HookPrefix(AClientLevelFadeGlobalActor::Play)
    bool BeforeFade(AClientLevelFadeGlobalActor __instance)
    {
        return !TFMGECore::IsHere(__instance.GetWorld());
    }

    //@HookPrefix(UAnimNotifyIntroFX::Notify)
    bool BeforeShatter(USkeletalMeshComponent MeshComp, bool&inout __result)
    {
        if (MeshComp == nullptr || !TFMGECore::IsHere(MeshComp.GetWorld()))
            return true;
        __result = true;
        return false;
    }

    //@HookPrefix(UDiscoverySpawnEffectDissolveComponent::PlayEffect_Client)
    void BeforeDissolve(UDiscoverySpawnEffectDissolveComponent __instance)
    {
        if (TFMGECore::IsHere(__instance.GetWorld()) && Cast<ADiscoveryCharacter>(__instance.GetOwner()) != nullptr)
            __instance.bIsSpawnEffectEnabled = false;
    }

    // ---- The game's own scores say nothing here ----

    //@HookPrefix(UDiscoveryGameplayLoopScreen::OnShowScoreOverlay)
    bool BeforeShowScores(UDiscoveryGameplayLoopScreen __instance)
    {
        return !TFMGECore::IsHere(__instance.GetWorld());
    }

    void HideTeamList(UDiscoveryGameplayLoopScreen Screen, URetainerBox Clock)
    {
        if (!TFMGECore::IsHere(Screen.GetWorld()))
            return;
        if (Screen.Scoreboard != nullptr)
            Screen.Scoreboard.SetVisibility(ESlateVisibility::Collapsed);
        if (Screen.RetainerBoxScoreboard != nullptr)
            Screen.RetainerBoxScoreboard.SetVisibility(ESlateVisibility::Collapsed);
        // The match clock and the compass: a duel has its own rounds, on one small floor.
        if (Clock != nullptr)
            Clock.SetVisibility(ESlateVisibility::Collapsed);
        if (Screen.CountdownTimerContainer != nullptr)
            Screen.CountdownTimerContainer.SetVisibility(ESlateVisibility::Collapsed);
        if (Screen.GameMode != nullptr)
            Screen.GameMode.SetVisibility(ESlateVisibility::Collapsed);
        if (Screen.RetainerBoxGameMode != nullptr)
            Screen.RetainerBoxGameMode.SetVisibility(ESlateVisibility::Collapsed);
        if (Screen.Compass != nullptr)
            Screen.Compass.SetVisibility(ESlateVisibility::Collapsed);
        if (Screen.RetainerBoxCompass != nullptr)
            Screen.RetainerBoxCompass.SetVisibility(ESlateVisibility::Collapsed);
    }

    //@HookPostfix(UDiscoveryGameplayLoopScreen::UpdateScoreboard)
    void AfterUpdateScoreboard(UDiscoveryGameplayLoopScreen __instance, URetainerBox ___RetainerBoxRoundInfo)
    {
        HideTeamList(__instance, ___RetainerBoxRoundInfo);
    }

    //@HookPostfix(UDiscoveryGameplayLoopScreen::ApplyHUDVisibility)
    void AfterApplyHUDVisibility(UDiscoveryGameplayLoopScreen __instance, URetainerBox ___RetainerBoxRoundInfo)
    {
        HideTeamList(__instance, ___RetainerBoxRoundInfo);
    }
}
