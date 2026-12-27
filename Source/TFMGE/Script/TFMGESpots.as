// The fighting spots, all on SYS$HORIZON. A spot is two or three rooms on one floor. See-through walls
// close off every way out: doors, windows, stairs and drops (TFMGEWalls.as). A lid under the next floor
// keeps players from climbing up to it; in the big red hall the lid is at the hall's own ceiling.

// One closed-off side, lid or floor of a spot.
struct FTFMGEBlock
{
    FVector Low;
    FVector High;
    // The lid and the floor cannot be seen.
    bool bSeen = true;
}

struct FTFMGESpot
{
    FString Name;
    // Two opposite corners of the box around the whole spot.
    FVector Low;
    FVector High;
    // Where both players start, on the floor, and which way they look.
    FVector StartA;
    float64 FacingA = 0.0;
    FVector StartB;
    float64 FacingB = 0.0;
    TArray<FTFMGEBlock> Blocks;
}

namespace TFMGESpots
{
    const int32 Count = 10;

    void Add(TArray<FTFMGESpot>&inout All, const FString&in Name, const FVector&in Low, const FVector&in High, const FVector&in StartA, float64 FacingA, const FVector&in StartB, float64 FacingB)
    {
        FTFMGESpot Spot;
        Spot.Name = Name;
        Spot.Low = Low;
        Spot.High = High;
        Spot.StartA = StartA;
        Spot.FacingA = FacingA;
        Spot.StartB = StartB;
        Spot.FacingB = FacingB;
        All.Add(Spot);
    }

    // Belongs to the spot added last.
    void Block(TArray<FTFMGESpot>&inout All, const FVector&in Low, const FVector&in High, bool bSeen)
    {
        FTFMGEBlock Block;
        Block.Low = Low;
        Block.High = High;
        Block.bSeen = bSeen;
        All[All.Num() - 1].Blocks.Add(Block);
    }

    // Every spot, on the server as well as on each player's own PC.
    void Fill()
    {
        if (TFMGECore::State().Spots.Num() == 0)
            TFMGECore::State().Spots = List();
    }

    // Is this place inside the spot, or at most this far outside its sides and lid?
    bool IsIn(int32 Which, const FVector&in Place, float64 Around)
    {
        FTFMGESpot& Spot = TFMGECore::State().Spots[Which];
        if (Place.Z < Spot.Low.Z - Around || Place.Z > Spot.High.Z + Around)
            return false;
        for (FTFMGEBlock& Block : Spot.Blocks)
        {
            // The floors together have the shape of the spot.
            if (Block.Low.Z < Spot.Low.Z && Place.X > Block.Low.X - Around && Place.X < Block.High.X + Around && Place.Y > Block.Low.Y - Around && Place.Y < Block.High.Y + Around)
                return true;
        }
        return false;
    }

    // The spot this place is in, or -1.
    int32 At(const FVector&in Place)
    {
        Fill();
        for (int32 Which = 0; Which < Count; Which++)
        {
            if (IsIn(Which, Place, 0.0))
                return Which;
        }
        return -1;
    }

    // Measured from the map itself.
    TArray<FTFMGESpot> List()
    {
        TArray<FTFMGESpot> All;
        Add(All, "BLUE ROOM", FVector(-2095.0, -11095.0, 340.0), FVector(345.0, -8705.0, 840.0), FVector(-1950.0, -10950.0, 400.0), 0.0, FVector(100.0, -10000.0, 400.0), -100.0);
        Block(All, FVector(-1575.0, -10725.0, 340.0), FVector(-1555.0, -9925.0, 840.0), true);
        Block(All, FVector(275.0, -10825.0, 340.0), FVector(295.0, -10625.0, 840.0), false);
        Block(All, FVector(275.0, -10125.0, 340.0), FVector(295.0, -10025.0, 840.0), false);
        Block(All, FVector(275.0, -9225.0, 340.0), FVector(295.0, -9075.0, 840.0), false);
        Block(All, FVector(325.0, -11095.0, 340.0), FVector(345.0, -10805.0, 840.0), false);
        Block(All, FVector(325.0, -10645.0, 340.0), FVector(345.0, -10105.0, 840.0), false);
        Block(All, FVector(325.0, -10045.0, 340.0), FVector(345.0, -9205.0, 840.0), false);
        Block(All, FVector(325.0, -9095.0, 340.0), FVector(345.0, -8705.0, 840.0), false);
        Block(All, FVector(275.0, -10825.0, 340.0), FVector(325.0, -10805.0, 840.0), true);
        Block(All, FVector(-1575.0, -10725.0, 340.0), FVector(-1325.0, -10705.0, 840.0), true);
        Block(All, FVector(275.0, -10125.0, 340.0), FVector(325.0, -10105.0, 840.0), false);
        Block(All, FVector(275.0, -9225.0, 340.0), FVector(325.0, -9205.0, 840.0), true);
        Block(All, FVector(-2075.0, -8725.0, 340.0), FVector(-1825.0, -8705.0, 840.0), false);
        Block(All, FVector(-1825.0, -8725.0, 340.0), FVector(-1575.0, -8705.0, 840.0), true);
        Block(All, FVector(-1575.0, -8725.0, 340.0), FVector(-225.0, -8705.0, 840.0), false);
        Block(All, FVector(-225.0, -8725.0, 340.0), FVector(25.0, -8705.0, 840.0), true);
        Block(All, FVector(25.0, -8725.0, 340.0), FVector(275.0, -8705.0, 840.0), false);
        Block(All, FVector(275.0, -8725.0, 340.0), FVector(325.0, -8705.0, 840.0), true);
        Block(All, FVector(-2095.0, -11095.0, 340.0), FVector(-2075.0, -9225.0, 840.0), false);
        Block(All, FVector(-2095.0, -9225.0, 340.0), FVector(-2075.0, -8975.0, 840.0), true);
        Block(All, FVector(-2095.0, -8975.0, 340.0), FVector(-2075.0, -8705.0, 840.0), false);
        Block(All, FVector(-1345.0, -10725.0, 340.0), FVector(-1325.0, -10675.0, 840.0), true);
        Block(All, FVector(-1345.0, -10675.0, 340.0), FVector(-1325.0, -9925.0, 840.0), false);
        Block(All, FVector(-2075.0, -11095.0, 340.0), FVector(325.0, -11075.0, 840.0), true);
        Block(All, FVector(275.0, -10645.0, 340.0), FVector(325.0, -10625.0, 840.0), true);
        Block(All, FVector(275.0, -10045.0, 340.0), FVector(325.0, -10025.0, 840.0), false);
        Block(All, FVector(-1575.0, -9945.0, 340.0), FVector(-1325.0, -9925.0, 840.0), true);
        Block(All, FVector(275.0, -9095.0, 340.0), FVector(325.0, -9075.0, 840.0), true);
        Block(All, FVector(-2095.0, -11095.0, 840.0), FVector(345.0, -10805.0, 860.0), false);
        Block(All, FVector(-2095.0, -10845.0, 840.0), FVector(295.0, -10705.0, 860.0), false);
        Block(All, FVector(-2095.0, -10745.0, 840.0), FVector(-1555.0, -8705.0, 860.0), false);
        Block(All, FVector(-1345.0, -10745.0, 840.0), FVector(295.0, -8705.0, 860.0), false);
        Block(All, FVector(255.0, -10645.0, 840.0), FVector(345.0, -10105.0, 860.0), false);
        Block(All, FVector(255.0, -10045.0, 840.0), FVector(345.0, -9205.0, 860.0), false);
        Block(All, FVector(-1595.0, -9945.0, 840.0), FVector(-1305.0, -8705.0, 860.0), false);
        Block(All, FVector(255.0, -9095.0, 840.0), FVector(345.0, -8705.0, 860.0), false);
        Block(All, FVector(-2075.0, -11075.0, 320.0), FVector(325.0, -10825.0, 355.0), false);
        Block(All, FVector(-2075.0, -10825.0, 320.0), FVector(275.0, -10725.0, 355.0), false);
        Block(All, FVector(-2075.0, -10725.0, 320.0), FVector(-1575.0, -8725.0, 355.0), false);
        Block(All, FVector(-1325.0, -10725.0, 320.0), FVector(275.0, -8725.0, 355.0), false);
        Block(All, FVector(275.0, -10625.0, 320.0), FVector(325.0, -10125.0, 355.0), false);
        Block(All, FVector(275.0, -10025.0, 320.0), FVector(325.0, -9225.0, 355.0), false);
        Block(All, FVector(-1575.0, -9925.0, 320.0), FVector(-1325.0, -8725.0, 355.0), false);
        Block(All, FVector(275.0, -9075.0, 320.0), FVector(325.0, -8725.0, 355.0), false);
        Add(All, "ROOF GARDEN", FVector(-5245.0, -11145.0, 840.0), FVector(-2155.0, -8705.0, 1340.0), FVector(-3350.0, -11000.0, 900.0), 70.0, FVector(-4700.0, -9350.0, 900.0), -100.0);
        Block(All, FVector(-2175.0, -11145.0, 840.0), FVector(-2155.0, -9575.0, 1340.0), true);
        Block(All, FVector(-2175.0, -9575.0, 840.0), FVector(-2155.0, -9225.0, 1340.0), false);
        Block(All, FVector(-2175.0, -9225.0, 840.0), FVector(-2155.0, -8975.0, 1340.0), true);
        Block(All, FVector(-2175.0, -8975.0, 840.0), FVector(-2155.0, -8705.0, 1340.0), false);
        Block(All, FVector(-5225.0, -8725.0, 840.0), FVector(-4875.0, -8705.0, 1340.0), true);
        Block(All, FVector(-4875.0, -8725.0, 840.0), FVector(-4525.0, -8705.0, 1340.0), false);
        Block(All, FVector(-4525.0, -8725.0, 840.0), FVector(-4175.0, -8705.0, 1340.0), true);
        Block(All, FVector(-4175.0, -8725.0, 840.0), FVector(-4025.0, -8705.0, 1340.0), false);
        Block(All, FVector(-4025.0, -8725.0, 840.0), FVector(-2975.0, -8705.0, 1340.0), true);
        Block(All, FVector(-2975.0, -8725.0, 840.0), FVector(-2825.0, -8705.0, 1340.0), false);
        Block(All, FVector(-2825.0, -8725.0, 840.0), FVector(-2525.0, -8705.0, 1340.0), true);
        Block(All, FVector(-2525.0, -8725.0, 840.0), FVector(-2175.0, -8705.0, 1340.0), false);
        Block(All, FVector(-5245.0, -11145.0, 840.0), FVector(-5225.0, -9475.0, 1340.0), true);
        Block(All, FVector(-5245.0, -9475.0, 840.0), FVector(-5225.0, -9225.0, 1340.0), false);
        Block(All, FVector(-5245.0, -9225.0, 840.0), FVector(-5225.0, -8975.0, 1340.0), true);
        Block(All, FVector(-5245.0, -8975.0, 840.0), FVector(-5225.0, -8705.0, 1340.0), false);
        Block(All, FVector(-5225.0, -11145.0, 840.0), FVector(-2175.0, -11125.0, 1340.0), true);
        Block(All, FVector(-5245.0, -11145.0, 1340.0), FVector(-2155.0, -8705.0, 1360.0), false);
        Block(All, FVector(-5225.0, -11125.0, 820.0), FVector(-2175.0, -8725.0, 855.0), false);
        Add(All, "RED HALL", FVector(-5045.0, 605.0, 1140.0), FVector(-2605.0, 2995.0, 2090.0), FVector(-4050.0, 750.0, 1200.0), 80.0, FVector(-2800.0, 2500.0, 1200.0), -110.0);
        Block(All, FVector(-3425.0, 605.0, 1140.0), FVector(-3405.0, 1375.0, 1640.0), false);
        Block(All, FVector(-3425.0, 1375.0, 1140.0), FVector(-3405.0, 1425.0, 1640.0), true);
        Block(All, FVector(-2625.0, 1405.0, 1140.0), FVector(-2605.0, 1675.0, 1640.0), false);
        Block(All, FVector(-2625.0, 1675.0, 1140.0), FVector(-2605.0, 1925.0, 1640.0), true);
        Block(All, FVector(-2625.0, 1925.0, 1140.0), FVector(-2605.0, 2995.0, 1640.0), false);
        Block(All, FVector(-5025.0, 2975.0, 1140.0), FVector(-4225.0, 2995.0, 1640.0), false);
        Block(All, FVector(-4225.0, 2975.0, 1140.0), FVector(-3425.0, 2995.0, 1640.0), true);
        Block(All, FVector(-3425.0, 2975.0, 1140.0), FVector(-2625.0, 2995.0, 1640.0), false);
        Block(All, FVector(-5045.0, 605.0, 1140.0), FVector(-5025.0, 2995.0, 1640.0), false);
        Block(All, FVector(-5025.0, 605.0, 1140.0), FVector(-4975.0, 625.0, 1640.0), false);
        Block(All, FVector(-4975.0, 605.0, 1140.0), FVector(-3425.0, 625.0, 1640.0), true);
        Block(All, FVector(-3425.0, 1405.0, 1140.0), FVector(-2625.0, 1425.0, 1640.0), false);
        Block(All, FVector(-3425.0, 605.0, 1640.0), FVector(-3405.0, 1575.0, 2090.0), false);
        Block(All, FVector(-3425.0, 1575.0, 1640.0), FVector(-3405.0, 1975.0, 2090.0), true);
        Block(All, FVector(-3425.0, 1975.0, 1640.0), FVector(-3405.0, 2995.0, 2090.0), false);
        Block(All, FVector(-5025.0, 2975.0, 1640.0), FVector(-4225.0, 2995.0, 2090.0), false);
        Block(All, FVector(-4225.0, 2975.0, 1640.0), FVector(-3425.0, 2995.0, 2090.0), true);
        Block(All, FVector(-5045.0, 605.0, 1640.0), FVector(-5025.0, 2995.0, 2090.0), false);
        Block(All, FVector(-5025.0, 605.0, 1640.0), FVector(-4975.0, 625.0, 2090.0), false);
        Block(All, FVector(-4975.0, 605.0, 1640.0), FVector(-3425.0, 625.0, 2090.0), true);
        Block(All, FVector(-3425.0, 1405.0, 1640.0), FVector(-2605.0, 2995.0, 1660.0), false);
        Block(All, FVector(-5045.0, 605.0, 2090.0), FVector(-3405.0, 2995.0, 2110.0), false);
        Block(All, FVector(-5025.0, 625.0, 1120.0), FVector(-3425.0, 2975.0, 1155.0), false);
        Block(All, FVector(-3425.0, 1425.0, 1120.0), FVector(-2625.0, 2975.0, 1155.0), false);
        Add(All, "MUSEUM", FVector(-4995.0, -195.0, 1140.0), FVector(-1405.0, 1395.0, 2090.0), FVector(-4850.0, -50.0, 1200.0), 10.0, FVector(-2250.0, 50.0, 1200.0), 130.0);
        Block(All, FVector(-1425.0, -195.0, 1140.0), FVector(-1405.0, 1395.0, 1640.0), true);
        Block(All, FVector(-4975.0, 525.0, 1140.0), FVector(-3425.0, 545.0, 1640.0), true);
        Block(All, FVector(-3425.0, 1375.0, 1140.0), FVector(-1425.0, 1395.0, 1640.0), false);
        Block(All, FVector(-4995.0, -195.0, 1140.0), FVector(-4975.0, 545.0, 1640.0), true);
        Block(All, FVector(-3445.0, 525.0, 1140.0), FVector(-3425.0, 1395.0, 1640.0), false);
        Block(All, FVector(-4975.0, -195.0, 1140.0), FVector(-4425.0, -175.0, 1640.0), false);
        Block(All, FVector(-4425.0, -195.0, 1140.0), FVector(-3975.0, -175.0, 1640.0), true);
        Block(All, FVector(-3975.0, -195.0, 1140.0), FVector(-3375.0, -175.0, 1640.0), false);
        Block(All, FVector(-3375.0, -195.0, 1140.0), FVector(-2625.0, -175.0, 1640.0), true);
        Block(All, FVector(-2625.0, -195.0, 1140.0), FVector(-1425.0, -175.0, 1640.0), false);
        Block(All, FVector(-3425.0, -195.0, 1640.0), FVector(-3405.0, 175.0, 2090.0), false);
        Block(All, FVector(-3425.0, 175.0, 1640.0), FVector(-3405.0, 545.0, 2090.0), true);
        Block(All, FVector(-4975.0, 525.0, 1640.0), FVector(-3425.0, 545.0, 2090.0), true);
        Block(All, FVector(-4995.0, -195.0, 1640.0), FVector(-4975.0, 545.0, 2090.0), true);
        Block(All, FVector(-4975.0, -195.0, 1640.0), FVector(-3425.0, -175.0, 2090.0), false);
        Block(All, FVector(-3425.0, -195.0, 1640.0), FVector(-1405.0, 1395.0, 1660.0), false);
        Block(All, FVector(-4995.0, -195.0, 2090.0), FVector(-3405.0, 545.0, 2110.0), false);
        Block(All, FVector(-4975.0, -175.0, 1120.0), FVector(-1425.0, 525.0, 1155.0), false);
        Block(All, FVector(-3425.0, 525.0, 1120.0), FVector(-1425.0, 1375.0, 1155.0), false);
        Add(All, "ORANGE OFFICE", FVector(4805.0, -2095.0, 640.0), FVector(7245.0, 295.0, 1140.0), FVector(6500.0, -1950.0, 700.0), 120.0, FVector(5150.0, -300.0, 700.0), -30.0);
        Block(All, FVector(7175.0, -1525.0, 640.0), FVector(7195.0, -1325.0, 1140.0), false);
        Block(All, FVector(7175.0, -725.0, 640.0), FVector(7195.0, -475.0, 1140.0), true);
        Block(All, FVector(7175.0, 75.0, 640.0), FVector(7195.0, 295.0, 1140.0), false);
        Block(All, FVector(7225.0, -2095.0, 640.0), FVector(7245.0, -1505.0, 1140.0), false);
        Block(All, FVector(7225.0, -1345.0, 640.0), FVector(7245.0, -705.0, 1140.0), true);
        Block(All, FVector(7225.0, -495.0, 640.0), FVector(7245.0, 95.0, 1140.0), false);
        Block(All, FVector(7175.0, -1525.0, 640.0), FVector(7225.0, -1505.0, 1140.0), true);
        Block(All, FVector(7175.0, -725.0, 640.0), FVector(7225.0, -705.0, 1140.0), true);
        Block(All, FVector(7175.0, 75.0, 640.0), FVector(7225.0, 95.0, 1140.0), true);
        Block(All, FVector(4825.0, 275.0, 640.0), FVector(5875.0, 295.0, 1140.0), false);
        Block(All, FVector(5875.0, 275.0, 640.0), FVector(6125.0, 295.0, 1140.0), true);
        Block(All, FVector(6125.0, 275.0, 640.0), FVector(7175.0, 295.0, 1140.0), false);
        Block(All, FVector(4805.0, -1295.0, 640.0), FVector(4825.0, 295.0, 1140.0), true);
        Block(All, FVector(5605.0, -2095.0, 640.0), FVector(5625.0, -1275.0, 1140.0), false);
        Block(All, FVector(5625.0, -2095.0, 640.0), FVector(7225.0, -2075.0, 1140.0), false);
        Block(All, FVector(7175.0, -1345.0, 640.0), FVector(7225.0, -1325.0, 1140.0), true);
        Block(All, FVector(4825.0, -1295.0, 640.0), FVector(5225.0, -1275.0, 1140.0), true);
        Block(All, FVector(5225.0, -1295.0, 640.0), FVector(5575.0, -1275.0, 1140.0), false);
        Block(All, FVector(5575.0, -1295.0, 640.0), FVector(5625.0, -1275.0, 1140.0), true);
        Block(All, FVector(7175.0, -495.0, 640.0), FVector(7225.0, -475.0, 1140.0), true);
        Block(All, FVector(5605.0, -2095.0, 1140.0), FVector(7245.0, -1505.0, 1160.0), false);
        Block(All, FVector(5605.0, -1545.0, 1140.0), FVector(7195.0, 295.0, 1160.0), false);
        Block(All, FVector(7155.0, -1345.0, 1140.0), FVector(7245.0, -705.0, 1160.0), false);
        Block(All, FVector(4805.0, -1295.0, 1140.0), FVector(5645.0, 295.0, 1160.0), false);
        Block(All, FVector(7155.0, -495.0, 1140.0), FVector(7245.0, 95.0, 1160.0), false);
        Block(All, FVector(5625.0, -2075.0, 620.0), FVector(7225.0, -1525.0, 655.0), false);
        Block(All, FVector(5625.0, -1525.0, 620.0), FVector(7175.0, 275.0, 655.0), false);
        Block(All, FVector(7175.0, -1325.0, 620.0), FVector(7225.0, -725.0, 655.0), false);
        Block(All, FVector(4825.0, -1275.0, 620.0), FVector(5625.0, 275.0, 655.0), false);
        Block(All, FVector(7175.0, -475.0, 620.0), FVector(7225.0, 75.0, 655.0), false);
        Add(All, "TERRACE", FVector(-9095.0, 5105.0, 390.0), FVector(-5905.0, 7445.0, 890.0), FVector(-7700.0, 5250.0, 450.0), 110.0, FVector(-8950.0, 7000.0, 450.0), -50.0);
        Block(All, FVector(-7875.0, 6275.0, 390.0), FVector(-7855.0, 6375.0, 890.0), false);
        Block(All, FVector(-7875.0, 6375.0, 390.0), FVector(-7855.0, 7445.0, 890.0), true);
        Block(All, FVector(-5925.0, 5105.0, 390.0), FVector(-5905.0, 6295.0, 890.0), true);
        Block(All, FVector(-7875.0, 6275.0, 390.0), FVector(-5925.0, 6295.0, 890.0), false);
        Block(All, FVector(-9075.0, 7425.0, 390.0), FVector(-9025.0, 7445.0, 890.0), false);
        Block(All, FVector(-9025.0, 7425.0, 390.0), FVector(-8525.0, 7445.0, 890.0), true);
        Block(All, FVector(-8525.0, 7425.0, 390.0), FVector(-7875.0, 7445.0, 890.0), false);
        Block(All, FVector(-9095.0, 5455.0, 390.0), FVector(-9075.0, 6275.0, 890.0), true);
        Block(All, FVector(-9095.0, 6275.0, 390.0), FVector(-9075.0, 6825.0, 890.0), false);
        Block(All, FVector(-9095.0, 6825.0, 390.0), FVector(-9075.0, 6975.0, 890.0), true);
        Block(All, FVector(-9095.0, 6975.0, 390.0), FVector(-9075.0, 7445.0, 890.0), false);
        Block(All, FVector(-7845.0, 5105.0, 390.0), FVector(-7825.0, 5475.0, 890.0), true);
        Block(All, FVector(-7825.0, 5105.0, 390.0), FVector(-5925.0, 5125.0, 890.0), true);
        Block(All, FVector(-9075.0, 5455.0, 390.0), FVector(-7825.0, 5475.0, 890.0), true);
        Block(All, FVector(-7845.0, 5105.0, 890.0), FVector(-5905.0, 6295.0, 910.0), false);
        Block(All, FVector(-9095.0, 5455.0, 890.0), FVector(-7805.0, 6295.0, 910.0), false);
        Block(All, FVector(-9095.0, 6255.0, 890.0), FVector(-7855.0, 7445.0, 910.0), false);
        Block(All, FVector(-7825.0, 5125.0, 370.0), FVector(-5925.0, 6275.0, 405.0), false);
        Block(All, FVector(-9075.0, 5475.0, 370.0), FVector(-7825.0, 6275.0, 405.0), false);
        Block(All, FVector(-9075.0, 6275.0, 370.0), FVector(-7875.0, 7425.0, 405.0), false);
        Add(All, "GREEN ROOM", FVector(-9095.0, 6305.0, 890.0), FVector(-6705.0, 8645.0, 1380.0), FVector(-8950.0, 6450.0, 950.0), 20.0, FVector(-8950.0, 8050.0, 950.0), -30.0);
        Block(All, FVector(-7975.0, 7475.0, 890.0), FVector(-7955.0, 7525.0, 1380.0), true);
        Block(All, FVector(-7975.0, 7525.0, 890.0), FVector(-7955.0, 8645.0, 1380.0), false);
        Block(All, FVector(-6725.0, 6305.0, 890.0), FVector(-6705.0, 7495.0, 1380.0), true);
        Block(All, FVector(-7975.0, 7475.0, 890.0), FVector(-7525.0, 7495.0, 1380.0), false);
        Block(All, FVector(-7525.0, 7475.0, 890.0), FVector(-6725.0, 7495.0, 1380.0), true);
        Block(All, FVector(-9075.0, 8625.0, 890.0), FVector(-8575.0, 8645.0, 1380.0), false);
        Block(All, FVector(-8575.0, 8625.0, 890.0), FVector(-8025.0, 8645.0, 1380.0), true);
        Block(All, FVector(-8025.0, 8625.0, 890.0), FVector(-7975.0, 8645.0, 1380.0), false);
        Block(All, FVector(-9095.0, 6305.0, 890.0), FVector(-9075.0, 6825.0, 1380.0), false);
        Block(All, FVector(-9095.0, 6825.0, 890.0), FVector(-9075.0, 6975.0, 1380.0), true);
        Block(All, FVector(-9095.0, 6975.0, 890.0), FVector(-9075.0, 8645.0, 1380.0), false);
        Block(All, FVector(-9075.0, 6305.0, 890.0), FVector(-8725.0, 6325.0, 1380.0), false);
        Block(All, FVector(-8725.0, 6305.0, 890.0), FVector(-7875.0, 6325.0, 1380.0), true);
        Block(All, FVector(-7875.0, 6305.0, 890.0), FVector(-6725.0, 6325.0, 1380.0), false);
        Block(All, FVector(-9095.0, 6305.0, 1380.0), FVector(-6705.0, 7495.0, 1400.0), false);
        Block(All, FVector(-9095.0, 7455.0, 1380.0), FVector(-7955.0, 8645.0, 1400.0), false);
        Block(All, FVector(-9075.0, 6325.0, 870.0), FVector(-6725.0, 7475.0, 905.0), false);
        Block(All, FVector(-9075.0, 7475.0, 870.0), FVector(-7975.0, 8625.0, 905.0), false);
        Add(All, "LADDER ROOM", FVector(-9095.0, 5905.0, 1390.0), FVector(-6705.0, 8595.0, 1890.0), FVector(-7800.0, 6050.0, 1450.0), 120.0, FVector(-8950.0, 7900.0, 1450.0), -90.0);
        Block(All, FVector(-7975.0, 7475.0, 1390.0), FVector(-7955.0, 8595.0, 1890.0), false);
        Block(All, FVector(-7025.0, 5905.0, 1390.0), FVector(-7005.0, 6325.0, 1890.0), true);
        Block(All, FVector(-6725.0, 6305.0, 1390.0), FVector(-6705.0, 7495.0, 1890.0), true);
        Block(All, FVector(-7975.0, 7475.0, 1390.0), FVector(-7925.0, 7495.0, 1890.0), false);
        Block(All, FVector(-7925.0, 7475.0, 1390.0), FVector(-6725.0, 7495.0, 1890.0), true);
        Block(All, FVector(-9075.0, 8575.0, 1390.0), FVector(-9025.0, 8595.0, 1890.0), false);
        Block(All, FVector(-9025.0, 8575.0, 1390.0), FVector(-8725.0, 8595.0, 1890.0), true);
        Block(All, FVector(-8725.0, 8575.0, 1390.0), FVector(-7975.0, 8595.0, 1890.0), false);
        Block(All, FVector(-9095.0, 5905.0, 1390.0), FVector(-9075.0, 6825.0, 1890.0), false);
        Block(All, FVector(-9095.0, 6825.0, 1390.0), FVector(-9075.0, 6975.0, 1890.0), true);
        Block(All, FVector(-9095.0, 6975.0, 1390.0), FVector(-9075.0, 8595.0, 1890.0), false);
        Block(All, FVector(-9075.0, 5905.0, 1390.0), FVector(-7925.0, 5925.0, 1890.0), false);
        Block(All, FVector(-7925.0, 5905.0, 1390.0), FVector(-7075.0, 5925.0, 1890.0), true);
        Block(All, FVector(-7075.0, 5905.0, 1390.0), FVector(-7025.0, 5925.0, 1890.0), false);
        Block(All, FVector(-7025.0, 6305.0, 1390.0), FVector(-6725.0, 6325.0, 1890.0), true);
        Block(All, FVector(-9095.0, 5905.0, 1890.0), FVector(-7005.0, 7495.0, 1910.0), false);
        Block(All, FVector(-7045.0, 6305.0, 1890.0), FVector(-6705.0, 7495.0, 1910.0), false);
        Block(All, FVector(-9095.0, 7455.0, 1890.0), FVector(-7955.0, 8595.0, 1910.0), false);
        Block(All, FVector(-9075.0, 5925.0, 1370.0), FVector(-7025.0, 7475.0, 1405.0), false);
        Block(All, FVector(-7025.0, 6325.0, 1370.0), FVector(-6725.0, 7475.0, 1405.0), false);
        Block(All, FVector(-9075.0, 7475.0, 1370.0), FVector(-7975.0, 8575.0, 1405.0), false);
        Add(All, "BIG OFFICE", FVector(3205.0, 3505.0, 1640.0), FVector(5595.0, 5895.0, 2180.0), FVector(3350.0, 3650.0, 1700.0), 50.0, FVector(5150.0, 3650.0, 1700.0), 140.0);
        Block(All, FVector(5575.0, 3505.0, 1640.0), FVector(5595.0, 4575.0, 2180.0), false);
        Block(All, FVector(5575.0, 4575.0, 1640.0), FVector(5595.0, 4825.0, 2180.0), true);
        Block(All, FVector(5575.0, 4825.0, 1640.0), FVector(5595.0, 5895.0, 2180.0), false);
        Block(All, FVector(3225.0, 5075.0, 1640.0), FVector(3275.0, 5095.0, 2180.0), false);
        Block(All, FVector(3275.0, 5075.0, 1640.0), FVector(3975.0, 5095.0, 2180.0), true);
        Block(All, FVector(3975.0, 5075.0, 1640.0), FVector(4025.0, 5095.0, 2180.0), false);
        Block(All, FVector(4025.0, 5875.0, 1640.0), FVector(4775.0, 5895.0, 2180.0), false);
        Block(All, FVector(4775.0, 5875.0, 1640.0), FVector(5525.0, 5895.0, 2180.0), true);
        Block(All, FVector(5525.0, 5875.0, 1640.0), FVector(5575.0, 5895.0, 2180.0), false);
        Block(All, FVector(3205.0, 3505.0, 1640.0), FVector(3225.0, 4675.0, 2180.0), false);
        Block(All, FVector(3205.0, 4675.0, 1640.0), FVector(3225.0, 5095.0, 2180.0), true);
        Block(All, FVector(4005.0, 5075.0, 1640.0), FVector(4025.0, 5895.0, 2180.0), false);
        Block(All, FVector(3225.0, 3505.0, 1640.0), FVector(3375.0, 3525.0, 2180.0), false);
        Block(All, FVector(3375.0, 3505.0, 1640.0), FVector(3825.0, 3525.0, 2180.0), true);
        Block(All, FVector(3825.0, 3505.0, 1640.0), FVector(4275.0, 3525.0, 2180.0), false);
        Block(All, FVector(4275.0, 3505.0, 1640.0), FVector(4525.0, 3525.0, 2180.0), true);
        Block(All, FVector(4525.0, 3505.0, 1640.0), FVector(5575.0, 3525.0, 2180.0), false);
        Block(All, FVector(3205.0, 3505.0, 2180.0), FVector(5595.0, 5095.0, 2200.0), false);
        Block(All, FVector(4005.0, 5055.0, 2180.0), FVector(5595.0, 5895.0, 2200.0), false);
        Block(All, FVector(3225.0, 3525.0, 1620.0), FVector(5575.0, 5075.0, 1655.0), false);
        Block(All, FVector(4025.0, 5075.0, 1620.0), FVector(5575.0, 5875.0, 1655.0), false);
        Add(All, "ALLEY", FVector(4955.0, 4905.0, 140.0), FVector(7495.0, 6995.0, 640.0), FVector(5100.0, 5050.0, 200.0), 10.0, FVector(7000.0, 6150.0, 200.0), 170.0);
        Block(All, FVector(6375.0, 5875.0, 140.0), FVector(6395.0, 5925.0, 640.0), false);
        Block(All, FVector(7175.0, 4905.0, 140.0), FVector(7195.0, 5125.0, 640.0), true);
        Block(All, FVector(7175.0, 5125.0, 140.0), FVector(7195.0, 5895.0, 640.0), false);
        Block(All, FVector(7475.0, 5905.0, 140.0), FVector(7495.0, 6995.0, 640.0), true);
        Block(All, FVector(6375.0, 5875.0, 140.0), FVector(7175.0, 5895.0, 640.0), false);
        Block(All, FVector(4975.0, 6975.0, 140.0), FVector(7475.0, 6995.0, 640.0), false);
        Block(All, FVector(4955.0, 4905.0, 140.0), FVector(4975.0, 6995.0, 640.0), true);
        Block(All, FVector(4975.0, 4905.0, 140.0), FVector(5025.0, 4925.0, 640.0), true);
        Block(All, FVector(5025.0, 4905.0, 140.0), FVector(5575.0, 4925.0, 640.0), false);
        Block(All, FVector(5575.0, 4905.0, 140.0), FVector(7175.0, 4925.0, 640.0), true);
        Block(All, FVector(6375.0, 5905.0, 140.0), FVector(7275.0, 5925.0, 640.0), false);
        Block(All, FVector(7275.0, 5905.0, 140.0), FVector(7475.0, 5925.0, 640.0), true);
        Block(All, FVector(4955.0, 4905.0, 640.0), FVector(7195.0, 5895.0, 660.0), false);
        Block(All, FVector(4955.0, 5855.0, 640.0), FVector(6395.0, 6995.0, 660.0), false);
        Block(All, FVector(6355.0, 5905.0, 640.0), FVector(7495.0, 6995.0, 660.0), false);
        Block(All, FVector(4975.0, 4925.0, 120.0), FVector(7175.0, 5875.0, 155.0), false);
        Block(All, FVector(4975.0, 5875.0, 120.0), FVector(6375.0, 6975.0, 155.0), false);
        Block(All, FVector(6375.0, 5925.0, 120.0), FVector(7475.0, 6975.0, 155.0), false);
        return All;
    }
}
