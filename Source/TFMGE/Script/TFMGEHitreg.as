// Trust the shooter's view a little more when it disagrees with the server about a player hit.
// Only shots at players on this map are affected, and only on the server.

// Value types only: this is kept on the class default object.
class UTFMGEHitregState : UObject
{
    TArray<FString> Names;
    TArray<int32> Claimed;
    TArray<int32> Plausible;
    TArray<int32> Counted;
    TArray<int32> Rescued;
    TArray<float64> Ping;
    float64 NextReport = 0.0;
}

namespace TFMGEHitreg
{
    // How far apart the two views of a moving target may be (the game allows 50).
    const float64 TargetTolerance = 150.0;
    // Same for the shooter's own position (the game allows 150).
    const float64 ShooterTolerance = 250.0;
    // How far a hit may be from the server's own bullet path (the game allows 10).
    const float64 PathTolerance = 50.0;
    const float64 ReportSeconds = 10.0;

    bool IsHere(const AActor Actor)
    {
        return Actor != nullptr && TFMGECore::IsHere(Actor.GetWorld());
    }

    int32 RowOf(const ADiscoveryCharacter Shooter)
    {
        UTFMGEHitregState Report = UTFMGEHitregState.GetDefaultObject();
        ADiscoveryPlayerState Player = Shooter == nullptr ? nullptr : Cast<ADiscoveryPlayerState>(Shooter.GetPlayerState());
        if (Player == nullptr)
            return -1;
        int32 Row = Report.Names.FindIndex(Player.GetPlayerName());
        if (Row < 0)
        {
            Report.Names.Add(Player.GetPlayerName());
            Report.Claimed.Add(0);
            Report.Plausible.Add(0);
            Report.Counted.Add(0);
            Report.Rescued.Add(0);
            Report.Ping.Add(0.0);
            Row = Report.Names.Num() - 1;
        }
        Report.Ping[Row] = Shooter.GetPing_Server();
        return Row;
    }

    void Loosen()
    {
        UProjectileValidationTweakables Limits = ProjectileValidation::GetTweakables();
        if (Limits.MaxHitActorLocationTolerance == TargetTolerance)
            return;
        Limits.MaxHitActorLocationTolerance = TargetTolerance;
        Limits.MaxInstigatorLocationTolerance = ShooterTolerance;
        Limits.HitActorLocationHistorySearchStepsOlder = 5;
        Limits.HitActorLocationHistorySearchStepsNewer = 5;
        Log("[TFMGE] Forgiving hit checks are on.");
    }

    // Instant-hit guns: the game wants the claimed hit within 10 cm of the bullet path the server
    // worked out for itself. Recoil and spread can differ slightly between the two, so when the
    // miss is small, point the server's bullet at the hit. Every other check has passed by now.
    //@HookPostfix(ABallisticSystem::ValidateBallisticHitResult_Server)
    void AfterValidateHit(const FBallisticHitResult&inout Hit, const FBallisticServerHitResult&inout ServerHit, TMap<FBallisticProjectileHandle, FBallisticProjectile>&inout ___Projectiles, bool __result)
    {
        ADiscoveryCharacter Shooter = Cast<ADiscoveryCharacter>(ServerHit.ProjectileData.InstigatorData.GetInstigator());
        if (!__result || Cast<ADiscoveryCharacter>(Hit.HitActor) == nullptr || !IsHere(Shooter))
            return;
        int32 Row = RowOf(Shooter);
        if (Row >= 0)
            UTFMGEHitregState.GetDefaultObject().Plausible[Row]++;

        FVector Claimed = Hit.GetValidationActorLocation() + Hit.GetImpactLocationRelative();
        for (TMapIterator<FBallisticProjectileHandle, FBallisticProjectile>& Entry : ___Projectiles)
        {
            FBallisticProjectileData& Bullet = Entry.GetValue().ProjectileData;
            if (Entry.GetKey().HandleID != Hit.GetClientHandleID() || Bullet.InstigatorData.GetCauser() != Hit.Causer)
                continue;
            FVector PathEnd = Bullet.InitialOrigin + Bullet.InitialDirection * Bullet.ProjectileProperties.MaxTravelDistance;
            float64 Miss = FMath::ClosestPointOnLine(Bullet.InitialOrigin, PathEnd, Claimed).Distance(Claimed);
            if (Miss > ProjectileValidation::MAX_HIT_HISTORY_TOLERANCE && Miss <= PathTolerance)
            {
                Bullet.InitialDirection = (Claimed - Bullet.InitialOrigin).GetSafeNormal();
                if (Row >= 0)
                    UTFMGEHitregState.GetDefaultObject().Rescued[Row]++;
            }
            return;
        }
    }

    // Guns with real projectiles also need the hit to be near the server's own bullet path.
    //@HookPostfix(ProjectileValidation::ValidateHitRequest_Server)
    void AfterValidatePath(const FHitValidationRequest&inout Request, const FBallisticMovementProjectileHistory&inout ProjectileHistory, EProjectileValidationResult&inout __result)
    {
        if (__result != EProjectileValidationResult::FailButAllowRetry && __result != EProjectileValidationResult::NotRequired)
            return;
        if (Cast<ADiscoveryCharacter>(Request.ClientClaimedHitActor) == nullptr || !IsHere(Request.ClientClaimedHitActor) || !ProjectileHistory.HasHistory())
            return;
        if (ProjectileHistory.GetDistanceToClosestPoint(Request.ClientClaimedHitActor_HitLocation) <= PathTolerance)
            __result = EProjectileValidationResult::Success;
    }

    // ---- Tally for the server log ----

    //@HookPostfix(ABallisticSystem::QueueHitsWithClientTimestamp_Server)
    void AfterQueueHits(const FBallisticHitResultsParam&inout Hits, ADiscoveryCharacter InstigatingCharacter)
    {
        if (!IsHere(InstigatingCharacter))
            return;
        int32 Row = RowOf(InstigatingCharacter);
        if (Row < 0)
            return;
        for (const FBallisticHitResult& Hit : Hits.BallisticHitResults)
        {
            if (Cast<ADiscoveryCharacter>(Hit.HitActor) != nullptr)
                UTFMGEHitregState.GetDefaultObject().Claimed[Row]++;
        }
    }

    //@HookPrefix(ABallisticSystem::HitBehaviour_Server)
    void BeforeHitBehaviour(const FBallisticServerHitResult&inout ServerHit)
    {
        ADiscoveryCharacter Shooter = Cast<ADiscoveryCharacter>(ServerHit.ProjectileData.InstigatorData.GetInstigator());
        if (Cast<ADiscoveryCharacter>(ServerHit.HitResult.GetActor()) == nullptr || !IsHere(Shooter))
            return;
        int32 Row = RowOf(Shooter);
        if (Row >= 0)
            UTFMGEHitregState.GetDefaultObject().Counted[Row]++;
    }

    //@HookPostfix(UDevelopmentGameplayState::Tick)
    void AfterGameplayTick(ADiscoveryGameState ___GameState)
    {
        UTFMGEHitregState Report = UTFMGEHitregState.GetDefaultObject();
        float64 Now = Gameplay::GetTimeSeconds();
        if (!System::IsServer() || !IsHere(___GameState))
            return;
        Loosen();
        if ((Now < Report.NextReport && Report.NextReport - Now <= ReportSeconds))
            return;
        Report.NextReport = Now + ReportSeconds;
        for (int32 Row = 0; Row < Report.Names.Num(); Row++)
        {
            if (Report.Claimed[Row] == 0)
                continue;
            FString Line = "[TFMGE] Hits by " + Report.Names[Row] + ": seen on their screen ";
            Line.Append(Report.Claimed[Row]);
            Line += ", target close enough ";
            Line.Append(Report.Plausible[Row]);
            Line += ", counted ";
            Line.Append(Report.Counted[Row]);
            Line += ", saved by the wider bullet path ";
            Line.Append(Report.Rescued[Row]);
            Line += ", ping ";
            Line.Append(int32(Report.Ping[Row] * 1000.0));
            Log(Line);
        }
        Report.Names.Empty();
        Report.Claimed.Empty();
        Report.Plausible.Empty();
        Report.Counted.Empty();
        Report.Rescued.Empty();
        Report.Ping.Empty();
    }
}
