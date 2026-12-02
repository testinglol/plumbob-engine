using System.Numerics;
using SimsEngine.Content;
using SimsEngine.Formats;
using SimsEngine.Simulation;
using SimsEngine.World;

namespace SimsSimulation;

internal static partial class SceneExporter
{
    private readonly record struct ThumbnailWallSeg(
        float Ax,
        float Ay,
        float Bx,
        float By,
        bool FullWall);

    private readonly record struct ThumbnailObjFootprint(
        float MinX,
        float MinY,
        float MaxX,
        float MaxY,
        float Reach,
        float Weight);

    private static float SmoothstepAo(float edge0, float edge1, float x)
    {
        float t = Math.Clamp((x - edge0) / MathF.Max(1e-5f, edge1 - edge0), 0f, 1f);
        return t * t * (3f - 2f * t);
    }

    private static float PointToSegmentDist(float px, float py, float ax, float ay, float bx, float by)
    {
        float vx = bx - ax;
        float vy = by - ay;
        float lenSq = vx * vx + vy * vy;
        float t = lenSq > 1e-6f ? Math.Clamp(((px - ax) * vx + (py - ay) * vy) / lenSq, 0f, 1f) : 0f;
        float dx = px - (ax + t * vx);
        float dy = py - (ay + t * vy);
        return MathF.Sqrt(dx * dx + dy * dy);
    }

    private static float PointToBoxDist(float px, float py, float minX, float minY, float maxX, float maxY)
    {
        float dx = MathF.Max(0f, MathF.Max(minX - px, px - maxX));
        float dy = MathF.Max(0f, MathF.Max(minY - py, py - maxY));
        return MathF.Sqrt(dx * dx + dy * dy);
    }

    private static void EmitThumbnailAmbientOcclusion(
        IffFile lot,
        SimulationWorld world,
        ObjectRegistry registry,
        int lotSize,
        int viewLevel,
        LotCamera camera,
        float[] heights,
        float baseHeight,
        Func<int, int, bool> isInThumbnailLot,
        Dictionary<int, RoofGrid>? roofGrids,
        HashSet<(int Level, int TileX, int TileY)> shadowedObjectTiles,
        List<Texture> textures,
        Dictionary<string, byte[]> files,
        List<SceneSprite> sprites,
        List<Mesh> meshes,
        List<(Vertex Vertex, int TileX, int TileY)> meshVertices)
    {
        float Elevation(float x, float y) => ElevationAt(heights, baseHeight, x, y);

        var wallArrays = new LotArray?[viewLevel + 1];
        var floorArrays = new ushort[]?[viewLevel + 1];
        for (int lvl = 1; lvl <= viewLevel; lvl++)
        {
            wallArrays[lvl] = ReadWalls(lot, lvl);
            floorArrays[lvl] = ReadFloors(lot, lvl);
        }

        const int Sub = 8;
        int aoSize = lotSize * Sub;

        for (int floorLevel = 1; floorLevel <= viewLevel; floorLevel++)
        {
            var floors = floorArrays[floorLevel];
            var walls = wallArrays[floorLevel];
            if (floorLevel > 1 && floors is null)
                continue;

            var cellSegs = new List<ThumbnailWallSeg>?[lotSize * lotSize];
            void RegisterSeg(float ax, float ay, float bx, float by, bool fullWall, float reach)
            {
                int minTx = Math.Max(0, (int)MathF.Floor(MathF.Min(ax, bx) - reach));
                int maxTx = Math.Min(lotSize - 1, (int)MathF.Floor(MathF.Max(ax, bx) + reach));
                int minTy = Math.Max(0, (int)MathF.Floor(MathF.Min(ay, by) - reach));
                int maxTy = Math.Min(lotSize - 1, (int)MathF.Floor(MathF.Max(ay, by) + reach));
                var seg = new ThumbnailWallSeg(ax, ay, bx, by, fullWall);
                for (int ty = minTy; ty <= maxTy; ty++)
                for (int tx = minTx; tx <= maxTx; tx++)
                {
                    (cellSegs[ty * lotSize + tx] ??= []).Add(seg);
                }
            }

            if (walls is not null)
            {
                for (int ty = 0; ty < Math.Min(lotSize, walls.Width); ty++)
                for (int tx = 0; tx < Math.Min(lotSize, walls.Rows); tx++)
                {
                    var cell = walls.Element(tx, ty);
                    byte flags = cell[0];
                    if (flags == 0) continue;

                    if ((flags & 1) != 0 && (isInThumbnailLot(tx, ty) || isInThumbnailLot(tx - 1, ty)))
                    {
                        bool full = NormalizedWallStyle(WallStyle0(cell)) == 1;
                        RegisterSeg(tx, ty, tx, ty + 1, full, full ? 0.90f : 0.52f);
                    }
                    if ((flags & 2) != 0 && (isInThumbnailLot(tx, ty) || isInThumbnailLot(tx, ty - 1)))
                    {
                        bool full = NormalizedWallStyle(WallStyle1(cell)) == 1;
                        RegisterSeg(tx, ty, tx + 1, ty, full, full ? 0.90f : 0.52f);
                    }
                    int diag = flags & 0x30;
                    if (diag == 0x20 && isInThumbnailLot(tx, ty))
                    {
                        ushort st = WallStyle1(cell);
                        bool full = st is not (2 or 12 or 13 or 14) && NormalizedWallStyle(st) == 1;
                        RegisterSeg(tx, ty, tx + 1, ty + 1, full, full ? 0.90f : 0.52f);
                    }
                    else if (diag == 0x10 && isInThumbnailLot(tx, ty))
                    {
                        ushort st = WallStyle1(cell);
                        bool full = st is not (2 or 12 or 13 or 14) && NormalizedWallStyle(st) == 1;
                        RegisterSeg(tx + 1, ty, tx, ty + 1, full, full ? 0.90f : 0.52f);
                    }
                }
            }

            var cellObjs = new List<ThumbnailObjFootprint>?[lotSize * lotSize];
            foreach (var item in world.WalkOrder)
            {
                if (item is XPerson || item[ObjectData.Hidden] != 0 || item.Position.Height != floorLevel)
                    continue;
                if (IsHierarchyContained(item))
                    continue;
                int tx = item.Position.X >> 4;
                int ty = item.Position.Y >> 4;
                if (!isInThumbnailLot(tx, ty))
                    continue;

                if (world.OffLotTransit.IsApproachingVehicleMember(item.Id))
                    continue;
                if (item.Definition[(int)ObjdField.SubIndex] < 0 && item.Definition[(int)ObjdField.MasterId] != 0)
                    continue;

                uint guid = unchecked((uint)(item.TypeRecord?.Key ?? 0));
                var entry = registry.Find(guid);
                ushort buildType = entry?.Definition[ObjdField.BuildModeType] ?? (ushort)item.Definition[(int)ObjdField.BuildModeType];
                ushort wallStyle = entry?.Definition[ObjdField.WallStyle] ?? (ushort)item.Definition[(int)ObjdField.WallStyle];
                ushort objType = entry?.Definition[ObjdField.Type] ?? (ushort)item.Definition[(int)ObjdField.Type];
                if (buildType is 1 or 2 or 7 || wallStyle != 0 || objType is 2 or 8 or 9 || SceneLighting.IsWindow(item))
                    continue;
                if (item[ObjectData.WallPlacementFlags] != 0)
                    continue;

                float cx = (item.Position.X + 0.5f) / 16f;
                float cy = (item.Position.Y + 0.5f) / 16f;
                bool hasSprShadow = shadowedObjectTiles.Contains((floorLevel, tx, ty));
                bool isFoliage = buildType == 4;
                float half = isFoliage ? 0.26f : 0.30f;
                float reach = hasSprShadow ? 0.68f : (isFoliage ? 0.60f : 0.54f);
                float weight = hasSprShadow ? 0.17f : (isFoliage ? 0.35f : 0.31f);

                var fp = new ThumbnailObjFootprint(cx - half, cy - half, cx + half, cy + half, reach, weight);
                int minOx = Math.Max(0, (int)MathF.Floor(fp.MinX - reach));
                int maxOx = Math.Min(lotSize - 1, (int)MathF.Floor(fp.MaxX + reach));
                int minOy = Math.Max(0, (int)MathF.Floor(fp.MinY - reach));
                int maxOy = Math.Min(lotSize - 1, (int)MathF.Floor(fp.MaxY + reach));
                for (int oy = minOy; oy <= maxOy; oy++)
                for (int ox = minOx; ox <= maxOx; ox++)
                {
                    (cellObjs[oy * lotSize + ox] ??= []).Add(fp);
                }
            }

            var aoRgba = new byte[aoSize * aoSize * 4];
            var tileHasAo = new bool[lotSize * lotSize];
            bool anyLevelAo = false;

            for (int ty = 0; ty < lotSize; ty++)
            for (int tx = 0; tx < lotSize; tx++)
            {
                if (!isInThumbnailLot(tx, ty))
                    continue;
                if (floors is not null)
                {
                    ushort pat = floors[tx * Size + ty];
                    if (pat == 65535)
                        continue;
                    if (floorLevel > 1 && !HasFloorArtwork(pat))
                        continue;
                }

                var segList = cellSegs[ty * lotSize + tx];
                var objList = cellObjs[ty * lotSize + tx];
                if (segList is null && objList is null)
                    continue;

                bool featherLeft = floorLevel == 1 && !isInThumbnailLot(tx - 1, ty);
                bool featherRight = floorLevel == 1 && !isInThumbnailLot(tx + 1, ty);
                bool featherTop = floorLevel == 1 && !isInThumbnailLot(tx, ty - 1);
                bool featherBottom = floorLevel == 1 && !isInThumbnailLot(tx, ty + 1);

                bool tileNonZero = false;
                for (int sy = 0; sy < Sub; sy++)
                {
                    int gy = ty * Sub + sy;
                    float wy = (gy + 0.5f) / Sub;
                    float localV = (sy + 0.5f) / Sub;
                    float edgeFadeY = 1f;
                    if (featherTop && localV < 0.30f) edgeFadeY *= SmoothstepAo(0f, 0.30f, localV);
                    if (featherBottom && localV > 0.70f) edgeFadeY *= SmoothstepAo(0f, 0.30f, 1f - localV);

                    for (int sx = 0; sx < Sub; sx++)
                    {
                        int gx = tx * Sub + sx;
                        float wx = (gx + 0.5f) / Sub;
                        float localU = (sx + 0.5f) / Sub;
                        float edgeFade = edgeFadeY;
                        if (featherLeft && localU < 0.30f) edgeFade *= SmoothstepAo(0f, 0.30f, localU);
                        if (featherRight && localU > 0.70f) edgeFade *= SmoothstepAo(0f, 0.30f, 1f - localU);
                        if (edgeFade <= 0.005f)
                            continue;

                        float rem = 1f;
                        if (segList is not null)
                        {
                            for (int i = 0; i < segList.Count; i++)
                            {
                                var seg = segList[i];
                                float reach = seg.FullWall ? 0.86f : 0.48f;
                                float dist = PointToSegmentDist(wx, wy, seg.Ax, seg.Ay, seg.Bx, seg.By);
                                if (dist >= reach)
                                    continue;
                                float t = 1f - dist / reach;
                                float decay = seg.FullWall ? 0.16f : 0.11f;
                                float term = 0.54f * MathF.Exp(-dist / decay) * (1f - SmoothstepAo(reach * 0.50f, reach, dist))
                                             + 0.46f * t * t;
                                float weight = seg.FullWall ? 0.43f : 0.26f;
                                rem *= 1f - Math.Clamp(weight * term, 0f, 0.56f);
                            }
                        }

                        if (objList is not null)
                        {
                            for (int i = 0; i < objList.Count; i++)
                            {
                                var fp = objList[i];
                                float dist = PointToBoxDist(wx, wy, fp.MinX, fp.MinY, fp.MaxX, fp.MaxY);
                                if (dist >= fp.Reach)
                                    continue;
                                float t = 1f - dist / fp.Reach;
                                float term = 0.52f * MathF.Exp(-dist / 0.17f) + 0.48f * t * t;
                                rem *= 1f - Math.Clamp(fp.Weight * term, 0f, 0.44f);
                            }
                        }

                        float ao = Math.Clamp((1f - rem) * edgeFade, 0f, 0.60f);
                        byte alpha = (byte)MathF.Round(ao * 255f);
                        if (alpha < 2)
                            continue;

                        aoRgba[(gy * aoSize + gx) * 4 + 3] = alpha;
                        tileNonZero = true;
                    }
                }

                if (tileNonZero)
                {
                    tileHasAo[ty * lotSize + tx] = true;
                    anyLevelAo = true;
                }
            }

            if (anyLevelAo)
            {
                string aoTexName = $"thumb-ground-ao-l{floorLevel}.rgba";
                files[aoTexName] = aoRgba;
                int aoTexIndex = textures.Count;
                textures.Add(new Texture(aoTexName, aoSize, aoSize, "rgba"));

                float levelOffset = (floorLevel - 1) * EntityTransform.StoryHeight * 40f;
                var quadVertices = new List<Vertex>(256);
                float invLot = 1f / lotSize;

                Vertex GroundCorner(int cx, int cy)
                {
                    float elev = Elevation(cx, cy) + levelOffset;
                    var pt = camera.Project(cx, cy, elev);
                    return new Vertex(pt.X, pt.Y, 1f, cx * invLot, cy * invLot, 0f, 1f, 0f);
                }

                for (int ty = 0; ty < lotSize; ty++)
                for (int tx = 0; tx < lotSize; tx++)
                {
                    if (!tileHasAo[ty * lotSize + tx])
                        continue;
                    var v00 = GroundCorner(tx, ty);
                    var v10 = GroundCorner(tx + 1, ty);
                    var v11 = GroundCorner(tx + 1, ty + 1);
                    var v01 = GroundCorner(tx, ty + 1);
                    quadVertices.Add(v00);
                    quadVertices.Add(v10);
                    quadVertices.Add(v11);
                    quadVertices.Add(v11);
                    quadVertices.Add(v01);
                    quadVertices.Add(v00);
                    meshVertices.Add((v00, tx, ty));
                    meshVertices.Add((v10, tx, ty));
                    meshVertices.Add((v11, tx, ty));
                    meshVertices.Add((v01, tx, ty));
                }

                if (quadVertices.Count > 0)
                {
                    meshes.Add(new Mesh(
                        aoTexIndex,
                        ObjectID: 0,
                        Depth: 100f,
                        Vertices: quadVertices.ToArray(),
                        Level: floorLevel,
                        Room: null,
                        Unlit: true,
                        Layer: 0));
                }
            }
        }

        if (roofGrids is { Count: > 0 })
        {
            int eaveTexIndex = -1;
            int EnsureEaveGradientTexture()
            {
                if (eaveTexIndex >= 0)
                    return eaveTexIndex;
                const int ew = 4;
                const int eh = 32;
                var grad = new byte[ew * eh * 4];
                for (int y = 0; y < eh; y++)
                {
                    float t = y / (float)(eh - 1);
                    float effT = MathF.Max(0f, (t - 0.28f) / 0.72f);
                    float occ = 0.34f * MathF.Exp(-effT / 0.42f) * (1f - SmoothstepAo(0.35f, 1f, effT));
                    byte a = (byte)Math.Clamp((int)MathF.Round(occ * 255f), 0, 255);
                    for (int x = 0; x < ew; x++)
                        grad[(y * ew + x) * 4 + 3] = a;
                }
                const string eaveName = "thumb-eave-ao.rgba";
                files[eaveName] = grad;
                eaveTexIndex = textures.Count;
                textures.Add(new Texture(eaveName, ew, eh, "rgba"));
                return eaveTexIndex;
            }

            var eaveMaterial = new RoofSurface("edge", 0, 0f, "thumb-eave-ao");
            for (int lvl = 1; lvl <= viewLevel; lvl++)
            {
                var walls = wallArrays[lvl];
                if (walls is null || !roofGrids.TryGetValue(lvl, out var rGrid))
                    continue;
                var upperWalls = lvl < viewLevel ? wallArrays[lvl + 1] : null;
                var eaveVerts = new List<Vertex>();

                bool CellRoofed(int r, int c) =>
                    (uint)r < (uint)rGrid.Size && (uint)c < (uint)rGrid.Size && rGrid.Has(r, c);

                void EmitEaveStrip(float x0, float y0, float x1, float y1, int tileX, int tileY)
                {
                    const float stripDrop = 0.72f;
                    float baseZ0 = Elevation(x0, y0) / 40f + lvl * EntityTransform.StoryHeight;
                    float baseZ1 = Elevation(x1, y1) / 40f + lvl * EntityTransform.StoryHeight;

                    Vertex MakeEaveVertex(float wx, float wy, float wz, float u, float v)
                    {
                        var pt = camera.Project(wx, wy, wz * 40f);
                        float d = MathF.Max(0.001f, camera.Depth(wx, wy, wz) - 0.0011f);
                        return new Vertex(pt.X, pt.Y, d, u, v, 0f, 1f, 0f);
                    }

                    const float vTop = 0.5f / 32f;
                    const float vBot = 31.5f / 32f;
                    var tl = MakeEaveVertex(x0, y0, baseZ0, 0.25f, vTop);
                    var tr = MakeEaveVertex(x1, y1, baseZ1, 0.75f, vTop);
                    var br = MakeEaveVertex(x1, y1, baseZ1 - stripDrop, 0.75f, vBot);
                    var bl = MakeEaveVertex(x0, y0, baseZ0 - stripDrop, 0.25f, vBot);
                    eaveVerts.Add(tl);
                    eaveVerts.Add(tr);
                    eaveVerts.Add(br);
                    eaveVerts.Add(br);
                    eaveVerts.Add(bl);
                    eaveVerts.Add(tl);
                    meshVertices.Add((tl, tileX, tileY));
                    meshVertices.Add((tr, tileX, tileY));
                    meshVertices.Add((br, tileX, tileY));
                    meshVertices.Add((bl, tileX, tileY));
                }

                for (int ty = 0; ty < Math.Min(lotSize, walls.Width); ty++)
                for (int tx = 0; tx < Math.Min(lotSize, walls.Rows); tx++)
                {
                    var cell = walls.Element(tx, ty);
                    byte flags = cell[0];
                    if (flags == 0) continue;

                    if ((flags & 1) != 0 &&
                        NormalizedWallStyle(WallStyle0(cell)) == 1 &&
                        (isInThumbnailLot(tx, ty) || isInThumbnailLot(tx - 1, ty)))
                    {
                        bool upperCovered = upperWalls is not null && tx < upperWalls.Rows && ty < upperWalls.Width &&
                                            (upperWalls.Element(tx, ty)[0] & 1) != 0 &&
                                            NormalizedWallStyle(WallStyle0(upperWalls.Element(tx, ty))) == 1;
                        bool roofCoversEdge = (CellRoofed(2 * ty, 2 * tx - 1) && CellRoofed(2 * ty + 1, 2 * tx - 1)) ||
                                              (CellRoofed(2 * ty, 2 * tx) && CellRoofed(2 * ty + 1, 2 * tx));
                        if (!upperCovered && roofCoversEdge)
                            EmitEaveStrip(tx, ty + 1, tx, ty, tx, ty);
                    }

                    if ((flags & 2) != 0 &&
                        NormalizedWallStyle(WallStyle1(cell)) == 1 &&
                        (isInThumbnailLot(tx, ty) || isInThumbnailLot(tx, ty - 1)))
                    {
                        bool upperCovered = upperWalls is not null && tx < upperWalls.Rows && ty < upperWalls.Width &&
                                            (upperWalls.Element(tx, ty)[0] & 2) != 0 &&
                                            NormalizedWallStyle(WallStyle1(upperWalls.Element(tx, ty))) == 1;
                        bool roofCoversEdge = (CellRoofed(2 * ty - 1, 2 * tx) && CellRoofed(2 * ty - 1, 2 * tx + 1)) ||
                                              (CellRoofed(2 * ty, 2 * tx) && CellRoofed(2 * ty, 2 * tx + 1));
                        if (!upperCovered && roofCoversEdge)
                            EmitEaveStrip(tx, ty, tx + 1, ty, tx, ty);
                    }

                    if ((flags & 0x30) == 0x10 &&
                        NormalizedWallStyle(WallStyle1(cell)) == 1 &&
                        isInThumbnailLot(tx, ty) &&
                        CellRoofed(2 * ty, 2 * tx))
                    {
                        bool upperCovered = upperWalls is not null && tx < upperWalls.Rows && ty < upperWalls.Width &&
                                            (upperWalls.Element(tx, ty)[0] & 0x30) == 0x10;
                        if (!upperCovered)
                            EmitEaveStrip(tx, ty + 1, tx + 1, ty, tx, ty);
                    }
                }

                if (eaveVerts.Count > 0)
                {
                    int texIdx = EnsureEaveGradientTexture();
                    meshes.Add(new Mesh(
                        texIdx,
                        ObjectID: 0,
                        Depth: -1f,
                        Vertices: eaveVerts.ToArray(),
                        Level: lvl,
                        Room: null,
                        Unlit: false,
                        Layer: 2,
                        Roof: eaveMaterial));
                }
            }
        }

        var shadedWallCache = new Dictionary<(int BaseTex, bool LeftCorner, bool RightCorner), int>();
        var shadedPropCache = new Dictionary<int, int>();

        bool HasStructuralSeg(LotArray? wArr, int wx, int wy, int bit)
        {
            if (wArr is null || (uint)wx >= (uint)wArr.Rows || (uint)wy >= (uint)wArr.Width)
                return false;
            var c = wArr.Element(wx, wy);
            if ((c[0] & bit) == 0)
                return false;
            ushort st = bit == 1 ? WallStyle0(c) : WallStyle1(c);
            return NormalizedWallStyle(st) == 1;
        }

        for (int sIdx = 0; sIdx < sprites.Count; sIdx++)
        {
            var sp = sprites[sIdx];
            if (sp.Wall is { } wall)
            {
                var wArr = wall.Level >= 1 && wall.Level <= viewLevel ? wallArrays[wall.Level] : null;
                bool leftConcave = false;
                bool rightConcave = false;
                if (wall.Edge is null && wArr is not null)
                {
                    if (wall.Direction == 0)
                    {
                        rightConcave = HasStructuralSeg(wArr, wall.X, wall.Y, 2);
                        leftConcave = HasStructuralSeg(wArr, wall.X, wall.Y + 1, 2);
                    }
                    else if (wall.Direction == 1)
                    {
                        leftConcave = HasStructuralSeg(wArr, wall.X, wall.Y, 1);
                        rightConcave = HasStructuralSeg(wArr, wall.X + 1, wall.Y, 1);
                    }
                }

                var key = (sp.Texture, leftConcave, rightConcave);
                if (!shadedWallCache.TryGetValue(key, out int shadedTex))
                {
                    var srcMeta = textures[sp.Texture];
                    var srcBytes = files[srcMeta.File];
                    if (srcMeta.Encoding == "rgba" && srcBytes.Length == srcMeta.Width * srcMeta.Height * 4)
                    {
                        byte[] dst = ApplyWallSpriteAo(srcBytes, srcMeta.Width, srcMeta.Height, leftConcave, rightConcave);
                        string shadedName = $"thumb-wall-ao-{sp.Texture}-{(leftConcave ? 1 : 0)}{(rightConcave ? 1 : 0)}.rgba";
                        files[shadedName] = dst;
                        shadedTex = textures.Count;
                        textures.Add(new Texture(shadedName, srcMeta.Width, srcMeta.Height, "rgba"));
                    }
                    else
                    {
                        shadedTex = sp.Texture;
                    }
                    shadedWallCache[key] = shadedTex;
                }

                if (shadedTex != sp.Texture)
                    sprites[sIdx] = sp with { Texture = shadedTex };
            }
            else if (sp.ObjectID > 0 && sp.Room is not null && sp.Height >= 22f && sp.DepthTexture is not null)
            {
                if (!shadedPropCache.TryGetValue(sp.Texture, out int shadedPropTex))
                {
                    var srcMeta = textures[sp.Texture];
                    var srcBytes = files[srcMeta.File];
                    if (srcMeta.Encoding == "rgba" && srcBytes.Length == srcMeta.Width * srcMeta.Height * 4)
                    {
                        byte[] dst = ApplyPropRootAo(srcBytes, srcMeta.Width, srcMeta.Height);
                        string shadedName = $"thumb-prop-ao-{sp.Texture}.rgba";
                        files[shadedName] = dst;
                        shadedPropTex = textures.Count;
                        textures.Add(new Texture(shadedName, srcMeta.Width, srcMeta.Height, "rgba"));
                    }
                    else
                    {
                        shadedPropTex = sp.Texture;
                    }
                    shadedPropCache[sp.Texture] = shadedPropTex;
                }

                if (shadedPropTex != sp.Texture)
                    sprites[sIdx] = sp with { Texture = shadedPropTex };
            }
        }
    }

    private static byte[] ApplyWallSpriteAo(byte[] src, int width, int height, bool leftConcave, bool rightConcave)
    {
        var dst = (byte[])src.Clone();
        const float cornerReachTiles = 0.46f;
        for (int x = 0; x < width; x++)
        {
            int yBot = -1;
            for (int y = height - 1; y >= 0; y--)
            {
                if (src[(y * width + x) * 4 + 3] > 0)
                {
                    yBot = y;
                    break;
                }
            }
            if (yBot < 0)
                continue;

            float cornerOcc = 0f;
            if (leftConcave)
            {
                float d = (x + 0.5f) / 32f;
                if (d < cornerReachTiles)
                {
                    float t = 1f - d / cornerReachTiles;
                    cornerOcc = MathF.Max(cornerOcc, 0.27f * (0.55f * MathF.Exp(-d / 0.11f) + 0.45f * t * t));
                }
            }
            if (rightConcave)
            {
                float d = (width - 0.5f - x) / 32f;
                if (d < cornerReachTiles)
                {
                    float t = 1f - d / cornerReachTiles;
                    cornerOcc = MathF.Max(cornerOcc, 0.27f * (0.55f * MathF.Exp(-d / 0.11f) + 0.45f * t * t));
                }
            }

            for (int y = 0; y <= yBot; y++)
            {
                int off = (y * width + x) * 4;
                if (dst[off + 3] == 0)
                    continue;
                float zUnits = (yBot - y) / 40f;
                float baseCrease = 0.22f * MathF.Exp(-zUnits / 0.13f) * (1f - SmoothstepAo(0.26f, 0.56f, zUnits));
                float vertLift = 0.94f + 0.06f * SmoothstepAo(0f, 1.8f, zUnits);
                float factor = Math.Clamp(vertLift * (1f - baseCrease) * (1f - cornerOcc), 0.45f, 1f);
                dst[off] = (byte)Math.Clamp((int)MathF.Round(dst[off] * factor), 0, 255);
                dst[off + 1] = (byte)Math.Clamp((int)MathF.Round(dst[off + 1] * factor), 0, 255);
                dst[off + 2] = (byte)Math.Clamp((int)MathF.Round(dst[off + 2] * factor), 0, 255);
            }
        }
        return dst;
    }

    private static byte[] ApplyPropRootAo(byte[] src, int width, int height)
    {
        var dst = (byte[])src.Clone();
        int globalBot = -1;
        for (int y = height - 1; y >= 0; y--)
        {
            int rowOff = y * width * 4;
            for (int x = 0; x < width; x++)
            {
                if (src[rowOff + x * 4 + 3] > 16)
                {
                    globalBot = y;
                    break;
                }
            }
            if (globalBot >= 0)
                break;
        }
        if (globalBot < 0)
            return dst;

        int minRow = Math.Max(0, globalBot - 18);
        for (int y = minRow; y <= globalBot; y++)
        {
            float zUnits = (globalBot - y) / 40f;
            float rootOcc = 0.17f * MathF.Exp(-zUnits / 0.11f) * (1f - SmoothstepAo(0.18f, 0.42f, zUnits));
            float factor = 1f - rootOcc;
            int rowOff = y * width * 4;
            for (int x = 0; x < width; x++)
            {
                int off = rowOff + x * 4;
                if (dst[off + 3] == 0)
                    continue;
                dst[off] = (byte)Math.Clamp((int)MathF.Round(dst[off] * factor), 0, 255);
                dst[off + 1] = (byte)Math.Clamp((int)MathF.Round(dst[off + 1] * factor), 0, 255);
                dst[off + 2] = (byte)Math.Clamp((int)MathF.Round(dst[off + 2] * factor), 0, 255);
            }
        }
        return dst;
    }
}
