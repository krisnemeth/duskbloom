// The Grainient gradient, ported from GLSL (WebGL2) to Metal.
//
// Source: https://reactbits.dev/backgrounds/grainient, as used on the
// portfolio. Differences from the original:
//
// - Hashes are integer (PCG) hashes instead of `fract(sin(x) * 43758.5)`.
//   Those sin() hashes need precise math to be stable at large inputs,
//   which is slow on the GPU; integer hashes are exact and cheap.
// - Time-driven terms arrive pre-wrapped from the CPU (computed there in
//   double precision). In the original, `t * warpSpeed` and the noise's
//   time axis grow without bound, and after a few hours single-precision
//   floats can't step them smoothly any more: the motion turns jerky.
//   The warp is a sine, so its phase wraps at 2π. The noise lattice is
//   made periodic along its time axis (NOISE_PERIOD cells), so that axis
//   wraps too, with no seam.
// - The pattern is laid out on a canvas measured in points, which can be
//   one display or the whole desktop, so a gradient can span displays.
// - Grain is per rendered pixel, from the pixel's position.
// - Light mode and the grain animation are left out: presets don't use them.
// - Duskbloom's own additions: a slower noise warp over the sine warp, so
//   the bands curl, and a soft fall to the dark colour at the edges.

enum Shader {
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    // Must match `Uniforms` in Engine.swift: 4-byte fields, same order.
    struct Uniforms {
        float drawH, pxPerPt;              // drawable height (px); drawable px per point
        float canvasW, canvasH;            // the pattern's canvas, in points
        float offX, offY;                  // this display's origin on the canvas, in points
        float noiseTime;                   // t * 0.1 * noiseScale, wrapped to NOISE_PERIOD
        float warpPhase;                   // t * warpSpeed, wrapped to 2π
        uint grainSeed;
        float colorBalance, warpStrength, warpFrequency, warpAmplitude;
        float blendAngle, blendSoftness, rotationAmount, noiseScale;
        float grainAmount, contrast, gamma, saturation;
        float centerX, centerY, zoom;
        float c1r, c1g, c1b, c2r, c2g, c2b, c3r, c3g, c3b;
        uint style;
        float time;                        // seconds, playing back and forth over an hour
        float bgr, bgg, bgb;               // the palette's dark colour
    };

    struct VOut { float4 position [[position]]; };

    // One triangle that covers the whole screen.
    vertex VOut vmain(uint vid [[vertex_id]]) {
        float2 p = float2(float((vid << 1) & 2), float(vid & 2));
        VOut o;
        o.position = float4(p * 2.0 - 1.0, 0.0, 1.0);
        return o;
    }

    constant float NOISE_PERIOD = 256.0;

    uint2 pcg2d(uint2 v) {
        v = v * 1664525u + 1013904223u;
        v.x += v.y * 1664525u; v.y += v.x * 1664525u;
        v ^= v >> 16u;
        v.x += v.y * 1664525u; v.y += v.x * 1664525u;
        v ^= v >> 16u;
        return v;
    }

    float2x2 rot(float a) {
        float s = sin(a), c = cos(a);
        return float2x2(float2(c, -s), float2(s, c));
    }

    float grad(float2 i, float2 f, float2 o) {
        float2 cell = i + o;
        cell.x -= NOISE_PERIOD * floor(cell.x / NOISE_PERIOD);
        float2 h = float2(pcg2d(as_type<uint2>(int2(cell)))) * (1.0 / 4294967296.0);
        return dot(-1.0 + 2.0 * h, f - o);
    }

    float noise(float2 p) {
        float2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
        float n = mix(mix(grad(i, f, float2(0, 0)), grad(i, f, float2(1, 0)), u.x),
                      mix(grad(i, f, float2(0, 1)), grad(i, f, float2(1, 1)), u.x), u.y);
        return 0.5 + 0.5 * n;
    }

    fragment float4 fmain(VOut in [[stage_in]], constant Uniforms& U [[buffer(0)]]) {
        // Metal's y points down; the pattern's y points up, as in WebGL.
        float2 px = float2(in.position.x, U.drawH - in.position.y);
        float2 res = float2(U.canvasW, U.canvasH);
        float2 uv = (px / U.pxPerPt + float2(U.offX, U.offY)) / res;
        float ratio = res.x / res.y;
        float2 tuv = uv - 0.5 + float2(U.centerX, U.centerY);
        tuv /= max(U.zoom, 0.001);

        float degree = noise(float2(U.noiseTime, tuv.x * tuv.y * U.noiseScale));
        tuv.y *= 1.0 / ratio;
        tuv = tuv * rot(((degree - 0.5) * U.rotationAmount + 180.0) * M_PI_F / 180.0);
        tuv.y *= ratio;

        float ws = max(U.warpStrength, 0.001);
        float amplitude = U.warpAmplitude / ws;
        tuv.x += sin(tuv.y * U.warpFrequency + U.warpPhase) / amplitude;
        tuv.y += sin(tuv.x * (U.warpFrequency * 1.5) + U.warpPhase) / (amplitude * 0.5);
        // Duskbloom's own: a slower noise warp on top, so the bands curl
        // rather than only sway. Whole-number offsets on the time axis keep
        // the noise periodic, so it wraps without a seam.
        // One lookup steers both how far and which way.
        float n = noise(float2(U.noiseTime + 37.0, tuv.x * 1.9 - tuv.y * 1.3));
        // warpPhase wraps at 2π, so the turn has no seam either.
        float wayX;
        float wayY = sincos(n * 2.0 * M_PI_F + U.warpPhase, wayX);
        tuv += 0.12 * (n - 0.25) * float2(wayX, wayY);

        float3 colLav = float3(U.c1r, U.c1g, U.c1b);
        float3 colOrg = float3(U.c2r, U.c2g, U.c2b);
        float3 colDark = float3(U.c3r, U.c3g, U.c3b);
        float b = U.colorBalance;
        float s = max(U.blendSoftness, 0.0);
        float blendX = (tuv * rot(U.blendAngle * M_PI_F / 180.0)).x;
        float edge0 = -0.3 - b - s;
        float edge1 = 0.2 - b + s;
        float v0 = 0.5 - b + s;
        float v1 = -0.3 - b - s;
        float3 layer1 = mix(colDark, colOrg, smoothstep(edge0, edge1, blendX));
        float3 layer2 = mix(colOrg, colLav, smoothstep(edge0, edge1, blendX));
        float3 col = mix(layer1, layer2, smoothstep(v0, v1, tuv.y));
        // Duskbloom's own: the light settles towards the dark colour at the
        // canvas's edges, like dusk.
        float2 edge = (uv - 0.5) * float2(ratio, 1.0);
        col = mix(col, colDark, 0.35 * smoothstep(0.35, 0.95, length(edge) / max(ratio, 1.0) * 1.6));

        uint2 gp = uint2(in.position.xy) + U.grainSeed;
        float grain = float(pcg2d(gp).x) * (1.0 / 4294967296.0);
        col += (grain - 0.5) * U.grainAmount;

        col = (col - 0.5) * U.contrast + 0.5;
        float luma = dot(col, float3(0.2126, 0.7152, 0.0722));
        col = mix(float3(luma), col, U.saturation);
        col = pow(max(col, 0.0), float3(1.0 / max(U.gamma, 0.001)));
        col = clamp(col, 0.0, 1.0);
        return float4(col, 1.0);
    }
    """ + styles
}
