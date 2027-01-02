namespace SimsNative.Plugins;

/// <summary>
/// API version 9: what the player may do in a neighborhood a pack manages. The simulation reads the current rules from
/// its own thread, so replace them as a whole with <see cref="IPluginProfile.Rules"/>. The default allows looking around
/// and nothing else.
/// </summary>
public sealed record PluginProfileRules
{
    /// <summary>Families being played somewhere else, by their id in Neighborhood.iff. Their Sims can't visit, be invited or be phoned.</summary>
    public IReadOnlySet<int> BusyFamilies { get; init; } = new HashSet<int>();

    /// <summary>Lots being played somewhere else. Nobody can travel there.</summary>
    public IReadOnlySet<int> BusyLots { get; init; } = new HashSet<int>();

    /// <summary>The one house that can be opened to play, or null for none.</summary>
    public int? OpenHouse { get; init; }

    /// <summary>
    /// Vacation lots the open household may stay on. The game saves a vacation lot while a household is there, so unlike
    /// other lots they can't be visited without asking first.
    /// </summary>
    public IReadOnlySet<int> ReservedLots { get; init; } = new HashSet<int>();

    public bool AllowCheats { get; init; }

    /// <summary>Shown when the player tries to change lots or families.</summary>
    public string EditsRefused { get; init; } = "This neighborhood’s lots and families can’t be changed here.";

    /// <summary>Shown when the player tries to load an older save.</summary>
    public string LoadingRefused { get; init; } = "Older saves can’t be loaded in this neighborhood.";

    public string CheatsRefused { get; init; } = "Cheats are turned off in this neighborhood.";

    /// <summary>Shown when the player opens a house other than <see cref="OpenHouse"/>.</summary>
    public string HouseRefused { get; init; } = "Choose a household on the map before opening its lot.";

    public static bool IsVacationLot(int lot) => lot is >= 40 and <= 49;

    public bool IsFamilyBusy(int family) => BusyFamilies.Contains(family & 0xffff);

    public bool AllowsTravelTo(int lot) => !BusyLots.Contains(lot) && (!IsVacationLot(lot) || ReservedLots.Contains(lot));
}

/// <summary>API version 9: a family with a house in a managed neighborhood. <see cref="VacationLot"/> is 0 unless they're away on vacation.</summary>
public sealed record PluginHousehold(int Family, int House, int VacationLot, string Name);

/// <summary>
/// API version 9: a neighborhood that belongs to a pack, kept apart from the player's own. The game never adds townies
/// or refreshes lots in it, so its files only change through play and <see cref="Commit"/>. Safe to use from any thread.
/// </summary>
public interface IPluginProfile
{
    string Name { get; }

    /// <summary>The profile's folder. The pack may keep files of its own here.</summary>
    string Folder { get; }

    /// <summary>The neighborhood itself, inside <see cref="Folder"/>.</summary>
    string UserData { get; }

    PluginProfileRules Rules { get; set; }

    /// <summary>True while the game is in the middle of writing a save, so files may belong to two different saves.</summary>
    bool SaveInProgress { get; }

    /// <summary>
    /// Writes and deletes files in one step that a crash can't leave half done. Paths are relative to
    /// <see cref="Folder"/>. This doesn't count as a save.
    /// </summary>
    void Commit(IReadOnlyDictionary<string, byte[]> writes, IReadOnlyCollection<string> deletes);

    /// <summary>The families that have a house, as of the last save.</summary>
    IReadOnlyList<PluginHousehold> Households();
}
