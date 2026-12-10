// The other styles: Aurora, Soft Aurora, Orb and Gradient Blinds from
// React Bits (https://reactbits.dev/backgrounds), ported from GLSL (WebGL2)
// to Metal. They share Grainient's uniforms, so they lay out on the same
// canvas (one display or the whole desktop) and take the same palettes.
//
// Differences from the originals:
//
// - Each draws over the palette's dark colour instead of a transparent
//   canvas, and pointer, click and intro effects are left out: a wallpaper
//   sits under the windows, so it gets no clicks. Orb's highlight orbits
//   and Blinds' spotlight drifts on their own instead.
// - Time is `U.time`, in seconds, playing back and forth over an hour, so
//   noise inputs stay small enough for single precision.
// - Soft Aurora's sin() hash is an integer hash; Soft Aurora draws its two
//   palette colours as they are (no rainbow tint), so presets read true.
// - Light mode is left out.
// - Duskbloom's own additions, so each style is its own: Aurora's curtain
//   leans and carries fine rays; Soft Aurora's bands tilt and sway; Orb's
//   ring breathes out of round, with a second highlight running the other
//   way; Blinds' slats lean.

extension Shader {
    static let styles = """

    // Shared

    // This pixel's position on the canvas, in points, y up.
    float2 canvasPoint(float4 position, constant Uniforms& U) {
        float2 px = float2(position.x, U.drawH - position.y);
        return px / U.pxPerPt + float2(U.offX, U.offY);
    }

    float hash01(float2 p, uint seed) {
        return float(pcg2d(uint2(p) + seed).x) * (1.0 / 4294967296.0);
    }

    float3 bgColor(constant Uniforms& U) { return float3(U.bgr, U.bgg, U.bgb); }
    float3 color1(constant Uniforms& U) { return float3(U.c1r, U.c1g, U.c1b); }
    float3 color2(constant Uniforms& U) { return float3(U.c2r, U.c2g, U.c2b); }
    float3 color3(constant Uniforms& U) { return float3(U.c3r, U.c3g, U.c3b); }

    // Aurora: curtains of light, coloured along an OKLCH ramp.

    float3 permute289(float3 x) {
        x = ((x * 34.0) + 1.0) * x;
        return x - 289.0 * floor(x / 289.0);
    }

    float snoise2(float2 v) {
        const float4 C = float4(0.211324865405187, 0.366025403784439, -0.577350269189626, 0.024390243902439);
        float2 i = floor(v + dot(v, C.yy));
        float2 x0 = v - i + dot(i, C.xx);
        float2 i1 = (x0.x > x0.y) ? float2(1.0, 0.0) : float2(0.0, 1.0);
        float4 x12 = x0.xyxy + C.xxzz;
        x12.xy -= i1;
        i = i - 289.0 * floor(i / 289.0);
        float3 p = permute289(permute289(i.y + float3(0.0, i1.y, 1.0)) + i.x + float3(0.0, i1.x, 1.0));
        float3 m = max(0.5 - float3(dot(x0, x0), dot(x12.xy, x12.xy), dot(x12.zw, x12.zw)), 0.0);
        m = m * m;
        m = m * m;
        float3 x = 2.0 * fract(p * C.www) - 1.0;
        float3 h = abs(x) - 0.5;
        float3 ox = floor(x + 0.5);
        float3 a0 = x - ox;
        m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + h * h);
        float3 g;
        g.x = a0.x * x0.x + h.x * x0.y;
        g.yz = a0.yz * x12.xz + h.yz * x12.yw;
        return 130.0 * dot(m, g);
    }

    float smoother(float edge0, float edge1, float x) {
        float t = clamp((x - edge0) / (edge1 - edge0), 0.0, 1.0);
        return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
    }

    float3 oklabToLinear(float3 c) {
        float l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
        float m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
        float s = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;
        l = l * l * l;
        m = m * m * m;
        s = s * s * s;
        return float3(
            4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s);
    }

    float3 linearToSrgb(float3 c) {
        c = clamp(c, 0.0, 1.0);
        return mix(c * 12.92, 1.055 * pow(c, float3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
    }

    // Three OKLCH stops (L, C, hue in radians), evenly spaced
    float3 auroraRamp(float t, float3 s0, float3 s1, float3 s2) {
        float x = clamp(t, 0.0, 1.0) * 2.0;
        float3 a = x < 1.0 ? s0 : s1;
        float3 b = x < 1.0 ? s1 : s2;
        float f = x < 1.0 ? x : x - 1.0;
        f = f * f * (3.0 - 2.0 * f);
        float3 lch = mix(a, b, f);
        return linearToSrgb(oklabToLinear(float3(lch.x, lch.y * cos(lch.z), lch.y * sin(lch.z))));
    }

    constant int AURORA_LAYERS = 1;

    fragment float4 faurora(VOut in [[stage_in]], constant Uniforms& U [[buffer(0)]]) {
        const float amplitude = 1.0, blend = 0.5, height = 0.45, scale = 1.0, glowAmount = 0.6;
        float2 res = float2(U.canvasW, U.canvasH);
        float2 frag = canvasPoint(in.position, U);
        float y = 1.0 - frag.y / res.y;
        float u = frag.x / res.x;
        float X = (frag.x - res.x * 0.5) / res.y;
        float t = U.time;
        float3 s0 = color1(U), s1 = color2(U), s2 = color3(U);

        float3 glow = float3(0.0);
        float cover = 0.0;
        for (int k = 0; k < AURORA_LAYERS; k++) {
            float layer = float(k);
            float seed = layer * 13.7;
            float pace = t * (1.0 - layer * 0.18);
            float warp = snoise2(float2(X * 0.45 * scale + pace * 0.02 + seed, pace * 0.05 + seed));
            float wave = snoise2(float2(X * 0.75 * scale + warp * 0.35 - pace * 0.03 + seed, pace * 0.07 - seed)) * 0.72
                + snoise2(float2(X * 1.6 * scale + warp * 0.5 + pace * 0.04 - seed, pace * 0.1 + seed * 0.5)) * 0.28;
            // Duskbloom's own: the curtain leans, slowly, rather than lying level.
            float hem = height + layer * 0.07 + wave * 0.15 * amplitude + 0.06 * X * sin(pace * 0.021 + 0.8);

            float soft = (0.04 + blend * 0.16) * (1.0 + layer * 0.9);
            float rise = hem - y;
            float low = -soft - glowAmount * 0.14;
            float high = 0.26 + soft * 0.6;
            float body = pow(smoother(low, high, rise), 1.5 + glowAmount * 0.6);
            float lobes = 0.86 + 0.14 * snoise2(float2(X * 0.9 * scale - pace * 0.025 + seed, y * 0.3 + pace * 0.04));
            // Duskbloom's own: fine vertical rays, like an aurora's folds,
            // strongest in the curtain's upper reaches.
            float rays = 0.9 + 0.1 * snoise2(float2(X * 7.0 * scale + warp * 2.0, pace * 0.06 + seed));
            float alpha = clamp(body * lobes * mix(1.0, rays, smoothstep(0.0, 0.3, rise)) * (layer < 0.5 ? 1.0 : 0.32 / layer), 0.0, 1.0);

            float3 tint = auroraRamp(u + 0.05 * sin(pace * 0.08 + layer * 2.3) + layer * 0.1 + max(rise, 0.0) * 0.05, s0, s1, s2);
            glow = 1.0 - (1.0 - glow) * (1.0 - tint * alpha);
            cover = 1.0 - (1.0 - cover) * (1.0 - alpha);
        }

        float dither = (hash01(in.position.xy, U.grainSeed) - 0.5) / 255.0;
        float3 col = glow + bgColor(U) * (1.0 - cover) + dither;
        return float4(clamp(col, 0.0, 1.0), 1.0);
    }

    // Soft Aurora: two soft bands of Perlin noise, one per colour.

    uint3 pcg3d(uint3 v) {
        v = v * 1664525u + 1013904223u;
        v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
        v ^= v >> 16u;
        v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
        return v;
    }

    float3 gradientHash(float3 p) {
        float2 h = float2(pcg3d(as_type<uint3>(int3(p))).xy) * (1.0 / 4294967296.0);
        // As the original: phi = acos(2h.x - 1), theta = 2π h.y, without
        // the inverse trig.
        float cosPhi = 2.0 * h.x - 1.0;
        float sinPhi = sqrt(max(1.0 - cosPhi * cosPhi, 0.0));
        float cosTheta;
        float sinTheta = sincos(6.28318 * h.y, cosTheta);
        return float3(cosTheta * sinPhi, sinTheta * cosPhi, cosPhi);
    }

    float quinticSmooth(float t) {
        float t2 = t * t;
        float t3 = t * t2;
        return 6.0 * t3 * t2 - 15.0 * t2 * t2 + 10.0 * t3;
    }

    float perlin3D(float amplitude, float frequency, float px, float py, float pz) {
        float x = px * frequency;
        float y = py * frequency;
        float fx = floor(x), fy = floor(y), fz = floor(pz);
        float cx = ceil(x), cy = ceil(y), cz = ceil(pz);

        float d000 = dot(gradientHash(float3(fx, fy, fz)), float3(x - fx, y - fy, pz - fz));
        float d100 = dot(gradientHash(float3(cx, fy, fz)), float3(x - cx, y - fy, pz - fz));
        float d010 = dot(gradientHash(float3(fx, cy, fz)), float3(x - fx, y - cy, pz - fz));
        float d110 = dot(gradientHash(float3(cx, cy, fz)), float3(x - cx, y - cy, pz - fz));
        float d001 = dot(gradientHash(float3(fx, fy, cz)), float3(x - fx, y - fy, pz - cz));
        float d101 = dot(gradientHash(float3(cx, fy, cz)), float3(x - cx, y - fy, pz - cz));
        float d011 = dot(gradientHash(float3(fx, cy, cz)), float3(x - fx, y - cy, pz - cz));
        float d111 = dot(gradientHash(float3(cx, cy, cz)), float3(x - cx, y - cy, pz - cz));

        float sx = quinticSmooth(x - fx);
        float sy = quinticSmooth(y - fy);
        float sz = quinticSmooth(pz - fz);
        float ly0 = mix(mix(d000, d100, sx), mix(d010, d110, sx), sy);
        float ly1 = mix(mix(d001, d101, sx), mix(d011, d111, sx), sy);
        return amplitude * mix(ly0, ly1, sz);
    }

    float softGlow(float t, float2 uv, float bandHeight) {
        const float scale = 1.5, bandSpread = 0.45, octaveDecay = 0.1;
        float noiseVal = 0.0;
        float freq = 2.5;
        float amp = 1.0;
        float2 samplePos = uv * scale;
        // The original's third octave adds 1%, so it's left out.
        for (int i = 0; i < 2; i++) {
            noiseVal += perlin3D(amp, freq, samplePos.x, samplePos.y, t);
            amp *= octaveDecay;
            freq *= 2.0;
        }
        // Duskbloom's own: each band tilts and sways across the screen.
        float tilt = 0.07 * sin(t * 0.9 + bandHeight * 9.0) * (uv.x - 0.9) + 0.025 * sin(uv.x * 2.2 + t * 1.3);
        float yBand = uv.y * 10.0 - (bandHeight + tilt) * 10.0;
        return 0.3 * max(exp(bandSpread * (1.0 - 1.1 * abs(noiseVal + yBand))), 0.0);
    }

    constant float SOFT_LAYER_OFFSET = 0.5;

    fragment float4 fsoft(VOut in [[stage_in]], constant Uniforms& U [[buffer(0)]]) {
        float2 res = float2(U.canvasW, U.canvasH);
        float2 screen = canvasPoint(in.position, U) / res.y;
        float t = 0.4 * 0.6 * U.time;

        // The two bands sit a little apart, so each colour shows.
        float glow1 = softGlow(t, screen, 0.56);
        float glow2 = softGlow(t + SOFT_LAYER_OFFSET, screen, 0.42);
        float3 col = 1.5 * (glow1 * color1(U) + glow2 * color2(U));

        float dither = (hash01(in.position.xy, U.grainSeed) - 0.5) / 255.0;
        float alpha = clamp(length(col), 0.0, 1.0);
        float3 lit = clamp(clamp(col, 0.0, 1.0) * alpha + dither, 0.0, alpha);
        return float4(clamp(lit + bgColor(U) * (1.0 - alpha), 0.0, 1.0), 1.0);
    }

    // Orb: a glowing ring with a highlight running round it.

    float3 hash33(float3 p3) {
        p3 = fract(p3 * float3(0.1031, 0.11369, 0.13787));
        p3 += dot(p3, p3.yxz + 19.19);
        return -1.0 + 2.0 * fract(float3(p3.x + p3.y, p3.x + p3.z, p3.y + p3.z) * p3.zyx);
    }

    float snoise3(float3 p) {
        const float K1 = 0.333333333;
        const float K2 = 0.166666667;
        float3 i = floor(p + (p.x + p.y + p.z) * K1);
        float3 d0 = p - (i - (i.x + i.y + i.z) * K2);
        float3 e = step(float3(0.0), d0 - d0.yzx);
        float3 i1 = e * (1.0 - e.zxy);
        float3 i2 = 1.0 - e.zxy * (1.0 - e);
        float3 d1 = d0 - (i1 - K2);
        float3 d2 = d0 - (i2 - K1);
        float3 d3 = d0 - 0.5;
        float4 h = max(0.6 - float4(dot(d0, d0), dot(d1, d1), dot(d2, d2), dot(d3, d3)), 0.0);
        float4 n = h * h * h * h * float4(dot(d0, hash33(i)), dot(d1, hash33(i + i1)), dot(d2, hash33(i + i2)), dot(d3, hash33(i + 1.0)));
        return dot(float4(31.316), n);
    }

    float light1(float intensity, float attenuation, float dist) { return intensity / (1.0 + dist * attenuation); }
    float light2(float intensity, float attenuation, float dist) { return intensity / (1.0 + dist * dist * attenuation); }

    float4 orbDraw(float2 uv, float time, float swirl, float orbit, float3 c1, float3 c2, float3 c3, float3 bg) {
        float len = length(uv);
        float2 dir = len > 0.0001 ? uv / len : float2(1.0, 0.0);
        float ang = atan2(dir.y, dir.x);
        float invLen = len > 0.0 ? 1.0 / len : 0.0;
        float bgLuminance = dot(bg, float3(0.299, 0.587, 0.114));

        float n0 = snoise3(float3(uv * 0.65, time * 0.5)) * 0.5 + 0.5;
        float r0 = mix(0.76, 0.84, n0);
        float d0 = distance(uv, (r0 * invLen) * uv);
        float v0 = light1(1.0, 10.0, d0);
        v0 *= smoothstep(r0 * 1.05, r0, len);
        float innerFade = smoothstep(r0 * 0.8, r0 * 0.95, len);
        v0 *= mix(innerFade, 1.0, bgLuminance * 0.7);
        float body = smoothstep(0.6, 0.8, len);
        float cl = cos(ang + swirl) * 0.5 + 0.5;

        float2 head = float2(cos(orbit), sin(orbit));
        float d = distance(uv, head * r0);
        float lag = atan2(head.x * dir.y - head.y * dir.x, dot(dir, head));
        float trail = smoothstep(0.0, 0.35, lag) * exp(-max(lag, 0.0) * 2.6);
        // Duskbloom's own: a fainter highlight runs the other way round.
        float2 head2 = float2(cos(-orbit * 0.6 + 2.6), sin(-orbit * 0.6 + 2.6));
        float v1 = light2(1.5, 5.0, d) + trail * 0.6 + light2(0.55, 9.0, distance(uv, head2 * r0));
        v1 *= light1(1.0, 50.0, d0);
        float band = v0 * smoothstep(1.0, mix(0.6, 1.0, n0 * 0.5), len) * body;
        float heat = pow(clamp(band / 0.82, 0.0, 1.0), 3.0);
        float bloom = light2(1.0, 160.0, max(len - r0, 0.0)) * smoothstep(0.4, 0.0, len - r0) * step(r0, len);

        float v2 = smoothstep(1.0, mix(0.6, 1.0, n0 * 0.5), len);
        float v3 = body;
        float3 colBase = mix(c1, c2, cl);
        float fadeAmount = mix(1.0, 0.1, bgLuminance);

        float3 darkCol = mix(c3, colBase, v0);
        darkCol = (darkCol + v1) * v2 * v3 + mix(colBase, float3(1.0), 0.25) * heat * 0.28;
        darkCol = clamp(darkCol + colBase * bloom * 0.1, 0.0, 1.0);

        float3 lightCol = (colBase + v1) * mix(1.0, v2 * v3, fadeAmount);
        lightCol = mix(bg, lightCol, clamp(v0, 0.0, 1.0));
        lightCol = clamp(mix(lightCol, float3(1.0), clamp(v1 * 0.35, 0.0, 0.6)), 0.0, 1.0);

        float3 finalCol = mix(darkCol, lightCol, bgLuminance);
        float alpha = max(max(finalCol.r, finalCol.g), finalCol.b);
        return float4(finalCol / (alpha + 1e-5), alpha);
    }

    constant float ORB_SIZE = 0.85;

    fragment float4 forb(VOut in [[stage_in]], constant Uniforms& U [[buffer(0)]]) {
        float2 res = float2(U.canvasW, U.canvasH);
        float2 frag = canvasPoint(in.position, U);
        float2 uv = (frag - res * 0.5) / min(res.x, res.y) * 2.0 / ORB_SIZE;
        float t = U.time;
        // Duskbloom's own: the ring breathes a little out of round.
        uv *= float2(1.0 + 0.035 * sin(t * 0.17), 1.0 - 0.035 * sin(t * 0.17));
        float3 bg = bgColor(U);
        float4 col = orbDraw(uv, t, t * 0.12, t * 0.25, color1(U), color2(U), color3(U), bg);
        float dither = (hash01(in.position.xy, U.grainSeed) - 0.5) / 255.0;
        float alpha = clamp(col.a + dither, 0.0, 1.0);
        return float4(clamp(col.rgb * alpha * alpha + bg * (1.0 - alpha), 0.0, 1.0), 1.0);
    }

    // Blinds: gradient slats that sway, under a slowly drifting spotlight.

    float blindHash(float2 p) {
        float3 q = fract(float3(p.xyx) * 0.1031);
        q += dot(q, q.yzx + 33.33);
        return fract((q.x + q.y) * q.z);
    }

    float3 blindsGradient(float t, float3 a, float3 b, float3 c) {
        float x = clamp(t, 0.0, 1.0) * 2.0;
        return x < 1.0 ? mix(a, b, x) : mix(b, c, x - 1.0);
    }

    constant float BLINDS_SLAT_WIDTH = 110.0;   // points
    constant float BLINDS_SPOT_RADIUS = 1.2;
    constant float BLINDS_NOISE = 0.3;
    constant float BLINDS_LEAN = 0.12;          // horizontal shift per point of height

    fragment float4 fblinds(VOut in [[stage_in]], constant Uniforms& U [[buffer(0)]]) {
        const float shine = 0.4, relief = 0.5, glowAmount = 0.4, sway = 0.35;
        float2 res = float2(U.canvasW, U.canvasH);
        float2 frag = canvasPoint(in.position, U);
        float2 uv0 = frag / res;
        float time = U.time;

        float count = max(1.0, round(res.x / BLINDS_SLAT_WIDTH));
        // Duskbloom's own: the slats lean, about 7° off vertical.
        float across = uv0.x + BLINDS_LEAN * (frag.y - 0.5 * res.y) / res.x;
        float stripePhase = across * count;
        float3 base = blindsGradient(across, color1(U), color2(U), color3(U));

        // The spotlight wanders where the pointer would be.
        float2 light = res * float2(0.5 + 0.28 * sin(time * 0.11), 0.5 + 0.22 * sin(time * 0.083 + 1.3));
        float d = length(uv0 - light / res);
        float spot = 1.0 - 2.0 * (d / BLINDS_SPOT_RADIUS);

        float slat = floor(stripePhase);
        float s = stripePhase - slat;
        float stripeAA = clamp(count * 1.25 / min(res.x, res.y), 0.001, 0.12);
        float edgeBlend = 1.0 - smoothstep(0.0, stripeAA, min(s, 1.0 - s));
        float ramp = mix(s, 0.5, edgeBlend);

        float reach = BLINDS_SPOT_RADIUS * min(res.x, res.y);
        float2 toLight = light - frag;
        float nearLight = exp(-dot(toLight, toLight) / (reach * reach));

        float tilt = sway * 0.5 * sin(time * 0.9 + slat * 0.55) * (0.6 + 0.4 * sin(time * 0.37 + slat * 0.21));
        float edge = ramp;
        ramp = pow(clamp(ramp, 0.0, 1.0), exp(tilt * 0.9));
        float crease = relief * 0.38 * smoothstep(0.62, 1.0, ramp);
        float e = (edge - 0.035) / 0.07;
        float sheen = shine * exp(-e * e) * (0.3 + 0.7 * nearLight) * (1.0 - edgeBlend);

        float3 lit = float3(spot);
        float3 revealSignal = lit + base - float3(ramp + crease);
        float3 haze = base * glowAmount * 0.4 * smoothstep(0.0, 1.0, spot) * (0.4 + 0.6 * ramp);
        float3 col = revealSignal + haze + mix(base, float3(1.0), 0.45) * sheen * 0.7;
        float3 over = max(col - 0.8, 0.0);
        col = min(col, float3(0.8)) + 0.2 * (1.0 - exp(-over / 0.2));

        float luma = dot(clamp(col, 0.0, 1.0), float3(0.2126, 0.7152, 0.0722));
        float grainTime = fmod(floor(time * 24.0), 997.0) * 17.13;
        float2 px = in.position.xy;
        float grain = 0.5 * (blindHash(px + grainTime) + blindHash(px.yx + grainTime * 1.7)) - 0.5;
        col += grain * BLINDS_NOISE * (0.45 + 0.55 * smoothstep(0.0, 0.5, luma));
        return float4(clamp(col, 0.0, 1.0), 1.0);
    }

    // B-Wall: a wall of glowing vertical threads in the dark. Soft clouds
    // of colour drift behind it and light the threads they pass; now and
    // then a band of red light swells up across the middle. At the top and
    // bottom it fades out of view into a drifting haze.
    // Original to Duskbloom.

    constant float BWALL_PITCH = 9.0;     // points between threads, on average

    // Three octaves: the light is soft, so a fourth wouldn't show.
    float bwallFbm(float2 p) {
        float sum = 0.0, amp = 0.5;
        for (int i = 0; i < 3; i++) {
            sum += amp * noise(p);
            p = float2(1.6 * p.x - 1.2 * p.y, 1.2 * p.x + 1.6 * p.y) + float2(7.3, 2.9);
            amp *= 0.5;
        }
        return sum / 0.875;
    }

    // The light behind the wall at `p` (short side = 1): how bright, and
    // how cool.
    float2 bwallLight(float2 p, float t) {
        float2 q = float2(p.x * 1.6, p.y * 0.9);
        float n = noise(q * 0.7 + float2(0.0, t * 0.04));
        float2 w = float2(n, 0.5 + 0.5 * sin(n * 4.0 + 1.3));  // one layer warps both ways
        float f = bwallFbm(q + 2.0 * w + float2(t * 0.02, 0.0));
        // A hot patch wanders along the wall.
        float2 hot = float2(0.6 * sin(t * 0.045), 0.15 * sin(t * 0.07 + 1.0));
        float2 d = (p - hot) * float2(0.8, 1.2);
        float glow = exp(-dot(d, d) * 1.8);
        float v = smoothstep(0.4, 0.7, f) * (0.55 + 1.0 * glow) + 0.5 * glow * f;
        float cool = smoothstep(0.35, 0.85, w.y);
        return float2(v, cool);
    }

    // The threads at a point, 0 to ~1, for the red, middle and blue
    // fringes at once: unevenly spaced, each with its own width and
    // brightness, beaded along its length and swaying a little.
    float3 bwallThreads(float2 frag, float t) {
        float3 sum = float3(0.0);
        // This cell's thread and the nearer neighbour's: one further off
        // is too far to show.
        float cell = floor(frag.x / BWALL_PITCH);
        float side = frag.x / BWALL_PITCH - cell < 0.5 ? -1.0 : 1.0;
        for (int k = 0; k < 2; k++) {
            float id = cell + float(k) * side;
            float2 h = float2(pcg2d(uint2(int2(int(id) + 4096, 17)))) * (1.0 / 4294967296.0);
            float h3 = fract(h.x * 7.13 + h.y * 3.71);
            float x0 = (id + 0.2 + 0.6 * h.x) * BWALL_PITCH + 1.2 * sin(frag.y * 0.011 + t * 0.35 + id * 0.7);
            float inv = 1.0 / (0.8 + 1.4 * h.y);
            float d = (frag.x - x0) * inv, f = 0.5 * inv;  // the fringes sit half a point either side
            float bright = 0.3 + 0.7 * h3 * (0.65 + 0.35 * sin(t * 0.3 + id * 1.3));
            float bead = 0.8 + 0.2 * cos((frag.y / 3.4 + h.x * 10.0) * 2.0 * M_PI_F);
            float3 dd = float3(d + f, d, d - f);
            sum += exp(-dd * dd) * (bright * bead);
        }
        return sum;
    }

    // Red light swelling up from behind the wall now and then: a bright
    // horizontal core in a softer cloud. Up to two at once, each on its own
    // uneven beat. 0 to ~1.5.
    float bwallGlow(float2 frag, float2 res, float unit, float t) {
        float glow = 0.0;
        for (int k = 0; k < 2; k++) {
            float u = t / (20.0 + 7.0 * float(k)) + float(k) * 0.43;
            float n = floor(u), ph = u - n;
            float h1 = hash01(float2(n + 9000.0, float(k) * 19.0 + 1.0), 9u);
            float h2 = hash01(float2(n + 9000.0, float(k) * 19.0 + 2.0), 9u);
            float h3 = hash01(float2(n + 9000.0, float(k) * 19.0 + 3.0), 9u);
            float env = smoothstep(0.0, 0.45, ph) * smoothstep(1.0, 0.6, ph) * step(0.2, h3);
            if (env <= 0.0) continue;  // the same for every pixel, so skipping is free
            float2 c = float2((0.2 + 0.6 * h1) * res.x, 0.5 * res.y);  // across the middle
            float2 d = (frag - c) / unit;
            if (abs(d.y) > 0.7) continue;  // too far above or below to show
            // The core's edge wavers, so it isn't a clean stripe; mixed
            // waves, as cheap as they come.
            float x = d.x * 6.0 + h3 * 9.0;
            float edge = 0.035 * (1.0 + 0.3 * sin(x + t * 0.3) + 0.2 * sin(x * 2.3 - t * 0.2) + 0.1 * sin(x * 4.1 + t * 0.5));
            float core = exp(-d.y * d.y / (edge * edge) - d.x * d.x / (0.6 + 0.5 * h3));
            float2 e = d * float2(0.9, 2.2);
            float cloud = exp(-dot(e, e) * 3.0) * (0.75 + 0.25 * sin(d.x * 9.0 + d.y * 5.0 - t * 0.15)
                                                  + 0.2 * sin(d.x * 17.0 - d.y * 11.0 + t * 0.1));
            glow += env * (core + 0.6 * cloud);
        }
        return glow;
    }

    fragment float4 fbwall(VOut in [[stage_in]], constant Uniforms& U [[buffer(0)]]) {
        float2 res = float2(U.canvasW, U.canvasH);
        float2 frag = canvasPoint(in.position, U);
        float unit = min(res.x, res.y);
        float t = U.time;
        float3 bg = bgColor(U), light = color1(U), mid = color2(U);

        // The wall fills the screen. The middle stays lit, an oval
        // following the screen's shape; darkness drifts in only around it.
        float2 p = (frag - 0.5 * res) / unit;
        float2 l = bwallLight(p, t);
        float2 o = (frag / res - 0.5) * 2.0;  // -1 to 1 across and up
        float edges = smoothstep(0.62, 1.2, length(o));
        float v = mix(0.62 + 0.4 * l.x, l.x, edges);
        float red = bwallGlow(frag, res, unit, t);
        float3 tint = mix(mid, color3(U), 0.85 * l.y);  // color3: the cool colour, from Engine
        float3 col = mix(bg, tint, smoothstep(0.03, 0.5, v));
        col = mix(col, light, smoothstep(0.5, 1.0, v));
        col += smoothstep(0.95, 1.3, v) * 0.3;  // white-hot where it's brightest

        // The wall: its threads, with faint red and blue fringes.
        float3 th = bwallThreads(frag, t);
        th = mix(float3(th.g), th, 0.5);
        float3 c = bg + (col - bg) * (0.08 + 1.8 * th);
        c += mid * red * (0.22 + 1.1 * th);  // the red light, on and between the threads

        // A haze at the top and bottom, lit by the wall and slowly
        // drifting, that thickens and darkens towards the edge, so the wall
        // fades out of view. Only worked out near the edges.
        float e = min(frag.y, res.y - frag.y);
        if (e < 0.2 * res.y) {
            float2 m = frag / unit;
            float far = frag.y < 0.5 * res.y ? 0.0 : 37.0;  // top and bottom drift apart
            float drift = noise(float2(m.x * 2.5 - t * 0.05 + far, m.y * 7.0 + t * 0.02))
                        + 0.5 * noise(float2(m.x * 6.0 + t * 0.07, m.y * 14.0 - t * 0.03 + far));
            float band = 0.14 * res.y * (0.8 + 0.4 * noise(float2(m.x * 1.5 + 20.0 + far, t * 0.04)));
            float cover = 1.0 - smoothstep(0.0, band, e);
            float haze = cover * mix(smoothstep(0.35, 1.1, drift), 1.0, cover * cover);
            float3 lit = bg * 0.5 + (col - bg) * 0.6 + mid * red * 0.4;
            c = mix(c, mix(lit, bg * 0.35, cover * cover), haze);
        }
        c += (hash01(in.position.xy, U.grainSeed) - 0.5) / 255.0;
        return float4(clamp(c, 0.0, 1.0), 1.0);
    }
    """
}
