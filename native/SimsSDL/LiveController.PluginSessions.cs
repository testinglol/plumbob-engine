using SimsNative.Plugins;
using SimsSDL.Client;

namespace SimsSDL;

// Packs that keep working across lots, the neighborhood screen and profiles. See IPluginSession.
internal sealed partial class LiveController
{
    private readonly Queue<Action> _sessionDialogs = new();
    private PluginCanvas? _sessionCanvas;
    private ClientPluginHost.Session? _sessionPress;
    private (PluginProfile Profile, string Home, int Neighborhood)? _managed;
    private string? _sessionLotClosing;
    private bool _continuingTrip;
    private bool _followingSaves;

    private IReadOnlyList<ClientPluginHost.Session> Sessions => _clientPlugins?.Sessions ?? [];
    private string HomeProfile => _managed?.Home ?? Options.Profile;
    private bool SessionsVisible => !Ui.Loading && (Ui.Neighborhood is not null || Ui.ShowsLot);
    private bool SessionTyping => SessionsVisible && !HasBlockingDialog && Sessions.Any(session => session.Ask("Typing", plugin => plugin.Typing));

    private void StartSessions()
    {
        foreach (var session in Sessions.Where(session => !session.Started))
        {
            session.Started = true;
            session.Tell("Start", plugin => plugin.Start(new SessionHost(this, session)));
        }
        if (Sessions.Count == 0 || _followingSaves) return;
        _followingSaves = true;
        SimsSimulation.AtomicSaveCommitter.Committed += OnSessionSave;
    }

    private void StopFollowingSaves()
    {
        if (!_followingSaves) return;
        _followingSaves = false;
        SimsSimulation.AtomicSaveCommitter.Committed -= OnSessionSave;
    }

    private void OnSessionSave(string root, IReadOnlyCollection<string> written, IReadOnlyCollection<string> deleted)
    {
        if (PluginProfile.IsCommitting) return;
        var save = new PluginSave(written, deleted);
        foreach (var session in Sessions) session.Tell("OnSaved", plugin => plugin.OnSaved(save));
    }

    private void TickSessions()
    {
        if (Sessions.Count == 0 && _managed is null) return;
        if (_managed is { } managed && !Sessions.Any(session => session.Profile == managed.Profile))
        {
            // The pack failed or was turned off. Nobody is left to look after its neighborhood.
            LeaveManagedProfile();
            return;
        }
        Ui.DrawSessions = DrawSessions;
        if (_sessionDialogs.Count > 0 && Ui.GameDialog is null && SessionsVisible) _sessionDialogs.Dequeue()();
        foreach (var session in Sessions) session.Tell("Tick", static plugin => plugin.Tick());
    }

    private IReadOnlyList<OriginalGameplayOverlay.Part> DrawSessions()
    {
        if (!SessionsVisible || Sessions.Count == 0) return [];
        if (_sessionCanvas is not { } canvas || _sessionCanvasFont != Ui.Font)
            (_sessionCanvas, _sessionCanvasFont) = (canvas = new PluginCanvas(Ui.Font, Ui.Device), Ui.Font);
        var map = Ui.ShowsLot ? null : Ui.Neighborhood;
        double scale = OverlayScale;
        canvas.Begin(OverlayLogicalCanvas, map is null, map is null ? 0 : map.BannerBottom(_canvas, Renderer.UIScale) / scale,
            map is null ? null : house => map.HouseRect(house, _canvas, Renderer.UIScale) is { } rect
                ? new CGRect(rect.X / scale, rect.Y / scale, rect.Width / scale, rect.Height / scale) : null);
        foreach (var session in Sessions) session.Tell("Draw", plugin => plugin.Draw(canvas));
        return canvas.End();
    }

    private SimsBitmapFont? _sessionCanvasFont;

    // Input

    private PluginUiPoint SessionPoint(CGPoint point)
    {
        var local = OverlayLocal(point);
        return new(local.X, local.Y);
    }

    private bool SessionsTake(string what, Func<IPluginSession, bool> offer) =>
        SessionsVisible && !HasBlockingDialog && Sessions.Any(session => session.Ask(what, offer));

    private bool SessionKey(Key key, ushort modifiers)
    {
        if (Sessions.Count == 0 || Ui.HelpVisible) return false;
        if (!SessionTyping && (GameAcceptsText || Ui.Album.Visible || PrimaryGesture)) return false;
        var press = PluginKeys.FromGame(key, (modifiers & SDL_KMOD_SHIFT) != 0, (modifiers & (SDL_KMOD_CTRL | SDL_KMOD_GUI)) != 0, (modifiers & SDL_KMOD_ALT) != 0);
        return SessionsTake("OnKey", plugin => plugin.OnKey(press));
    }

    private bool SessionText(string text) => SessionTyping && SessionsTake("OnText", plugin => plugin.OnText(text));

    private bool SessionWheel(float notches) =>
        Pointer is { } at && SessionsTake("OnWheel", plugin => plugin.OnWheel(SessionPoint(at), notches));

    private bool SessionPress(CGPoint point, bool shift)
    {
        _sessionPress = null;
        if (!SessionsVisible || HasBlockingDialog) return false;
        _sessionPress = Sessions.FirstOrDefault(session => session.Ask("OnPointerDown", plugin => plugin.OnPointerDown(SessionPoint(point), shift)));
        return _sessionPress is not null;
    }

    private bool SessionHover(CGPoint point) =>
        SessionsTake("OnPointerMoved", plugin => plugin.OnPointerMoved(SessionPoint(point)));

    private void SessionPointerLeft()
    {
        foreach (var session in Sessions) session.Ask("OnPointerMoved", static plugin => plugin.OnPointerMoved(null));
    }

    private bool SessionRelease(CGPoint point)
    {
        if (_sessionPress is not { } session) return false;
        _sessionPress = null;
        session.Tell("OnPointerUp", plugin => plugin.OnPointerUp(SessionPoint(point)));
        return true;
    }

    // The neighborhood screen

    private bool SessionsChooseHouse(int house) => Sessions.Any(session => session.Ask("OnHouseChosen", plugin => plugin.OnHouseChosen(house)));

    private bool SessionsHoldTrip(int house) =>
        house > 0 && !_continuingTrip && Sessions.Any(session => session.Ask("OnTrip", plugin => plugin.OnTrip(house)));

    private bool SessionsTakeMapAction(BannerAction action)
    {
        PluginMapAction? offered = action switch
        {
            BannerAction.Neighborhoods => PluginMapAction.ChooseNeighborhood,
            BannerAction.Mods => PluginMapAction.Mods,
            BannerAction.Rezone => PluginMapAction.Rezone,
            BannerAction.Bulldoze => PluginMapAction.Bulldoze,
            BannerAction.ImportFamily => PluginMapAction.ImportFamily,
            BannerAction.SelectFamily => PluginMapAction.SelectFamily,
            _ => null,
        };
        return offered is { } which && Sessions.Any(session => session.Ask("OnMapAction", plugin => plugin.OnMapAction(which)));
    }

    private bool SessionsIgnoreFiles() => Sessions.Any(session => session.Ask("OnFilesDropped", static plugin => plugin.OnFilesDropped()));

    private IReadOnlyList<OriginalSavesOverlay.PackButton> SessionNeighborhoodButtons()
    {
        var buttons = new List<OriginalSavesOverlay.PackButton>();
        foreach (var session in Sessions)
            session.Tell("NeighborhoodButtons", plugin => buttons.AddRange(plugin.NeighborhoodButtons.Select(button => new OriginalSavesOverlay.PackButton(session.PackId, button))));
        return buttons;
    }

    private void PressSessionNeighborhoodButton(string packId, string id) =>
        Sessions.FirstOrDefault(session => session.PackId == packId)?.Tell("OnNeighborhoodButton", plugin => plugin.OnNeighborhoodButton(id));

    private void NoteSessionEvent(string? type, string? id, int? house)
    {
        if (type == "response" && id is not null && id == _sessionLotClosing)
        {
            _sessionLotClosing = null;
            foreach (var session in Sessions) session.Tell("OnLotClosed", static plugin => plugin.OnLotClosed());
        }
        if (type == "managedTravelRefused" && house is { } number)
            foreach (var session in Sessions) session.Tell("OnTripRefused", plugin => plugin.OnTripRefused(number));
    }

    private bool SessionMapIdle => Ui.Neighborhood is not null && !Ui.Loading && !_loadingNeighborhood && !_editingNeighborhood && !_openingNeighborhoodLot && !_switchingLot
        && (_currentHouse ?? 0) == 0 && _sessionLotClosing is null && _activeNeighborhoodDialog is null && Ui.GameDialog is null && _bridgeConnected;

    // Profiles

    private void EnterManagedProfile(ClientPluginHost.Session session, PluginProfile profile)
    {
        if (_managed is { } current)
        {
            if (current.Profile.Id == profile.Id) return;
            throw new InvalidOperationException("Leave the current profile first.");
        }
        _managed = (profile, Options.Profile, _currentNeighborhood);
        session.Profile = profile;
        CopySettings(Options.Profile, profile.Id);
        OpenProfile(profile.Id, neighborhood: 1);
    }

    private void LeaveManagedProfile()
    {
        if (_managed is not { } managed) return;
        _managed = null;
        foreach (var session in Sessions.Where(session => session.Profile == managed.Profile)) session.Profile = null;
        OpenProfile(managed.Home, managed.Neighborhood);
    }

    // Volume and other preferences live in each profile. A player expects theirs to come along.
    private void CopySettings(string from, string to)
    {
        try
        {
            string dataRoot = Options.DataRoot ?? Workspace;
            var source = Path.Combine(SimulationHost.ProfileDirectory(dataRoot, from), "Settings");
            var target = Path.Combine(SimulationHost.ProfileDirectory(dataRoot, to), "Settings");
            if (!Directory.Exists(source)) return;
            Directory.CreateDirectory(target);
            foreach (var file in Directory.EnumerateFiles(source))
                if (Path.GetFileName(file) is not ("current-neighborhood.txt" or "deleted-neighborhoods.json"))
                    File.Copy(file, Path.Combine(target, Path.GetFileName(file)), overwrite: true);
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException) { AppLog.Warn($"Couldn't copy settings: {error.Message}"); }
    }

    // Starts the simulation again on another profile, the same way changing mods does.
    private void OpenProfile(string profile, int neighborhood)
    {
        _neighborhoodLoadGeneration++;
        StopFrontendAudio();
        _audio?.Close();
        _audio = null;
        if (Bridge is { } old)
        {
            Bridge = null;
            _bridgeConnected = false;
            _daemonWarmedUp = false;
            old.Stop(save: false);
            _ = Task.Run(() => old.WaitForExit(5));
        }
        CancelPendingDaemonContinuations(new OperationCanceledException());
        _loadingNeighborhood = _editingNeighborhood = _openingNeighborhoodLot = _switchingLot = false;
        _activeNeighborhoodDialog = null;
        _pendingNeighborhood = null;
        _sessionLotClosing = null;
        Options.Profile = profile;
        Options.Neighborhood = _currentNeighborhood = neighborhood;
        _discordTown = null;
        NeighborhoodExport.InvalidateCache();
        Ui = new LiveUI(Content);
        LoadPlayOptions();
        ResolvePluginTrust(Options.DataRoot ?? Workspace, allowInteractivePrompt: false);
        StartWarmDaemon();
    }

    private sealed class SessionHost(LiveController game, ClientPluginHost.Session session) : IPluginSessionHost
    {
        private readonly string dataRoot = game.Options.DataRoot ?? game.Workspace;

        public string PackFolder => session.PackFolder;

        public string DataFolder
        {
            get
            {
                var folder = Path.Combine(dataRoot, "runtime", "pack-data", session.PackId);
                Directory.CreateDirectory(folder);
                return folder;
            }
        }

        public PluginGameContent GameContent
        {
            get
            {
                var content = game.Content;
                var (names, fingerprint) = content.Packs.Report().Without(session.PackId);
                return new(ClientUpdater.GetCurrentVersion().Display, content.Root, names, fingerprint, content.DisabledDownloadFolders);
            }
        }

        public int LanguageCode => game.Content.Language.Code;
        private byte Language => (byte)game.Content.Language.Code;

        public void Post(Action action) => MainThreadDispatcher.Post(() => session.Tell("Post", _ => action()));
        public void Log(string message) => AppLog.Info($"[{session.PackId}] {message}");
        public void PlaySound(PluginSound sound) => game.PlayUISound(sound == PluginSound.Error ? "ui_nhood_error" : "ui_click");
        public IPluginTextField CreateTextField(int maxLength) => new PluginTextField(game.Ui.Font, game.Ui.Device, maxLength);

        public bool OnMap => game.Ui.Neighborhood is not null && !game.Ui.ShowsLot && !game.Ui.Loading;
        public bool OnLot => game.Ui.ShowsLot && !game.Ui.Loading;
        public bool MapIdle => game.SessionMapIdle;
        public bool CanSave => game.HasActiveLot && !game.LotSaveDisabled;
        public IPluginProfile? Profile => session.Profile;

        public void ShowMessage(string title, string message, Action? closed) => game._sessionDialogs.Enqueue(() =>
            game.PresentLocalFeedback(title, message, _ => { if (closed is not null) session.Tell("ShowMessage", _ => closed()); }));

        public void Ask(string title, string message, string yes, string no, Action<bool> answered) => game._sessionDialogs.Enqueue(() =>
            game.PresentLocalConfirmation(title, message, yes, no, response: code => session.Tell("Ask", _ => answered(code == 0))));

        public IDisposable ShowProgress(string title, string message) => new Progress(game, game.PresentLocalProgress(title, message));

        public void OpenLot(int house) => game.OpenNeighborhoodHouse(house, createHousehold: false);

        public void ContinueTrip(int house)
        {
            game._continuingTrip = true;
            try { game.RespondToNeighborhood(house); }
            finally { game._continuingTrip = false; }
        }

        public void ReloadMap(Action? done, Action? failed)
        {
            NeighborhoodExport.InvalidateCache();
            game.ReloadNeighborhood(edit: null, mode: game.Ui.Neighborhood?.Mode ?? 1, forceReload: true,
                completion: () => session.Tell("ReloadMap", _ => done?.Invoke()), failure: () => session.Tell("ReloadMap", _ => failed?.Invoke()));
        }

        public void ReturnToMap(bool save) => game.ReturnToNeighborhood(saving: save && CanSave);
        public void Save(Action<bool> done) => game.SendSaveRequest(saved => session.Tell("Save", _ => done(saved)));

        public IPluginProfile OpenProfile(string name) => PluginProfile.Open(dataRoot, session.PackId, name, Language);
        public IReadOnlyList<IPluginProfile> Profiles() => PluginProfile.All(dataRoot, session.PackId, Language);

        public void SwitchTo(IPluginProfile profile) =>
            game.EnterManagedProfile(session, profile as PluginProfile ?? throw new ArgumentException("Use a profile from OpenProfile.", nameof(profile)));

        public void SwitchBack()
        {
            if (session.Profile is not null) game.LeaveManagedProfile();
        }

        private (string Profile, int Neighborhood) Home => game._managed is { } managed ? (managed.Home, managed.Neighborhood) : (game.Options.Profile, game._currentNeighborhood);

        public string NeighborhoodName => SaveManager.NeighborhoodName(game.Options.Game ?? game.Content.Root, dataRoot, Home.Profile, Home.Neighborhood);

        public void CopyNeighborhood(string targetFolder)
        {
            if (game._managed is not null || !MapIdle) throw new InvalidOperationException("The player’s own neighborhood has to be open, with nothing loading.");
            SaveManager.CopyNeighborhood(dataRoot, Home.Profile, Home.Neighborhood, targetFolder);
        }

        public string InstallNeighborhood(string folder, string name)
        {
            try
            {
                return (SaveManager.TryImportNeighborhood(game.Options.Game ?? game.Content.Root, dataRoot, game.HomeProfile, folder, name)
                    ?? throw new InvalidDataException("That folder doesn’t have a neighborhood in it.")).Name;
            }
            catch (Exception error) when (error is SimsEngine.Formats.ResourceFormatException or ContentError or JsonException)
            {
                throw new InvalidDataException("The neighborhood couldn’t be read.", error);
            }
        }
    }

    private sealed class Progress(LiveController game, OriginalDialogOverlay? dialog) : IDisposable
    {
        public void Dispose()
        {
            if (dialog is null || !ReferenceEquals(game.Ui.GameDialog, dialog)) return;
            game.Ui.GameDialog = null;
            game._localDialogToken = null;
            game._localDialogResponse = null;
        }
    }
}
