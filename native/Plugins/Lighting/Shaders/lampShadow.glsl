#include "simDepth.glsl"

uvec2 lampsAt(vec2 pixel) {
    ivec2 tile = clamp(ivec2(pixel * (32.0 / ambient.extent.xy)), ivec2(0), ivec2(31));
    return ambient.lampAxes[tile.x].xy & ambient.lampAxes[tile.y].zw;
}

int nextLamp(inout uvec2 lamps) {
    int word = lamps.x != 0u ? 0 : 1;
    int index = findLSB(lamps[word]) + word * 32;
    if (word == 0) lamps.x &= lamps.x - 1u;
    else lamps.y &= lamps.y - 1u;
    return index;
}

#ifndef LAMP_STATIC_PASS
float dynamicSimOccInterval(vec2 wp, vec2 wSize, float kMin, float kMax, float pad) {
    if (any(lessThan(wp, vec2(0.5))) || any(greaterThanEqual(wp, wSize - 0.5))) return 0.0;
    vec2 uv = wp / wSize;
    vec4 wFront = textureGather(worldDepthMap, uv);
    if (min(min(wFront.x, wFront.y), min(wFront.z, wFront.w)) >= 0.9999) return 0.0;
    vec4 wBack = textureGather(worldBackDepthMap, uv);
    vec4 inSim = simSpanOcc(wFront, wBack, kMin, kMax, pad, 0.05);
    vec2 f = fract(wp - 0.5);
    return mix(mix(inSim.w, inSim.z, f.x), mix(inSim.x, inSim.y, f.x), f.y);
}

void stepSimCone2(vec3 qMid, vec3 dQ, float pad, float rPx, vec2 sunPerp, float distFade, vec2 wSize, inout vec2 simLaneLit) {
    if (ambient.shadowView.w <= 0.5) return;
    vec2 sceneMid = vec2(32.0 * (qMid.x - qMid.y), 16.0 * (qMid.x + qMid.y) - 40.0 * qMid.z) + ambient.frame.xy;
    vec2 wpMid = ambient.shadowView.xy + sceneMid * ambient.shadowView.z;
    float rBound = 0.5 * rPx + 2.0;
    if (wpMid.x < ambient.dynShadowBounds.x - rBound || wpMid.y < ambient.dynShadowBounds.y - rBound ||
        wpMid.x > ambient.dynShadowBounds.z + rBound || wpMid.y > ambient.dynShadowBounds.w + rBound) return;
    if (any(lessThan(wpMid, vec2(-3.0))) || any(greaterThanEqual(wpMid, wSize + 3.0))) return;
    if (!coversCaster(wpMid, wSize)) return;
    float kMid = qMid.x + qMid.y + 0.8 * qMid.z;
    float dkHalf = 0.5 * abs(dQ.x + dQ.y + 0.8 * dQ.z);
    float kMin = kMid - dkHalf;
    float kMax = kMid + dkHalf;
    if (rPx <= 1.25) {
        if (max(simLaneLit.x, simLaneLit.y) > 0.006) {
            float occ = dynamicSimOccInterval(wpMid, wSize, kMin, kMax, pad) * distFade;
            simLaneLit = min(simLaneLit, vec2(1.0 - occ));
        }
        return;
    }
    vec2 off = sunPerp * (0.45 * rPx);
    if (simLaneLit.x > 0.006) {
        float occ0 = dynamicSimOccInterval(wpMid - off, wSize, kMin, kMax, pad) * distFade;
        simLaneLit.x = min(simLaneLit.x, 1.0 - occ0);
    }
    if (simLaneLit.y > 0.006) {
        float occ1 = dynamicSimOccInterval(wpMid + off, wSize, kMin, kMax, pad) * distFade;
        simLaneLit.y = min(simLaneLit.y, 1.0 - occ1);
    }
}
#endif

void stepHullCone4(
    vec3 qMid,
    vec3 dQ,
    vec3 coneU,
    vec3 coneV,
    float rTiles,
    float pad,
    float kTop,
    float distFade,
    ivec2 oSize,
    int halfH,
    float topMarginHalf,
    ivec2 sliceMax,
    vec2 lotSz,
    vec2 invVSize,
    inout vec4 laneLit
) {
    float marginPx = rTiles * 24.0 + 3.0;
    vec2 op0Mid = vec2((qMid.x - qMid.y + lotSz.x) * 16.0, (qMid.x + qMid.y) * 8.0 - qMid.z * 20.0 + topMarginHalf);
    if (any(lessThan(op0Mid, vec2(-marginPx))) || op0Mid.x >= float(oSize.x) + marginPx || op0Mid.y >= float(halfH) + marginPx) return;
    vec3 qBMid = vec3(lotSz.y - qMid.y, qMid.x, qMid.z);
    vec2 op1Mid = vec2((qBMid.x - qBMid.y + lotSz.x) * 16.0, (qBMid.x + qBMid.y) * 8.0 - qBMid.z * 20.0 + topMarginHalf);
    if (any(lessThan(op1Mid, vec2(-marginPx))) || op1Mid.x >= float(oSize.x) + marginPx || op1Mid.y >= float(halfH) + marginPx) return;

    vec3 halfStepQ = 0.5 * dQ;
    if (rTiles <= 0.048) {
        if (max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w)) > 0.006) {
            float occC = evalHullInterval3D(qMid, halfStepQ, pad, kTop, oSize, halfH, topMarginHalf, sliceMax, lotSz, invVSize) * distFade;
            laneLit = min(laneLit, vec4(1.0 - occC));
        }
        return;
    }
    vec3 uScaled = coneU * rTiles;
    vec3 vScaled = coneV * rTiles;
    vec3 offA = uScaled * 0.56 + vScaled * 0.24;
    vec3 offB = -uScaled * 0.24 + vScaled * 0.56;
    vec3 offsets[4] = vec3[4](-offA, -offB, offB, offA);
    for (int i = 0; i < 4; i++) {
        if (laneLit[i] <= 0.006) continue;
        float occ = evalHullInterval3D(qMid + offsets[i], halfStepQ, pad, kTop, oSize, halfH, topMarginHalf, sliceMax, lotSz, invVSize) * distFade;
        laneLit = mix(laneLit, min(laneLit, vec4(1.0 - occ)), equal(ivec4(0, 1, 2, 3), ivec4(i)));
    }
}

float lampFoundationVis(vec3 here, vec3 lampLot, float topZ) {
    vec3 lo = here.z < lampLot.z ? here : lampLot;
    vec3 hi = here.z < lampLot.z ? lampLot : here;
    if (topZ < -1.0e3) return 1.0;
    float depth = topZ - lo.z;
    if (depth < 0.06 || hi.z < topZ + 0.05) return 1.0;
    float t = depth / (hi.z - lo.z);
    vec2 dirXY = hi.xy - lo.xy;
    float lenXY = length(dirXY);
    vec2 p = lo.xy + dirXY * t + (lenXY > 1e-4 ? dirXY / lenXY * 0.04 : vec2(0.0)) + ambient.frame.w;
    ivec2 c = ivec2(floor(p));
    ivec4 slab = indoorCell(c, 0);
    if ((slab.b & 8) == 0 || abs(floorHeight(slab.g, 0, topZ - 1.0) - topZ) > 0.2 || !inCellPart(slab.b & 7, p - vec2(c))) return 1.0;
    return 1.0 - smoothstep(0.06, 0.14, depth);
}

float lampFloorVis(vec3 here, vec3 lampLot, float onFlatFloor) {
    float hereFloor = floorAt(ivec2(floor(here.xy + ambient.frame.w)), 0, -1.0e4);
    float lampFloor = floorAt(ivec2(floor(lampLot.xy + ambient.frame.w)), 0, -1.0e4);
    float foundationVis = lampFoundationVis(here, lampLot, here.z < lampLot.z ? lampFloor : hereFloor);
    if (foundationVis <= 0.01) return 0.0;
    int stories = indoorStories();
    if (stories <= 1) return foundationVis;
    float zMin = min(here.z, lampLot.z);
    float base0 = max(hereFloor, lampFloor);
    if (base0 < -1.0e3) base0 = zMin;
    float zMax = max(here.z, lampLot.z);
    float dz = here.z - lampLot.z;
    int sMin = max(1, int(floor((zMin - base0 - 0.30) / STORY_HEIGHT)));
    int sMax = min(stories - 1, int(ceil((zMax - base0 + 0.30) / STORY_HEIGHT)));
    for (int s = sMin; s <= sMax; s++) {
        float nomZ = base0 + float(s) * STORY_HEIGHT;
        bool between = nomZ > zMin + 0.05 && nomZ < zMax - 0.05;
        bool underReceiverFloor = onFlatFloor > 0.5 && lampLot.z < here.z - 0.20 && abs(here.z - nomZ) < 0.24;
        if (!between && !underReceiverFloor) continue;
        float t = abs(dz) > 1e-4 ? clamp((nomZ - lampLot.z) / dz, 0.0, 1.0) : 1.0;
        vec2 p = mix(lampLot.xy, here.xy, t) + ambient.frame.w;
        ivec2 c = ivec2(floor(p));
        ivec4 slab = indoorCell(c, s);
        float slabZ = floorHeight(slab.g, s, nomZ);
        bool slabBetween = slabZ > zMin + 0.05 && slabZ < zMax - 0.05;
        bool slabUnderFloor = onFlatFloor > 0.5 && lampLot.z < slabZ - 0.20 && abs(here.z - slabZ) < 0.24;
        if ((slabBetween || slabUnderFloor) && slab.g != 0 && inCellPart(slab.b & 7, p - vec2(c))) {
            return 0.0;
        }
    }
    return foundationVis;
}

float lampWallVis(vec3 here, vec3 lampLot, float onFlatFloor, vec2 horizN) {
    vec2 start = here.xy + ambient.frame.w + horizN * (0.14 * (1.0 - onFlatFloor));
    vec2 end = lampLot.xy + ambient.frame.w;
    vec2 deltaXY = end - start;
    float distXY = length(deltaXY);
    if (distXY < 0.08) return 1.0;
    ivec2 maskTexSize = textureSize(indoorMap, 0);
    int maskBandH = indoorBandH(maskTexSize);
    int stories = indoorStories(maskTexSize, maskBandH);
    vec2 direction = deltaXY / distXY;
    float rise = (lampLot.z - here.z) / distXY;
    float topGuard = mix(0.0, 0.12, onFlatFloor);
    ivec2 cell = ivec2(floor(start));
    ivec2 stepDir = ivec2(sign(direction));
    vec2 safeDir = direction + vec2(equal(direction, vec2(0.0))) * 1e-5;
    vec2 stepDelta = abs(1.0 / safeDir);
    vec2 next = (vec2(cell) + max(vec2(stepDir), 0.0) - start) / safeDir;
    float maxT = distXY - 0.05;
    float vis = 1.0;
    float tPrev = 0.0;
    ivec4 cellData = indoorData(cell, 0, maskTexSize.x, maskBandH);
    if (clearSegment(cellData, deltaXY)) return 1.0;
    for (int i = 0; i < 28; i++) {
        if ((cell.x < 0 && stepDir.x <= 0) || (cell.x >= maskTexSize.x && stepDir.x >= 0) ||
            (cell.y < 0 && stepDir.y <= 0) || (cell.y >= maskBandH && stepDir.y >= 0)) break;
        bool alongX = next.x < next.y;
        float t = alongX ? next.x : next.y;
        float segEnd = min(t, maxT);
        int cellCode0 = cellData.g;
        if (segEnd > tPrev && cellCode0 != 0) {
            float zMid = here.z + 0.5 * (tPrev + segEnd) * rise;
            float cellBase0 = ambient.contact.w + float(cellCode0 - 1) / 8.0;
            int rowCell = clamp(int(floor((zMid - cellBase0 + 0.05) / STORY_HEIGHT)), 0, stories - 1);
            int part = (rowCell == 0 ? cellData.b : maskCatAt(cell, 2, rowCell)) & 7;
            if (part != 0) {
                float denom = part <= 2 ? (direction.x - direction.y) : (direction.x + direction.y);
                if (abs(denom) > 1e-4) {
                    float tDiag = part <= 2
                        ? ((start.y - float(cell.y)) - (start.x - float(cell.x))) / denom
                        : (1.0 - (start.x - float(cell.x)) - (start.y - float(cell.y))) / denom;
                    if (tDiag > max(tPrev, 0.03) && tDiag <= segEnd + 1e-4) {
                        vec2 uDiag = start + direction * tDiag - vec2(cell);
                        if (all(greaterThanEqual(uDiag, vec2(-0.01))) && all(lessThanEqual(uDiag, vec2(1.01)))) {
                            float floorH = rowCell == 0 ? cellBase0 : floorAt(cell, rowCell, cellBase0 + float(rowCell) * STORY_HEIGHT);
                            if (min(here.z, lampLot.z) < floorH + STORY_HEIGHT - topGuard) {
                                float relH = here.z + tDiag * rise - floorH;
                                float pen = 0.05 + 0.03 * tDiag;
                                float wallV = smoothstep(-0.04, 0.04, relH) * (1.0 - smoothstep(STORY_HEIGHT - pen, STORY_HEIGHT + pen, relH));
                                vis = min(vis, 1.0 - wallV);
                                if (vis <= 0.01) return 0.0;
                            }
                        }
                    }
                }
            }
        }
        if (t > maxT) break;
        ivec2 to = cell + (alongX ? ivec2(stepDir.x, 0) : ivec2(0, stepDir.y));
        ivec4 toData = indoorData(to, 0, maskTexSize.x, maskBandH);
        int toCode0 = toData.g;
        if (t > 0.03 && ((cellData.a | toData.a) & HAS_ROOM) != 0 && (cellCode0 | toCode0) != 0) {
            float zCross = here.z + t * rise;
            float base0 = wallBase(cellCode0, toCode0);
            int row = clamp(int(floor((zCross - base0 + 0.05) / STORY_HEIGHT)), 0, stories - 1);
            vec2 crossing = start + direction * t;
            vec2 edgeStep = alongX ? vec2(float(stepDir.x), 0.0) : vec2(0.0, float(stepDir.y));
            int roomA = rayRoom(cell, cellData, row, crossing - vec2(cell) - edgeStep * 0.01);
            int roomB = rayRoom(to, toData, row, crossing - vec2(to) + edgeStep * 0.01);
            if (roomA != roomB && (roomA > 0 || roomB > 0)) {
                float floorH = wallFloorAt(cell, to, row, base0);
                if (min(here.z, lampLot.z) < floorH + STORY_HEIGHT - topGuard) {
                    float relH = zCross - floorH;
                    float pen = 0.05 + 0.03 * t;
                    float wallV = smoothstep(-0.04, 0.04, relH) * (1.0 - smoothstep(STORY_HEIGHT - pen, STORY_HEIGHT + pen, relH));
                    vis = min(vis, 1.0 - wallV);
                    if (vis <= 0.01) return 0.0;
                }
            }
        }
        cell = to;
        cellData = toData;
        tPrev = t;
        if (alongX) next.x += stepDelta.x; else next.y += stepDelta.y;
    }
    return vis;
}

int lampSampleMode(vec3 q, vec3 lampLot, bool isFire) {
    float xy = length(q.xy - lampLot.xy);
    if (isFire) return xy >= 0.45 ? 1 : 0;
    if (xy >= 0.42) return 1;
    return q.z > lampLot.z - 0.50 ? 0 : 2;
}

#if defined(LAMP_ATLAS_PASS)
#include "lampVisibility.glsl"
#elif !defined(LAMP_KEPT_PASS)
float lampMarch(vec3 here, vec3 snowOffset, vec3 lampLot, float onFlatFloor, float isVertical, float nUp, vec2 horizN, bool isFire, float onSim) {
    vec3 origin = here + vec3(horizN * (0.16 * isVertical), 0.0);
    vec3 toReceiver = origin - lampLot;
    float dist3D = length(toReceiver);
    float horizTop = smoothstep(0.75, 0.92, nUp) * step(origin.z + 0.20, lampLot.z);
    float receiverClear = mix(mix(0.48, 0.14, max(isVertical, horizTop)), 0.08, onFlatFloor);
    receiverClear = mix(receiverClear, 0.58, onSim);
    float rStart = isFire ? 0.52 : 0.46;
    float rEnd = dist3D - receiverClear;
    if (rEnd <= rStart + 0.03) return 1.0;

    vec3 outDir = toReceiver / dist3D;
    vec3 simRay = (toReceiver - snowOffset) / dist3D;
    vec2 gridSize = vec2(textureSize(heightMap, 0));
    ivec2 hMax = ivec2(gridSize) - 1;
    ivec2 vSize = textureSize(voxelMap, 0);
    bool hasVoxels = vSize.x > 1;
    vec2 invVSize = 1.0 / vec2(max(vSize, ivec2(1)));
    vec2 wSize = vec2(textureSize(worldDepthMap, 0));
    int vAoRows = hasVoxels ? voxelAoRows(vSize) : 1;
    int vHalfH = vSize.x / 2 + 128 + 256 * vAoRows;
    int columnSize = textureSize(contactMap, 0).x;
    bool hasColBounds = hasVoxels && columnSize > 1;
    ivec2 cachedColumn = ivec2(-1);
    ivec4 cachedBounds = ivec4(0);
    float vTopMarginHalf = float(64 + 256 * vAoRows);
    ivec2 vSliceMax = ivec2(vSize.x - 1, vHalfH - 1);
    vec2 lotSz = max(ambient.drift.zw, vec2(1.0));
    vec2 rayProj = vec2(32.0 * (outDir.x - outDir.y), 16.0 * (outDir.x + outDir.y) - 40.0 * outDir.z);
    float projLen = length(rayProj);
    vec2 rayDirPx = projLen > 1e-3 ? rayProj / projLen : vec2(1.0, 0.0);
    vec2 rayPerp = vec2(-rayDirPx.y, rayDirPx.x);
    float wScale = max(ambient.shadowView.z, 0.5);
    float drBase = clamp(1.50 / max(projLen, 20.0), 0.052, 0.072);
    float spanR = rEnd - rStart;
    float farAccel = max(0.0, (spanR - float(LAMP_MARCH_STEPS) * drBase) / (0.5 * float(LAMP_MARCH_STEPS * (LAMP_MARCH_STEPS - 1))));
    float signedKeyRate = outDir.x + outDir.y + 0.8 * outDir.z;
    float keyRate = abs(signedKeyRate);
    float keyPerPx = signedKeyRate / max(projLen * wScale, 1.0);
    float horizLen = length(outDir.xy);
    vec2 lampAzimuth = horizLen > 1e-4 ? outDir.xy / horizLen : vec2(1.0, 0.0);
    vec2 perpTexel = horizLen > 1e-4 ? vec2(-outDir.y, outDir.x) / horizLen * 1.45 : vec2(1.45, 0.0);
    float lightRadiusScenePx = isFire ? 11.0 : 7.0;
    vec2 diskJitter = vec2(0.0);

    vec3 refAxis = abs(outDir.z) < 0.92 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
    vec3 coneU = normalize(cross(outDir, refAxis));
    vec3 coneV = cross(outDir, coneU);

    vec4 laneLit = vec4(1.0);
    vec2 simLaneLit = vec2(1.0);
#if defined(AMBIENT_DEBUG)
    const bool hasSimInLampRay = true;
#elif defined(LAMP_STATIC_PASS)
    const bool hasSimInLampRay = false;
#else
    bool hasSimInLampRay = false;
    if (ambient.shadowView.w > 0.5 && ambient.dynShadowBounds.x <= ambient.dynShadowBounds.z) {
        vec2 wpA = ambient.shadowView.xy + sceneOf(lampLot) * ambient.shadowView.z;
        vec2 wpB = ambient.shadowView.xy + sceneOf(origin) * ambient.shadowView.z;
        float padS = 2.6 * wScale + 4.0;
        vec2 segMin = min(wpA, wpB) - vec2(padS);
        vec2 segMax = max(wpA, wpB) + vec2(padS);
        hasSimInLampRay = segMax.x >= ambient.dynShadowBounds.x && segMin.x <= ambient.dynShadowBounds.z
                       && segMax.y >= ambient.dynShadowBounds.y && segMin.y <= ambient.dynShadowBounds.w;
    }

#endif
    float lampChebRate = max(max(abs(outDir.x), abs(outDir.y)), 1e-4);
    float r = rStart;
    float solidRun = 0.0;
    float lit = 1.0;
    for (int i = 0; i < LAMP_MARCH_STEPS; i++) {
        if (r >= rEnd) break;
        float dr = drBase + farAccel * float(i);
        float rNext = min(r + dr, rEnd);
        float stepLen = rNext - r;
        if (stepLen <= 1e-4) break;
        if (hasColBounds && !hasSimInLampRay) {
            vec3 qStart = lampLot + outDir * r;
            if (lampSampleMode(qStart, lampLot, isFire) == 1
                && qStart.x >= 0.0 && qStart.y >= 0.0 && qStart.x < lotSz.x && qStart.y < lotSz.y) {
                ivec4 column = voxelColumn(voxelCell(qStart.xy, columnSize), cachedColumn, cachedBounds);
                if (column.r == 0) {
                    int dCheb = column.g;
                    r = dCheb >= 2 ? min(r + max(dr, float(dCheb - 1) * 0.125 / lampChebRate), rEnd) : rNext;
                    continue;
                }
            }
        }
        float rMid = r + 0.5 * stepLen;
        vec3 q = lampLot + outDir * rMid;
        int sampleMode = lampSampleMode(q, lampLot, isFire);
        if (sampleMode != 0) {
            vec2 texel = (q.xy + ambient.frame.w) * ambient.frame.z;
            if (all(greaterThanEqual(texel, vec2(1.0))) && all(lessThanEqual(texel, gridSize - 1.0))) {
                float dToReceiver = max(rEnd - rMid, 0.0);
                float coneFrac = clamp(dToReceiver / max(dist3D, 0.35), 0.0, 1.0);
                float spreadPx = clamp(0.32 + lightRadiusScenePx * coneFrac, 0.32, 4.40) * wScale;
                float sourceFade = smoothstep(0.0, 0.18, rMid - rStart);
                if (!isFire) {
                    float radial = length(q.xy - lampLot.xy);
                    sourceFade *= sampleMode == 1 ? smoothstep(0.42, 0.72, radial)
                        : (1.0 - smoothstep(0.26, 0.42, radial)) * smoothstep(0.50, 0.68, lampLot.z - q.z);
                }
                float receiverFade = smoothstep(0.0, max(0.16, stepLen * 1.50), rEnd - rMid);
                float fade = sourceFade * receiverFade;
                if (hasVoxels) {
                    vec3 dQ = outDir * stepLen;
                    float halfDz = 0.5 * abs(dQ.z);
                    float rTiles = clamp(0.017 + (isFire ? 0.175 : 0.125) * coneFrac, 0.017, 0.195);
                    float pad = 0.22 + 1.05 * rTiles;
                    float kTop = 0.06 + 0.38 * rTiles;
                    if (sampleMode == 1) {
                        if (!hasColBounds || voxelColumnOverlap(q.xy, q.z - halfDz, q.z + halfDz, columnSize, lotSz, cachedColumn, cachedBounds)) {
                            stepHullCone4(q, dQ, coneU, coneV, rTiles, pad, kTop, fade, vSize, vHalfH, vTopMarginHalf, vSliceMax, lotSz, invVSize, laneLit);
                        }
                    } else {
                        vec3 qA = vec3(lampLot.xy + lampAzimuth * 0.42, q.z);
                        vec3 qB = vec3(lampLot.xy - lampAzimuth * 0.42, q.z);
                        if (!hasColBounds || (voxelColumnOverlap(qA.xy, q.z - halfDz, q.z + halfDz, columnSize, lotSz, cachedColumn, cachedBounds)
                                              && voxelColumnOverlap(qB.xy, q.z - halfDz, q.z + halfDz, columnSize, lotSz, cachedColumn, cachedBounds))) {
                            vec4 litA = laneLit;
                            vec4 litB = laneLit;
                            stepHullCone4(qA, dQ, coneU, coneV, rTiles, pad, kTop, fade, vSize, vHalfH, vTopMarginHalf, vSliceMax, lotSz, invVSize, litA);
                            if (any(lessThan(litA, laneLit))) {
                                stepHullCone4(qB, dQ, coneU, coneV, rTiles, pad, kTop, fade, vSize, vHalfH, vTopMarginHalf, vSliceMax, lotSz, invVSize, litB);
                                laneLit = max(litA, litB);
                            }
                        }
                    }
#ifndef LAMP_STATIC_PASS
                    if (hasSimInLampRay && sampleMode == 1) {
                        float simLampGuard = onSim > 0.5 ? smoothstep(0.40, 0.65, dToReceiver) : 1.0;
                        if (simLampGuard > 0.01) {
                            float rSimPx = clamp(0.35 + (isFire ? 2.40 : 1.75) * coneFrac, 0.35, 2.40) * wScale;
                            stepSimCone2(lampLot + simRay * rMid, simRay * stepLen, 0.18, rSimPx, rayPerp, (onFlatFloor > 0.5 && onSim < 0.5 ? sourceFade : fade) * simLampGuard, wSize, simLaneLit);
                        }
                    }
#endif
                    float maxLane = max(max(laneLit.x, laneLit.y), max(laneLit.z, laneLit.w));
                    float maxSim = max(simLaneLit.x, simLaneLit.y);
                    if (min(maxLane, maxSim) <= 0.008) return 0.0;
#ifndef LAMP_STATIC_PASS
                } else if (sampleMode == 1 && (onSim < 0.5 || dToReceiver > 0.45)) {
                    float penZ = 0.08 + 0.11 * dToReceiver;
                    vec4 tops = (0.5 - textureGather(heightMap, texel / gridSize)) * HEIGHT_RANGE;
                    vec4 blocked = clamp((tops - q.z - 0.05) / penZ, 0.0, 1.0);
                    vec2 f = fract(texel - 0.5);
                    float rawColumn = mix(mix(blocked.w, blocked.z, f.x), mix(blocked.x, blocked.y, f.x), f.y);
                    float coreColumn = 0.0;
                    if (rawColumn > 0.55) {
                        float topL = (0.5 - texelFetch(heightMap, clamp(ivec2(floor(texel + perpTexel)), ivec2(0), hMax), 0).r) * HEIGHT_RANGE;
                        float topR = (0.5 - texelFetch(heightMap, clamp(ivec2(floor(texel - perpTexel)), ivec2(0), hMax), 0).r) * HEIGHT_RANGE;
                        float sideBlocked = min(clamp((topL - q.z - 0.05) / penZ, 0.0, 1.0),
                                                clamp((topR - q.z - 0.05) / penZ, 0.0, 1.0));
                        float eroded = min(rawColumn, sideBlocked);
                        solidRun = eroded > 0.65 ? solidRun + stepLen : max(0.0, solidRun - 2.0 * stepLen);
                        coreColumn = smoothstep(0.58, 0.92, eroded) * smoothstep(0.14, 0.28, solidRun);
                    } else {
                        solidRun = max(0.0, solidRun - 2.0 * stepLen);
                    }
                    float stepKey = keyRate * stepLen;
                    float canopyLift = smoothstep(1.5, 3.0, max(0.0, q.z - origin.z));
                    float frontSoft = 0.14 + 0.055 * dToReceiver;
                    float shellDepth = max(0.18, stepKey * 1.60 + 0.12) + 0.16 * coreColumn + 0.20 * canopyLift;
                    vec2 seen = hiddenAtSoft(q, spreadPx, rayPerp, rayDirPx, keyPerPx, shellDepth, frontSoft, diskJitter);
                    float shell = seen.y * (0.94 / (1.0 + 0.04 * dToReceiver));
                    float occ = max(coreColumn * seen.x, shell);
                    lit = min(lit, 1.0 - occ * fade);
                    if (lit <= 0.01) return 0.0;
#endif
                }
            }
        }
        r = rNext;
    }
    if (hasVoxels) {
        float hullVis = dot(laneLit, vec4(0.25));
        float simVis = 0.5 * (simLaneLit.x + simLaneLit.y);
        return min(hullVis, simVis);
    }
    return lit;
}
#endif

#if defined(LAMP_KEPT_PASS) || defined(LAMP_ATLAS_PASS)
float lampSimVis(int index, float power, vec3 here, vec3 snowOffset, vec3 lampLot, float onFlatFloor, float isVertical, float nUp, vec2 horizN, bool isFire, float onSim) {
    vec3 origin = here + vec3(horizN * (0.16 * isVertical), 0.0);
    float wScale = max(ambient.shadowView.z, 0.5);
    vec2 wpA = ambient.shadowView.xy + ambient.lamps[index].xy * ambient.shadowView.z;
    vec2 wpB = ambient.shadowView.xy + sceneOf(origin - snowOffset) * ambient.shadowView.z;
    vec3 toReceiver = origin - lampLot;
    float dist3D = length(toReceiver);
    float horizTop = smoothstep(0.75, 0.92, nUp) * step(origin.z + 0.20, lampLot.z);
    float receiverClear = mix(mix(0.48, 0.14, max(isVertical, horizTop)), 0.08, onFlatFloor);
    receiverClear = mix(receiverClear, 0.58, onSim);
    float rStart = isFire ? 0.52 : 0.46;
    float rEnd = dist3D - receiverClear;
    if (rEnd <= rStart + 0.03) return 1.0;

    vec3 outDir = toReceiver / dist3D;
    vec3 simRay = (toReceiver - snowOffset) / dist3D;
    vec2 wSize = vec2(textureSize(worldDepthMap, 0));
    float lit = 1.0;
#ifdef LAMP_ATLAS_PASS
    lit = lampVisibility(ambient.lampSlots[index >> 2][index & 3], outDir, rEnd, isFire);
    if (power * lit <= 0.001 || !crossesCaster(wpA, wpB, wSize)) return lit;
#else
    float padS = 2.6 * wScale + 4.0;
    if (any(lessThan(max(wpA, wpB) + padS, ambient.dynShadowBounds.xy)) || any(greaterThan(min(wpA, wpB) - padS, ambient.dynShadowBounds.zw))) return lit;
#endif
    if (ambient.shadowView.w <= 0.5 || ambient.dynShadowBounds.x > ambient.dynShadowBounds.z) return lit;
    vec2 rayProj = vec2(32.0 * (outDir.x - outDir.y), 16.0 * (outDir.x + outDir.y) - 40.0 * outDir.z);
    float projLen = length(rayProj);
    vec2 rayDirPx = projLen > 1e-3 ? rayProj / projLen : vec2(1.0, 0.0);
    vec2 rayPerp = vec2(-rayDirPx.y, rayDirPx.x);
#ifdef LAMP_ATLAS_PASS
    float maxSteps = ambient.extent.w > 2.5 ? 18.0 : 24.0;
    float steps = min(maxSteps, mix(8.0, 24.0, smoothstep(0.012, 0.105, power * lit)));
    float drBase = (64.8 / steps) / max(projLen * wScale, 20.0);
#else
    float steps = float(LAMP_MARCH_STEPS);
    float drBase = clamp(1.50 / max(projLen, 20.0), 0.052, 0.072);
#endif
    float farAccel = max(0.0, (rEnd - rStart - steps * drBase) / (0.5 * steps * (steps - 1.0)));
    vec2 gridSize = vec2(textureSize(heightMap, 0));
    vec2 lanes = vec2(1.0);
    float r = rStart;
    for (int i = 0; i < LAMP_MARCH_STEPS && r < rEnd; i++) {
        float rNext = min(r + drBase + farAccel * float(i), rEnd);
        float stepLen = rNext - r;
        if (stepLen <= 1e-4) break;
        float rMid = r + 0.5 * stepLen;
        r = rNext;
        vec3 q = lampLot + outDir * rMid;
        vec2 texel = (q.xy + ambient.frame.w) * ambient.frame.z;
        if (lampSampleMode(q, lampLot, isFire) != 1 || any(lessThan(texel, vec2(1.0))) || any(greaterThan(texel, gridSize - 1.0))) continue;
        float dToReceiver = max(rEnd - rMid, 0.0);
        float guard = onSim > 0.5 ? smoothstep(0.40, 0.65, dToReceiver) : 1.0;
        if (guard <= 0.01) continue;
        float fade = smoothstep(0.0, 0.18, rMid - rStart);
        if (!isFire) fade *= smoothstep(0.42, 0.72, length(q.xy - lampLot.xy));
        if (onFlatFloor <= 0.5 || onSim >= 0.5) fade *= smoothstep(0.0, max(0.16, stepLen * 1.50), dToReceiver);
        float coneFrac = clamp(dToReceiver / max(dist3D, 0.35), 0.0, 1.0);
        float radius = clamp(0.35 + (isFire ? 2.40 : 1.75) * coneFrac, 0.35, 2.40) * wScale;
        stepSimCone2(lampLot + simRay * rMid, simRay * stepLen, 0.18, radius, rayPerp, fade * guard, wSize, lanes);
        if (max(lanes.x, lanes.y) <= 0.008) return 0.0;
    }
    return min(lit, 0.5 * (lanes.x + lanes.y));
}
#endif
