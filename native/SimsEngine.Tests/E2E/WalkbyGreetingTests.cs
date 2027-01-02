using System.Text.Json;
using SimsEngine.Simulation;
using SimsSDL.Core;
using Xunit;

namespace SimsEngine.Tests.E2E;

public sealed class WalkbyGreetingTests
{
    [Fact]
    public void GreetStopsAWalkbyAndWelcomesThemOntoTheLot()
    {
        using var profile = E2EHarness.CreateIsolatedProfile(E2EHarness.RequireGameDir(5), 5, 7);
        using var server = E2EHarness.StartServer(profile, house: 5);
        var world = server.World!;
        var actor = world.WalkOrder.OfType<XPerson>().First(p => p[PersonData.PersonType] == 0 &&
            p[PersonData.FamilyNumber] == world.NeighborhoodFamilies!.ActiveFamilyNumber);
        Request("selectSim", new { objectID = actor.Id });
        Request("freeWill", new { enabled = false });
        Request("cheat", new { code = "set_hour 12 0" });

        XPerson? pedestrian = null;
        for (var tick = 0; tick < 7200 && pedestrian == null; tick++)
        {
            server.BatchRun(1);
            if (world.DialogRecords.FirstOrDefault(d => d.Visible && d.Blocking && d.State < 2) is { } dialog)
                Request("dialogResponse", new { token = dialog.Token, code = 0, text = "" });
            foreach (var sim in world.WalkOrder.OfType<XPerson>())
            {
                if (sim[PersonData.PersonType] != 1 || sim[PersonData.GreetStatus] != 0 ||
                    sim.NativeRoute is not { OwnerFrame.TreeId: 4117 } route) continue;
                var distance = Math.Abs(sim.Position.X - route.Destination.X) + Math.Abs(sim.Position.Y - route.Destination.Y);
                if (distance is <= 1 or > 12) continue;
                var menu = Request("menu", new { objectID = sim.Id }).Deserialize<SimInteraction[]>()!;
                if (menu.FirstOrDefault(item => item.Name == "Greet") is not { } greet) continue;

                pedestrian = sim;
                Request("interact", greet.InteractParameters(sim.Id));
                break;
            }
        }

        Assert.NotNull(pedestrian);
        for (var tick = 0; tick < 1800 && ReferenceEquals(world.ObjectById(pedestrian.Id), pedestrian) &&
            pedestrian[PersonData.GreetStatus] == 0; tick++)
            server.BatchRun(1);

        Assert.Same(pedestrian, world.ObjectById(pedestrian.Id));
        Assert.Equal(1, pedestrian[PersonData.GreetStatus]);

        JsonElement Request(string operation, object args)
        {
            var response = server.HandleJson(operation, args);
            Assert.True(response.GetProperty("ok").GetBoolean(), response.ToString());
            return response.GetProperty("result");
        }
    }
}
