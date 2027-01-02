# Stay with the player

[← Contributing](../../CONTRIBUTING.md#make-a-pack)

A client plugin normally starts again with every lot. With `IPluginSession` it starts once and stays until the game closes: on the neighborhood screen, on lots, and through every change between them. Use it for things that go beyond one lot, such as a chat, a soundtrack or a neighborhood your pack manages.

Set `"apiVersion": 9` in `pack.json`, and implement `IPluginSession` in the class named by `clientEntryType`.

```csharp
public sealed class Clock : ISimsClientPlugin, IPluginSession
{
    private IPluginSessionHost host = null!;

    public void Initialize(IClientPluginContext context) { }
    public void Dispose() { }

    public void Start(IPluginSessionHost session) => host = session;

    public void Draw(IPluginCanvas canvas)
    {
        if (!host.OnLot) return;
        var corner = new PluginUiRect(canvas.Free.X, canvas.Free.Y, 80, canvas.LineHeight + 8);
        canvas.Fill(corner, new(0, 0, 60), .6f);
        canvas.DrawText(DateTime.Now.ToShortTimeString(), corner, PluginColor.Text, PluginTextAlign.Center);
    }
}
```

Every member except `Start` has a default, so write only the ones you need. If one of them throws an exception, the pack is turned off until the game starts again.

## Threads

The game calls everything on its main thread, except `OnSaved`. Never wait there. Do slow work on a task, and use `Post` to come back:

```csharp
_ = Task.Run(async () =>
{
    var answer = await Ask();
    host.Post(() => host.ShowMessage("Hello", answer));
});
```

## Draw and take input

`Draw` runs over the finished picture of the lot or the map. `canvas.Free` is the space between the game’s own controls.

`OnKey`, `OnText`, `OnWheel` and the pointer methods come before the game. Return `true` to keep one from it. Return `true` from `Typing` while the player is writing, so that arrow keys don’t move the camera. Nothing arrives while one of the game’s dialogs is open.

`CreateTextField` gives you the game’s own text editing, with selection, clipboard and cursor.

## The neighborhood screen

| Member | What it’s for |
| :-- | :-- |
| `NeighborhoodButtons` | Adds a button to **Choose Neighborhood**. The window has room for two |
| `OnHouseChosen`, `OnTrip` | Lets you do something before a lot opens or a household leaves. Return `true`, then call `OpenLot` or `ContinueTrip` when you’re ready |
| `OnMapAction` | Replaces what a button at the top of the map does |
| `OnSaved`, `OnLotClosed` | Tells you which files a save wrote, and when a lot is completely closed |

## Neighborhoods of your own

`OpenProfile` gives your pack a neighborhood that’s separate from the player’s. Put files in it with `Commit`, set its `Rules`, then show it with `SwitchTo`. `SwitchBack` returns to the player’s own.

The simulation checks `PluginProfileRules` itself. By default nothing can be played, so name the house that’s open in `OpenHouse`.

To work with the player’s own neighborhoods, use `CopyNeighborhood` to copy the one that’s open and `InstallNeighborhood` to add a new one. Neither changes one that’s already there.

## Keep things

Write to `host.DataFolder`. Your `PackFolder` is only for reading, because an update replaces it.
