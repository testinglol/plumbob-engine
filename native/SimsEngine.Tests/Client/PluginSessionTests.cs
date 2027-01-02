using System.Text;
using System.Text.Json;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsNative.Plugins;
using SimsSDL;
using SimsSDL.Client;
using SimsSDL.Core;
using SimsSDL.UI;
using static SimsEngine.Tests.WorldBootstrapFamilySelectionTests;

namespace SimsEngine.Tests.Client;

[Collection("Neighborhoods")]
public sealed class PluginSessionTests : IDisposable
{
    private readonly DirectoryInfo temp = Directory.CreateTempSubdirectory("plumbob-session");

    public void Dispose()
    {
        try { temp.Delete(true); }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException) { } // Windows keeps a loaded plugin's file until its context is collected.
    }

    // Profiles

    private PluginProfile Open(string name = "one", string pack = "test.pack") => PluginProfile.Open(temp.FullName, pack, name, 1);

    [Fact]
    public void PacksNeverShareAProfile()
    {
        Assert.NotEqual(Open().Folder, Open(pack: "test-pack").Folder);
        Assert.Equal(Open().Folder, Open().Folder);
        Open("two");
        Assert.Equal(["one", "two"], PluginProfile.All(temp.FullName, "test.pack", 1).Select(profile => profile.Name).Order());
        Assert.Empty(PluginProfile.All(temp.FullName, "another.pack", 1));
        foreach (var name in new[] { "", "..", "a/b", new string('a', 33) }) Assert.Throws<ArgumentException>(() => Open(name));
    }

    [Fact]
    public void CommittingStaysInsideTheProfileAndIsntTakenForASave()
    {
        var profile = Open();
        var seen = new List<bool>();
        void Saved(string root, IReadOnlyCollection<string> written, IReadOnlyCollection<string> deleted)
        {
            if (root == Path.GetFullPath(profile.Folder)) seen.Add(PluginProfile.IsCommitting);
        }
        AtomicSaveCommitter.Committed += Saved;
        try
        {
            profile.Commit(new Dictionary<string, byte[]> { ["UserData/Houses/House05.iff"] = [1, 2], ["notes.json"] = [3] }, []);
            AtomicSaveCommitter.Commit(profile.Folder, [new(Path.Combine(profile.UserData, "Houses", "House05.iff"), new byte[] { 4 })]);
        }
        finally { AtomicSaveCommitter.Committed -= Saved; }
        Assert.Equal([true, false], seen);
        Assert.False(PluginProfile.IsCommitting);
        profile.Commit(new Dictionary<string, byte[]>(), ["notes.json"]);
        Assert.False(File.Exists(Path.Combine(profile.Folder, "notes.json")));
        Assert.Throws<ArgumentException>(() => profile.Commit(new Dictionary<string, byte[]> { ["../outside"] = [1] }, []));
        Assert.Throws<ArgumentException>(() => profile.Commit(new Dictionary<string, byte[]>(), ["../outside"]));
    }

    [Fact]
    public async Task ConcurrentCommitsAndRecoveryKeepAllProfileFiles()
    {
        var profile = Open();
        const int count = 8;
        var ready = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var writers = Enumerable.Range(0, count).Select(async index =>
        {
            await ready.Task;
            var files = Enumerable.Range(0, count).ToDictionary(
                file => $"writer-{index}/file-{file}.dat", file => new[] { (byte)index, (byte)file });
            profile.Commit(files, []);
            Open();
        }).ToArray();

        ready.SetResult();
        await Task.WhenAll(writers);

        for (int index = 0; index < count; index++)
            for (int file = 0; file < count; file++)
                Assert.Equal(new[] { (byte)index, (byte)file },
                    File.ReadAllBytes(Path.Combine(profile.Folder, $"writer-{index}", $"file-{file}.dat")));
        Assert.False(profile.SaveInProgress);
    }

    [Fact]
    public void OnlyTheAgreedHouseOpensInAManagedProfile()
    {
        using var game = SyntheticNeighborhoodScope.Create();
        foreach (var (house, guid) in new[] { (69, OwnerGuid), (56, VisitorGuid) }) MakeLot(game.WriteHouse(house, [guid]));
        var profile = Open();
        foreach (var file in Directory.EnumerateFiles(game.UserData, "*", SearchOption.AllDirectories))
        {
            var target = Path.Combine(profile.UserData, Path.GetRelativePath(game.UserData, file));
            Directory.CreateDirectory(Path.GetDirectoryName(target)!);
            File.Copy(file, target);
        }
        Assert.Equal([(6, 56), (13, 69)], profile.Households().Select(family => (family.Family, family.House)).Order());

        using var output = new MemoryStream();
        Neighborhoods.Current = 1;
        var engine = SimulationServer.Load(game.GameDir, Path.Combine(temp.FullName, "session"), profile.Folder, 0, new StreamWriter(output, new UTF8Encoding(false)) { AutoFlush = true });
        bool Do(object command)
        {
            output.SetLength(0);
            Neighborhoods.Current = 1;
            engine.Handle(JsonSerializer.Serialize(command));
            return Encoding.UTF8.GetString(output.ToArray()).Split('\n', StringSplitOptions.RemoveEmptyEntries).Select(line => JsonDocument.Parse(line).RootElement)
                .Single(line => line.GetProperty("type").GetString() == "response").GetProperty("ok").GetBoolean();
        }

        Assert.False(Do(new { id = "1", op = "openLot", house = 69 }));
        profile.Rules = new PluginProfileRules { OpenHouse = 69, BusyFamilies = new HashSet<int> { 6 }, BusyLots = new HashSet<int> { 56 } };
        Assert.False(Do(new { id = "2", op = "openLot", house = 56 }));
        Assert.True(Do(new { id = "3", op = "openLot", house = 69 }));
        var neighbor = engine.World!.Neighbors[1];
        Assert.True(engine.World.IsInUseElsewhere(neighbor));
        Assert.False(engine.World.CanAttendNightclub(neighbor));
        Assert.False(engine.World.IsInUseElsewhere(engine.World.Neighbors[2]));
        var age = neighbor.PersonData[(int)PersonData.PersonAge];
        neighbor.PersonData[(int)PersonData.PersonAge] = 9;
        Assert.False(engine.World.CanVisitAfterSchool(neighbor));
        profile.Rules = profile.Rules with { BusyFamilies = new HashSet<int>() };
        Assert.False(engine.World.IsInUseElsewhere(neighbor));
        Assert.True(engine.World.CanVisitAfterSchool(neighbor));
        neighbor.PersonData[(int)PersonData.PersonAge] = age;
        Assert.True(engine.World.CanAttendNightclub(neighbor));
        foreach (var command in new object[]
        {
            new { id = "4", op = "createHousehold", familyName = "New" }, new { id = "4", op = "load", slot = "manual" }, new { id = "4", op = "restoreBackup", backup = "x" },
            new { id = "4", op = "cheat", code = "rosebud" }, new { id = "4", op = "neighborhood", mode = 1, edit = "evict:69" }, new { id = "4", op = "neighborhood", mode = 1, neighborhood = 2 },
        })
            Assert.False(Do(command), command.ToString());
        Assert.True(Do(new { id = "5", op = "save", slot = "manual", lot = true }));
    }

    private static void MakeLot(string path)
    {
        var simi = new ChunkBuilder().U8(0).U8(0).U8(0).U8(0).S32(0x0e).Tag("IMIS");
        for (var index = 0; index < 0x10; index++) simi.S16(0);
        simi.U32(0).S32(0).S16(0).S32(0).S32(7).S32(0);
        var lot = new IffFile(File.ReadAllBytes(path), path).WithAddedChunk(ResourceType.Parse("SIMI"), 1, simi.ToArray());
        // An empty lot: no walls, no floors, every tile inside the boundary.
        foreach (var (id, size, fill) in new (ushort, int, byte)[] { (1, 1, 0), (2, 8, 0), (8, 1, 1), (11, 2, 0) })
            lot = lot.WithAddedChunk(ResourceType.Parse("Arry"), id, new ChunkBuilder().S16(0).S16(0).S32(64).S32(64).S32(size).U32(0).Raw(Enumerable.Repeat(fill, 64 * 64 * size).ToArray()).ToArray());
        File.WriteAllBytes(path, lot.Bytes.ToArray());
    }

    [Fact]
    public void RulesProtectVacationLots()
    {
        var rules = new PluginProfileRules { BusyLots = new HashSet<int> { 42, 7 }, ReservedLots = new HashSet<int> { 41, 42 } };
        Assert.Equal([true, false, false, true, false], new[] { 5, 7, 40, 41, 42 }.Select(rules.AllowsTravelTo));
        Assert.True(new PluginProfileRules { BusyFamilies = new HashSet<int> { 40000 } }.IsFamilyBusy(unchecked((short)40000)));
        static JsonElement Json(object value) => JsonSerializer.SerializeToElement(value);
        Assert.NotNull(rules.Refuse("cheat", Json(new { code = "help; rosebud" })));
        Assert.Null(rules.Refuse("cheat", Json(new { code = "help" })));
        Assert.Null((rules with { AllowCheats = true }).Refuse("cheat", Json(new { code = "rosebud" })));
    }

    [Fact]
    public void ManagedNeighborhoodsArentImportedOrRefreshed()
    {
        var profile = Open();
        Assert.True(ManagedProfiles.IsManaged(profile.Folder));
        Assert.True(ManagedProfiles.IsManagedFolder(profile.UserData));
        Assert.False(ManagedProfiles.IsManagedFolder(Path.Combine(temp.FullName, "player", "UserData")));
        Assert.False(ProfileBootstrap.EnsureNeighborhoodImported(temp.FullName, profile.Folder, 1));
    }

    // The host

    [Fact]
    public void ASessionSurvivesARestartAndExitsOnce()
    {
        var pack = Path.Combine(temp.FullName, "probe");
        Directory.CreateDirectory(Path.Combine(pack, "plugin"));
        Directory.CreateDirectory(Path.Combine(pack, "files"));
        var assembly = typeof(SessionProbe).Assembly.Location;
        File.Copy(assembly, Path.Combine(pack, "plugin", "Probe.dll"));
        File.WriteAllText(Path.Combine(pack, "pack.json"), $$"""
            { "schemaVersion": 1, "id": "test.probe", "name": "Probe", "version": "1.0.0", "baseGameVersion": "1.90", "dependencies": [], "overrides": [],
              "plugin": { "assembly": "plugin/Probe.dll", "clientEntryType": "{{typeof(SessionProbe).FullName}}", "apiVersion": 9, "stateVersion": 1 } }
            """);
        var game = ClientPluginSdkTests.CreateMinimalGameRoot(temp.FullName);
        var events = new List<string>();
        AppDomain.CurrentDomain.SetData(SessionProbe.Key, events);
        var data = Path.Combine(temp.FullName, "data");
        Directory.CreateDirectory(data);
        var content = new GameContent(game, [pack]);
        ModManager.TrustAllPlugins(content, data);

        var first = new ClientPluginHost(content, data);
        var session = Assert.Single(first.Sessions);
        session.Started = true;
        session.Tell("Tick", plugin => plugin.Tick());
        var second = new ClientPluginHost(new GameContent(game, [pack]), data, previous: first);
        first.Dispose();
        Assert.Same(session, Assert.Single(second.Sessions));
        session.Tell("Tick", plugin => plugin.Tick());
        Assert.Equal(["new", "tick 1", "tick 2"], events);

        // A mistake in a pack turns it off and never reaches the game.
        Assert.False(session.Ask("OnHouseChosen", plugin => plugin.OnHouseChosen(13)));
        Assert.Empty(second.Sessions);
        second.Dispose();

        events.Clear();
        var third = new ClientPluginHost(content, data);
        Assert.Single(third.Sessions).Started = true;
        third.Dispose();
        Assert.Equal(["new", "exit", "dispose"], events);
    }

    public sealed class SessionProbe : ISimsClientPlugin, IPluginSession
    {
        internal const string Key = "plumbob-session-probe";
        private int ticks;

        public SessionProbe() => Note("new");
        private static void Note(string text) => ((List<string>)AppDomain.CurrentDomain.GetData(Key)!).Add(text);
        public void Initialize(IClientPluginContext context) { }
        public void Start(IPluginSessionHost host) { }
        public void Tick() => Note($"tick {++ticks}");
        public bool OnHouseChosen(int house) => throw new InvalidOperationException("broken");
        public void Exit() => Note("exit");
        public void Dispose() => Note("dispose");
    }

    [Fact]
    public void APackCanCompareTheOtherPacksWithoutItself()
    {
        PackReport Report(string version, string hash, string otherHash) => new(1, "1.90", ["test.probe@" + version, "test.other@1.0.0"], "",
            [new("files/a.txt", "test.probe", ["test.probe"], false, 1, hash), new("files/b.txt", "test.other", ["test.other"], false, 1, otherHash)], [],
            Plugins: [new("test.probe", version, "plugin/Probe.dll", hash, "", 9, 1)]);
        var (packs, print) = Report("1.0.0", "aa", "cc").Without("test.probe");
        Assert.Equal(["test.other@1.0.0"], packs);
        Assert.Equal(print, Report("2.0.0", "bb", "cc").Without("test.probe").Fingerprint);
        Assert.NotEqual(print, Report("1.0.0", "aa", "dd").Without("test.probe").Fingerprint);
        Assert.Equal("", (Report("1.0.0", "aa", "cc") with { Packs = ["test.probe@1.0.0"] }).Without("test.probe").Fingerprint);
    }

    [Fact]
    public void KeysKeepTheirMeaning()
    {
        var press = PluginKeys.FromGame(new LiveController.Key.Character("v"), shift: false, shortcut: true, alt: false);
        Assert.Equal(new PluginKeyPress(PluginKey.Character, "v", false, true, false), press);
        Assert.Equal(new LiveController.Key.Character("v"), PluginKeys.ToGame(press));
        // Plain letters arrive as text, so a field mustn't also take them as keys.
        Assert.Null(PluginKeys.ToGame(press with { Shortcut = false }));
        Assert.Equal(new LiveController.Key.Home(), PluginKeys.ToGame(PluginKeys.FromGame(new LiveController.Key.Home(), true, false, false)));
    }
}
