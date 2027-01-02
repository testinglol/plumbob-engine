namespace SimsEngine.Simulation;

public sealed partial class SimulationWorld
{
    public static bool ClubCelebrity(NeighborState peer) =>
        peer.PersonData[(int)PersonData.FameStarPower09] >= 8;

    public bool CanAttendNightclub(NeighborState peer)
    {
        var family = peer.PersonData[(int)PersonData.FamilyNumber];
        return peer.Id > 0 && peer.TypeRecordKey != 0 && !UnavailableNeighborIds.Contains(peer.Id) && !IsInUseElsewhere(peer) &&
            peer.PersonData[(int)PersonData.Gender] is 0 or 1 && peer.PersonData[(int)PersonData.PersonType] is 0 or 1 &&
            peer.PersonData[(int)PersonData.IsGhost] == 0 && PersonAgeCategory.IsAdult(peer.PersonData[(int)PersonData.PersonAge]) &&
            family > 0 && NeighborhoodFamilies is { } families && (family == 2000 ||
                family == 5000 && ClubCelebrity(peer) || families.HouseNumber(family) > 0) &&
            families.HasMember(family, peer.TypeRecordKey);
    }

    public XPerson? ArriveAtNightclub(ObjectPosition entrance, NeighborState peer, bool inside = false)
    {
        if (entrance.X < 0 || entrance.Y < 0 || !CanAttendNightclub(peer)) return null;
        var traveler = WalkOrder.OfType<XPerson>().FirstOrDefault(p =>
            p.TypeRecord?.Key == peer.TypeRecordKey || p[PersonData.NeighborId] == peer.Id);
        if (traveler == null) return ArriveVisitor(entrance, peer, child: false, inside);
        if (traveler.TypeRecord?.Key != peer.TypeRecordKey || traveler[PersonData.NeighborId] != peer.Id ||
            traveler.Position.X >= 0 || traveler.Trip != null || traveler[PersonData.IsPersonAtWorkSchool] != 0) return null;
        return PlaceVisitor(entrance, traveler) ? traveler : null;
    }

    private XPerson? ArriveVisitor(ObjectPosition anchor, NeighborState peer, bool child, bool inside = false)
    {
        if (ObjectFactory?.Invoke(peer.TypeRecordKey) is not XPerson friend) return null;
        Add(friend);
        var placed = false;
        try
        {
            InitializeCreatedPerson(friend);
            InitializeCreatedObject(friend);
            InitializeCreatedPerson(friend);
            if (friend[PersonData.NeighborId] != peer.Id || PersonAgeCategory.IsChild(friend) != child || PersonAgeCategory.IsPet(friend)) return null;
            friend[PersonData.PersonType] = 1;
            placed = PlaceVisitor(anchor, friend, inside);
            return placed ? friend : null;
        }
        finally
        {
            if (!placed) RemoveCreatedObjectGroup(friend);
        }
    }

    private bool PlaceVisitor(ObjectPosition anchor, XPerson friend, bool inside = false)
    {
        var level = inside ? anchor.Height : 1;
        var room = RoomAtTile(anchor.X >> 4, anchor.Y >> 4, level);
        var near = from dx in Enumerable.Range(-3, 7)
                   from dy in Enumerable.Range(-3, 7)
                   where dx * dx + dy * dy >= 4
                   orderby dx * dx + dy * dy
                   select (X: (anchor.X >> 4) + dx, Y: (anchor.Y >> 4) + dy);
        foreach (var (x, y) in inside ? near : near.Concat(OffLotTransitManager.PedestrianEntryTiles(this, friend)))
        {
            if (x <= 0 || y <= 0 || x >= ActiveLotDimension - 1 || y >= ActiveLotDimension - 1 ||
                (inside ? room != RoomAtTile(x, y, level) : !RoomIsOutside(RoomAtTile(x, y, level)))) continue;
            var at = new ObjectPosition(x * 16 + 8, y * 16 + 8, level);
            if (WalkOrder.OfType<XPerson>().Any(sim => sim != friend && sim.Position.Height == level &&
                Math.Abs(sim.Position.X - at.X) < 16 && Math.Abs(sim.Position.Y - at.Y) < 16) || !CanPlaceCreatedObject(friend, at)) continue;
            PlaceCreatedObject(friend, at);
            ArriveCreatedPerson(friend);
            friend[PersonData.GreetStatus] = 1;
            friend[PersonData.PersonType] = 1;
            friend[PersonData.IsPersonAtWorkSchool] = 0;
            RefreshNeighborInteractionManager();
            return true;
        }
        return false;
    }
}
