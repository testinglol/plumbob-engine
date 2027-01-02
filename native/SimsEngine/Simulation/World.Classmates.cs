namespace SimsEngine.Simulation;

public sealed partial class SimulationWorld
{
    public bool CanVisitAfterSchool(NeighborState peer)
    {
        var family = peer.PersonData[(int)PersonData.FamilyNumber];
        return peer.Id > 0 && peer.TypeRecordKey != 0 && NeighborhoodFamilies is { ActiveFamilyNumber: > 0 } families &&
            family > 0 && family != families.ActiveFamilyNumber && families.HouseNumber(family) > 0 &&
            families.HasMember(family, peer.TypeRecordKey) && !UnavailableNeighborIds.Contains(peer.Id) && !IsInUseElsewhere(peer) &&
            peer.PersonData[(int)PersonData.Gender] is 0 or 1 && peer.PersonData[(int)PersonData.PersonType] is 0 or 1 &&
            peer.PersonData[(int)PersonData.IsGhost] == 0 && PersonAgeCategory.IsChild(peer.PersonData[(int)PersonData.PersonAge]) &&
            !WalkOrder.OfType<XPerson>().Any(sim => sim[PersonData.NeighborId] == peer.Id || sim.TypeRecord?.Key == peer.TypeRecordKey);
    }

    public XPerson? ArriveWithClassmate(XPerson host, NeighborState peer)
    {
        if (!ReferenceEquals(ObjectById(host.Id), host) || !PersonAgeCategory.IsChild(host) || PersonAgeCategory.IsPet(host) ||
            host.Youth != YouthStage.Child || host[PersonData.FamilyNumber] != NeighborhoodFamilies?.ActiveFamilyNumber ||
            host[PersonData.IsPersonAtWorkSchool] != 0 || host.Position.X < 0 || host.Position.Y < 0 ||
            !CanVisitAfterSchool(peer)) return null;
        return ArriveVisitor(host.Position, peer, child: true);
    }
}
