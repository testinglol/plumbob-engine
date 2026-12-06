using System.Numerics;
using SimsEngine.Character;
using SimsEngine.Content;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsSimulation;

namespace SimsEngine.Tests;

public sealed class AvatarHeadFallbackTests
{
    [Fact]
    public void MissingHeadIsLeftOutWhenTheBodySuitCarriesItsOwnHead()
    {
        var tempGameDir = Path.Combine(Path.GetTempPath(), $"sims-head-fallback-{Guid.NewGuid():N}");
        var skinsDir = Path.Combine(tempGameDir, "GameData", "Skins");
        Directory.CreateDirectory(skinsDir);
        try
        {
            var skeleton = new Skeleton("adult",
            [
                new Bone("ROOT", "NULL", [], new Vector3(0f, 3f, 0f), Quaternion.Identity, [0, 0, 0], [0f, 0f]),
                new Bone("PELVIS", "ROOT", [], Vector3.Zero, Quaternion.Identity, [0, 0, 0], [0f, 0f]),
                new Bone("HEAD", "PELVIS", [], new Vector3(0f, 1f, 0f), Quaternion.Identity, [0, 0, 0], [0f, 0f]),
            ]);
            Appearance[] appearances =
            [
                new Appearance("racoon", [0, 0],
                [
                    new Binding("PELVIS", "xskin-racoon-PELVIS-DOGBODY", [0, 0]),
                    new Binding("HEAD", "xskin-racoon-HEAD-DOGBODY-HEAD", [0, 0]),
                ]),
                new Appearance("c001fa_test", [0, 0],
                [
                    new Binding("HEAD", "xskin-c001fa_test-HEAD-HEAD", [0, 0]),
                ]),
            ];
            using (var cmxStream = File.Create(Path.Combine(skinsDir, "test-heads.cmx")))
                AnimationAuthor.WriteCharacterContainer(cmxStream, [skeleton], appearances, [], cmx: true);

            WriteMesh(skinsDir, "xskin-racoon-PELVIS-DOGBODY", "racoon", "PELVIS");
            WriteMesh(skinsDir, "xskin-racoon-HEAD-DOGBODY-HEAD", "racoon", "HEAD");
            WriteMesh(skinsDir, "xskin-c001fa_test-HEAD-HEAD", "c001fa_test", "HEAD");
            File.WriteAllBytes(Path.Combine(skinsDir, "racoon.bmp"), OutfitAuthor.WriteBitmap(4, 4, new byte[4 * 4 * 4]));
            File.WriteAllBytes(Path.Combine(skinsDir, "c001fa_test.bmp"), OutfitAuthor.WriteBitmap(2, 2, new byte[2 * 2 * 4]));

            var geometry = AvatarSceneGeometry.For(tempGameDir, new ObjectRegistry());
            var raccoon = new XPerson(1, PrimitiveTestWorld.Definition(XPerson.PersonType))
            {
                SavedCharacter = new PersonCharacter(0, 0,
                    [("racoon", "racoon"), ("NONE", ""), ("NONE", ""), ("NONE", ""), ("doghead01", "doghead")],
                    [], [], null, []),
                Position = new ObjectPosition(0x20, 0x20, 1),
            };

            var parts = geometry.Build(raccoon, 1, 0, (_, _) => 0f, new LotCamera(0, 64, 64));

            Assert.Equal(2, parts.Count);
            Assert.All(parts, part => Assert.Equal(4, part.Width));
        }
        finally
        {
            if (Directory.Exists(tempGameDir))
                Directory.Delete(tempGameDir, recursive: true);
        }
    }

    private static void WriteMesh(string skinsDir, string name, string texture, string bone)
    {
        var mesh = new Mesh(
            name,
            texture,
            [bone],
            [new MeshFace(0, 1, 2)],
            [new MeshBinding(0, -1, 0, -1, 0)],
            [new Vector2(0f, 0f), new Vector2(1f, 0f), new Vector2(0f, 1f)],
            [],
            [
                new MeshVertex(Vector3.Zero, Vector3.UnitY),
                new MeshVertex(new Vector3(0.2f, 0f, 0f), Vector3.UnitY),
                new MeshVertex(new Vector3(0f, 0.2f, 0f), Vector3.UnitY),
            ]);
        File.WriteAllBytes(Path.Combine(skinsDir, name + ".skn"), OutfitMesh.Write(mesh));
    }
}
