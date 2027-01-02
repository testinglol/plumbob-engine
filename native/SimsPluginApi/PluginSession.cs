namespace SimsNative.Plugins;

public readonly record struct PluginUiPoint(double X, double Y);

/// <summary>A button on the neighborhood screen that changes something or leaves the map.</summary>
public enum PluginMapAction { ChooseNeighborhood, Mods, Rezone, Bulldoze, ImportFamily, SelectFamily }

public enum PluginSound { Click, Error }

public enum PluginKey { Character, Escape, Enter, Backspace, Delete, Tab, Left, Right, Up, Down, PageUp, PageDown, Home, End, Function }

/// <summary>
/// <see cref="Text"/> is the character for <see cref="PluginKey.Character"/>, or the number of a function key.
/// <see cref="Shortcut"/> is true while Ctrl, or Command on a Mac, is held.
/// </summary>
public readonly record struct PluginKeyPress(PluginKey Key, string Text, bool Shift, bool Shortcut, bool Alt);

/// <summary>A button a session adds to the Choose Neighborhood window.</summary>
public sealed record PluginNeighborhoodButton(string Id, string Label, string Tooltip);

/// <summary>Files a save wrote and deleted, as full paths.</summary>
public sealed record PluginSave(IReadOnlyCollection<string> Written, IReadOnlyCollection<string> Deleted);

/// <summary>
/// What decides which objects this copy of the game knows. <see cref="Packs"/> lists the other enabled packs, and
/// <see cref="PackFingerprint"/> changes with their files and load order. The pack that's asking is left out, so two
/// versions of it can still compare the rest. <see cref="DisabledDownloadFolders"/> are folders directly inside Downloads.
/// </summary>
public sealed record PluginGameContent(string EngineVersion, string GameFolder, IReadOnlyList<string> Packs, string PackFingerprint,
    IReadOnlyList<string> DisabledDownloadFolders);

/// <summary>
/// API version 9: implement this beside <see cref="ISimsClientPlugin"/> to keep working from the moment the game starts
/// until it closes, on lots and on the neighborhood screen alike. One instance lasts through changes of lot, neighborhood
/// and profile. Everything is called on the main thread except <see cref="OnSaved"/>, so never wait here: do slow work on
/// a task and come back with <see cref="IPluginSessionHost.Post"/>.
/// </summary>
public interface IPluginSession
{
    void Start(IPluginSessionHost host);

    /// <summary>Called for every frame, before it's drawn.</summary>
    void Tick() { }

    /// <summary>Draws over the lot or the map. Not called while the game is loading.</summary>
    void Draw(IPluginCanvas canvas) { }

    /// <summary>
    /// The game closed the lot and finished writing. This is the one call that may wait, for up to 20 seconds, to hand
    /// over the last save.
    /// </summary>
    void Exit() { }

    // Input. Return true to keep it from the game. Dialogs come first, so nothing arrives while one is open.

    /// <summary>True while the session is being typed into. Arrow keys then don't move the camera.</summary>
    bool Typing => false;
    bool OnKey(PluginKeyPress key) => false;
    bool OnText(string text) => false;
    bool OnWheel(PluginUiPoint at, float notches) => false;
    bool OnPointerDown(PluginUiPoint at, bool shift) => false;
    /// <summary>Null when the pointer left the window.</summary>
    bool OnPointerMoved(PluginUiPoint? at) => false;
    /// <summary>Only called when this session kept the press.</summary>
    void OnPointerUp(PluginUiPoint at) { }

    // The neighborhood screen

    /// <summary>Added to the Choose Neighborhood window, which has room for two.</summary>
    IReadOnlyList<PluginNeighborhoodButton> NeighborhoodButtons => [];
    void OnNeighborhoodButton(string id) { }

    /// <summary>The player chose a house to play. Return true to handle it, perhaps by calling <see cref="IPluginSessionHost.OpenLot"/> later.</summary>
    bool OnHouseChosen(int house) => false;

    /// <summary>Return true to replace what the button does.</summary>
    bool OnMapAction(PluginMapAction action) => false;

    /// <summary>The household is about to leave for another lot. Return true to hold the trip, then finish it with <see cref="IPluginSessionHost.ContinueTrip"/>.</summary>
    bool OnTrip(int house) => false;

    /// <summary>Files were dropped on the window. Return true to ignore them.</summary>
    bool OnFilesDropped() => false;

    // Saves

    /// <summary>A lot was closed and everything about it has been written.</summary>
    void OnLotClosed() { }

    /// <summary>The simulation called off a trip because of <see cref="PluginProfileRules"/>.</summary>
    void OnTripRefused(int house) { }

    /// <summary>A save is safely on disk. Called on whichever thread wrote it.</summary>
    void OnSaved(PluginSave save) { }
}

/// <summary>API version 9: what the game does for an <see cref="IPluginSession"/>. Call it on the main thread unless noted.</summary>
public interface IPluginSessionHost
{
    /// <summary>The pack's own folder, for reading.</summary>
    string PackFolder { get; }

    /// <summary>A folder for anything the pack wants to keep, such as settings. Nothing else uses it.</summary>
    string DataFolder { get; }

    PluginGameContent GameContent { get; }

    /// <summary>One of <see cref="IPluginContext.LanguageCode"/>.</summary>
    int LanguageCode { get; }

    /// <summary>Runs an action on the main thread soon. Safe from any thread.</summary>
    void Post(Action action);

    /// <summary>Safe from any thread.</summary>
    void Log(string message);

    void PlaySound(PluginSound sound);

    IPluginTextField CreateTextField(int maxLength);

    // What's on screen

    /// <summary>The neighborhood screen is up. Something may still be open over it.</summary>
    bool OnMap { get; }

    /// <summary>A lot is up.</summary>
    bool OnLot { get; }

    /// <summary>The neighborhood screen is up with nothing loading, closing or open over it.</summary>
    bool MapIdle { get; }

    /// <summary>False while the lot can't be saved, such as during the tutorial.</summary>
    bool CanSave { get; }

    /// <summary>The managed profile being played, or null in the player's own neighborhoods.</summary>
    IPluginProfile? Profile { get; }

    // Dialogs. Each waits for the one before it.

    void ShowMessage(string title, string message, Action? closed = null);
    void Ask(string title, string message, string yes, string no, Action<bool> answered);

    /// <summary>Shows a message without buttons until the result is disposed. It doesn't wait for other dialogs.</summary>
    IDisposable ShowProgress(string title, string message);

    // Playing

    /// <summary>Asks the map to open a house, as if the player chose it. Doesn't call <see cref="IPluginSession.OnHouseChosen"/>.</summary>
    void OpenLot(int house);

    /// <summary>Goes on with a trip that <see cref="IPluginSession.OnTrip"/> held.</summary>
    void ContinueTrip(int house);

    /// <summary>Reads the neighborhood from disk again.</summary>
    void ReloadMap(Action? done = null, Action? failed = null);

    void ReturnToMap(bool save);

    /// <summary>Saves the lot. The result is whether that worked.</summary>
    void Save(Action<bool> done);

    // Neighborhoods

    /// <summary>
    /// Opens this pack's own profile, creating it the first time. This doesn't show it: put a neighborhood in it, then
    /// call <see cref="SwitchTo"/>. Safe from any thread.
    /// </summary>
    /// <param name="name">Letters, digits and hyphens, up to 32 of them.</param>
    IPluginProfile OpenProfile(string name);

    /// <summary>Every profile this pack has, in no particular order. Safe from any thread.</summary>
    IReadOnlyList<IPluginProfile> Profiles();

    /// <summary>Plays a managed profile. The player's preferences come along.</summary>
    void SwitchTo(IPluginProfile profile);

    /// <summary>Goes back to the player's own neighborhood.</summary>
    void SwitchBack();

    /// <summary>The name of the player's own neighborhood that's open, or was before <see cref="SwitchTo"/>.</summary>
    string NeighborhoodName { get; }

    /// <summary>
    /// Copies the player's own neighborhood into a new folder. Only while <see cref="MapIdle"/>, so no lot is half saved.
    /// </summary>
    void CopyNeighborhood(string targetFolder);

    /// <summary>
    /// Adds a copy of a neighborhood folder to the player's own neighborhoods and returns its name there. Checks it the
    /// same way as a folder the player drops on the window. Safe from any thread.
    /// </summary>
    /// <exception cref="InvalidDataException">Something in the folder is missing or damaged. The message is for the player.</exception>
    string InstallNeighborhood(string folder, string name);
}

public enum PluginTextAlign { Left, Center, Right }

public readonly record struct PluginColor(byte R, byte G, byte B, byte A = 255)
{
    public static PluginColor Text => new(195, 205, 205);
    public static PluginColor Bright => new(255, 255, 255);
    public static PluginColor Muted => new(142, 154, 192);
}

/// <summary>
/// API version 9: draws for an <see cref="IPluginSession"/> with the game's own font and controls. Positions are in the
/// same units as the game's dialogs, and pointer positions match them.
/// </summary>
public interface IPluginCanvas
{
    double Width { get; }
    double Height { get; }

    /// <summary>True over a lot, false over the map.</summary>
    bool OnLot { get; }

    /// <summary>The part of the screen between the game's own controls: below the queued actions or the map's top bar, and above the control panel.</summary>
    PluginUiRect Free { get; }

    int LineHeight { get; }

    double TextWidth(string text);

    /// <summary>Splits text into lines. A word that doesn't fit on a line of its own is broken.</summary>
    IReadOnlyList<string> Wrap(string text, double width);

    /// <summary>Draws one line, centered vertically. Text that doesn't fit ends in an ellipsis.</summary>
    void DrawText(string text, PluginUiRect area, PluginColor color, PluginTextAlign align = PluginTextAlign.Left, float opacity = 1);

    void Fill(PluginUiRect area, PluginColor color, float opacity = 1);

    /// <summary>The background of a classic window.</summary>
    void DrawPanel(PluginUiRect area);

    void DrawButton(PluginUiRect area, string label, bool hovered = false, bool pressed = false, bool disabled = false);

    /// <summary>A sunken box with a text field in it.</summary>
    void DrawTextField(IPluginTextField field, PluginUiRect area, bool focused, string placeholder = "");

    /// <summary>A tooltip centered above a place, moved as needed to stay on screen. May have several lines.</summary>
    void DrawTooltip(string text, double x, double y);

    /// <summary>Where a house is on the map, or null when it isn't on screen.</summary>
    PluginUiRect? HouseRect(int house);
}

/// <summary>API version 9: one line of text being edited, with the selection, clipboard and cursor of the game's own fields.</summary>
public interface IPluginTextField
{
    string Text { get; set; }
    void Insert(string text);
    bool Press(PluginKeyPress key);
    bool Dragging { get; }
    void PointerDown(PluginUiPoint at, PluginUiRect area, bool extend);
    void PointerMoved(PluginUiPoint at, PluginUiRect area);
    void PointerUp(PluginUiPoint at, PluginUiRect area);
}
