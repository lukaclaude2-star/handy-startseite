// Port of the approved demo. All lengths are design units on a 390 wide screen.
#include <metal_stdlib>
using namespace metal;

struct Uniforms {
    float4 frame;   // time, rise, wet, look
    float4 view;    // pixels per unit, screen height in units
    float4 low, high, sky;
    float4 taps[4]; // x, z, start time
};

constant float W = 390., HOR = 250., F = 430.;

vertex float4 landscapeVertex(uint id [[vertex_id]]) {
    return float4(id == 1 ? 3. : -1., id == 2 ? 3. : -1., 0., 1.);
}

static float glmod(float x, float y) { return x - y * floor(x / y); }

static float hash(float2 p) {
    float3 q = fract(float3(p.xyx) * .1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

static float tapWave(float2 p, constant Uniforms &u) {
    float w = 0.;
    for (int i = 0; i < 4; i++) {
        float age = u.frame.x - u.taps[i].z;
        if (age < 0. || age > 4.) continue;
        float off = length(p - u.taps[i].xy) - age * 3.2;
        w += exp(-off * off * 3.) * (1. - age / 4.);
    }
    return w;
}

static float height(float2 p, constant Uniforms &u) {
    float h = .55 * sin(p.x * .95 + 1.4 * sin(p.y * .31)) * sin(p.y * .62 + 1.3)
            + .34 * sin(p.x * .47 - p.y * .41 + 2.)
            + .17 * sin(p.x * 1.63 + p.y * 1.07) + .09 * sin(p.y * 2.1 - p.x * .8);
    h *= mix(.55, 2.05, smoothstep(.2, 3.8, abs(p.x)));
    return (h + tapWave(p, u) * .22) * u.frame.y;
}

static float noise(float2 p) {
    float2 i = floor(p), f = fract(p);
    f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + float2(1, 0)), f.x), mix(hash(i + float2(0, 1)), hash(i + 1.), f.x), f.y);
}

static float3 starLayer(float2 px, float size, float density, float radius, float time) {
    float2 g = px / size, id = floor(g);
    if (hash(id) > density) return float3(0);
    float2 at = .15 + .7 * float2(hash(id + 17.3), hash(id + 41.9));
    float d = length((g - id - at) * size), power = .35 + .65 * hash(id + 7.1);
    float twinkle = .7 + .3 * sin(time * (.7 + 2.2 * hash(id + 3.3)) + 6.283 * hash(id + 11.));
    float3 hue = mix(float3(.72, .83, 1.), float3(1., .9, .78), step(.78, hash(id + 29.)));
    float core = exp(-d * d / (radius * radius));
    float halo = exp(-d / (radius * 3.2)) * .22 * step(.8, power);
    return hue * (core + halo) * power * twinkle;
}

static float3 starSky(float2 px, float time, float look) {
    float2 q = px + float2(time * .9 + look * 14., 0.);
    float along = (px.x * .45 + px.y - 150.) / 75.;
    float band = exp(-along * along);
    float2x2 turnBy = float2x2(float2(.8, .6), float2(-.6, .8));
    float dust = noise(q / 46.) * .5 + noise(turnBy * q / 23.) * .3 + noise(turnBy * turnBy * q / 9.) * .2;
    float3 s = starLayer(q, 13., .14 + band * .34, .55, time) * .6
             + starLayer(q + 300., 31., .2, .9, time)
             + starLayer(q + 900., 83., .24, 1.35, time) * 1.15
             + float3(.34, .40, .66) * band * dust * dust * .24;
    float turn = floor(time / 7.), age = fract(time / 7.) * 7.;
    if (age < 1.1) {
        float2 from = float2(60. + 260. * hash(float2(turn, 2.)), 30. + 90. * hash(float2(turn, 5.)));
        float2 way = normalize(float2(hash(float2(turn, 8.)) > .5 ? 1. : -1., .42));
        float2 rel = px - (from + way * age * 190.);
        float back = clamp(dot(rel, -way), 0.f, 70.f);
        float side = length(rel + way * back);
        s += float3(.85, .92, 1.) * exp(-side * side / 1.1) * (1. - back / 70.) * sin(age / 1.1 * 3.14159) * .9;
    }
    return s;
}

fragment float4 landscapeFragment(float4 position [[position]], constant Uniforms &u [[buffer(0)]]) {
    float time = u.frame.x, wet = u.frame.z, look = u.frame.w;
    float3 low = u.low.xyz, high = u.high.xyz;
    float2 px = position.xy / u.view.x;
    float3 dir = normalize(float3((px.x - W / 2.) / F, (HOR - px.y) / F, 1.));
    float3 eye = float3(look * 1.6, 2.75, time * .55);

    float up = max(0.f, dir.y);
    float veil = sin(dir.x * 5. + time * .11 + 2.5 * sin(dir.y * 7. - time * .07));
    float3 air = u.sky.xyz * (1.35 * exp(-up * 4.5) + .12)
               + high * .13 * pow(.5 + .5 * veil, 3.) * smoothstep(.02, .16, up) * exp(-up * 3.) * (1. - wet);
    if (up > .02) air += starSky(px, time, look) * smoothstep(.02, .2, up) * (1. - wet);

    float t = .6, last = .6;
    bool hit = false;
    for (int i = 0; i < 150; i++) {
        float3 p = eye + dir * t;
        float gap = p.y - height(p.xz, u);
        if (gap < 0.) { hit = true; break; }
        if (t > 34. || (dir.y > 0. && p.y > 3.)) break;
        last = t;
        t += max(.025 + t * .006, gap * .42);
    }
    if (hit) for (int i = 0; i < 7; i++) {
        float m = (last + t) * .5;
        float3 p = eye + dir * m;
        if (p.y < height(p.xz, u)) t = m; else last = m;
    }
    if (!hit) t = 34.;
    float3 p = eye + dir * t;
    float h = height(p.xz, u);

    float v = h * 7., w = max(fwidth(v), 1e-4f);
    float d = abs(fract(v - .5) - .5) / w;
    float major = 1. - step(.5, glmod(floor(v + .5), 5.));
    float line = (1. - smoothstep(major * .7, 1.1 + major * .9, d)) * (1. - smoothstep(.22, .6, w));
    float glow = exp(-d * .3) * major * (1. - smoothstep(.1, .35, w));

    float2 e = float2(.06, 0.);
    float3 n = normalize(float3(height(p.xz - e.xy, u) - height(p.xz + e.xy, u), 2. * e.x,
                                height(p.xz - e.yx, u) - height(p.xz + e.yx, u)));
    float light = max(0.f, dot(n, normalize(float3(-.5, .6, .4))));
    float rim = pow(1. - max(0.f, dot(n, -dir)), 4.);

    float3 tint = mix(low, high, smoothstep(-.6, 1.1, h));
    tint = mix(tint, float3(dot(tint, float3(.3, .5, .2))) * float3(.75, .95, 1.2), wet * .7);
    float away = length(p.xz - eye.xz);
    float ring = away - glmod(time, 6.) * 7.;
    float pulse = exp(-ring * ring * .9) + tapWave(p.xz, u) * 1.6;

    float3 ground = float3(.006, .012, .028) + tint * (.035 + .085 * light * light) + tint * rim * .12;
    ground += tint * line * (.55 + .45 * major + pulse * 1.3);
    ground += tint * glow * (.28 + pulse * .5);
    ground += tint * pulse * .08;

    float2 rc = floor(p.xz * 2.2);
    float life = fract(time * .9 + hash(rc));
    float2 off = fract(p.xz * 2.2) - .3 - .4 * float2(hash(rc + 3.), hash(rc + 9.));
    ground += float3(.5, .7, .9) * wet * (1. - smoothstep(0., .035, abs(length(off) - life * .3))) * (1. - life) * exp(-t * .14);

    float fogDepth = t * (.062 + wet * .03);
    float fog = hit ? 1. - exp(-fogDepth * fogDepth) : 1.;
    float3 col = mix(ground, air, fog);

    float2 q = float2((px.x + px.y * .16) / 7., px.y / 90. - time * 7.);
    float lane = hash(float2(floor(q.x), 1.));
    float drop = step(.82, hash(float2(floor(q.x), floor(q.y + lane * 9.))))
               * smoothstep(.0, .5, fract(q.y + lane * 9.)) * (1. - smoothstep(.0, .16, abs(fract(q.x) - .5)));
    col += float3(.35, .5, .65) * drop * wet * .3;

    float2 size = float2(W, u.view.y);
    col *= 1. - .35 * smoothstep(.45, 1.1, length((px - size * .5) / size) * 1.5);
    col += (hash(position.xy) - .5) / 255.;
    return float4(col, 1.);
}
