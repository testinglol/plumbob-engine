using System.Text;
using SimsEngine.Content;
using SimsEngine.Formats;

namespace SimsEngine.Tests;

public sealed class LooseOverrideTests : IDisposable
{
    private readonly string game = Path.Combine(Path.GetTempPath(), "plumbob-loose-" + Guid.NewGuid().ToString("N"));

    [Fact]
    public void LooseIffBeatsTheArchiveInItsOwnFolderWhateverTheName()
    {
        const uint guid = 0x0BAD_F00D;
        var objects = Directory.CreateDirectory(Path.Combine(game, "GameData", "Objects")).FullName;
        File.WriteAllBytes(Path.Combine(objects, "Objects.far"), Far(("Original.iff", ObjectFile(guid))));
        var fix = Path.Combine(objects, "AaaFix.iff");
        File.WriteAllBytes(fix, ObjectFile(guid));

        var registry = ObjectRegistry.Scan(game);

        Assert.Equal(fix, registry.ByGuid[guid].Source);
    }

    [Fact]
    public void LooseIffInGameDataBeatsALaterExpansionArchive()
    {
        const uint guid = 0x0FA3_E000;
        var objects = Directory.CreateDirectory(Path.Combine(game, "GameData", "Objects")).FullName;
        var expansion = Directory.CreateDirectory(Path.Combine(game, "ExpansionPack7")).FullName;
        File.WriteAllBytes(Path.Combine(objects, "Objects.far"), Far(("Chair.iff", ObjectFile(0x0C4A_1200))));
        File.WriteAllBytes(Path.Combine(expansion, "ExpansionPack7.far"), Far(("Wand.iff", ObjectFile(guid))));
        var fix = Path.Combine(objects, "WandFix.iff");
        File.WriteAllBytes(fix, ObjectFile(guid));

        var registry = ObjectRegistry.Scan(game);

        Assert.Equal(fix, registry.ByGuid[guid].Source);
    }

    public void Dispose()
    {
        if (Directory.Exists(game)) Directory.Delete(game, recursive: true);
    }

    private static byte[] ObjectFile(uint guid)
    {
        var fields = new ushort[81];
        fields[(int)ObjdField.Guid1] = unchecked((ushort)guid);
        fields[(int)ObjdField.Guid2] = unchecked((ushort)(guid >> 16));
        var definition = new ChunkBuilder();
        foreach (var field in fields) definition.U16(field);
        return ChunkBuilder.File(("OBJD", 128, definition.ToArray()));
    }

    private static byte[] Far(params (string Name, byte[] Bytes)[] entries)
    {
        using var data = new MemoryStream();
        using var writer = new BinaryWriter(data);
        writer.Write("FAR!byAZ"u8);
        writer.Write(1u);
        writer.Write(0u);
        var offsets = new int[entries.Length];
        for (var i = 0; i < entries.Length; i++)
        {
            offsets[i] = (int)data.Position;
            writer.Write(entries[i].Bytes);
        }

        var manifest = (int)data.Position;
        writer.Write((uint)entries.Length);
        for (var i = 0; i < entries.Length; i++)
        {
            writer.Write((uint)entries[i].Bytes.Length);
            writer.Write((uint)entries[i].Bytes.Length);
            writer.Write((uint)offsets[i]);
            var name = Encoding.Latin1.GetBytes(entries[i].Name);
            writer.Write((uint)name.Length);
            writer.Write(name);
        }

        data.Position = 12;
        writer.Write((uint)manifest);
        return data.ToArray();
    }
}
