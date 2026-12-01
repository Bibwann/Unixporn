#version 440
// La peau d'une bulle : un disque dont le bord ondule, son anneau de remplissage et ses reflets.
// Recompiler après modification : tools/shaders.sh
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 couleur;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 taille;      // de l'élément, marge comprise (px)
    float rayon;      // au repos (px)
    vec4 onde;        // xy : allongement, z : ride à trois lobes, w : sa phase
    vec4 fond;        // les couleurs arrivent prémultipliées
    vec4 haut;
    vec4 teinte;
    vec4 lisere;
    vec4 clair;
    float part;       // remplissage de l'anneau ; négatif : pas d'anneau
    float reglable;
    float reflet;
};

const float TOUR = 6.2831853;

float forme(float a) {
    return 1.0 + onde.x * cos(2.0 * a) + onde.y * sin(2.0 * a) + onde.z * cos(3.0 * a + onde.w);
}

vec4 poser(vec4 dessous, vec4 dessus, float k) {
    vec4 s = dessus * clamp(k, 0.0, 1.0);
    return s + dessous * (1.0 - s.a);
}

// un point accroché à la peau : il suit sa déformation
vec2 accroche(float a, float retrait) {
    return vec2(cos(a), sin(a)) * (rayon * forme(a) - retrait);
}

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * taille;
    float a = atan(p.y, p.x);
    float r = length(p);
    float R = rayon * forme(a);
    float d = r - R;
    float aa = max(fwidth(r), 0.75);
    float dedans = 1.0 - smoothstep(-aa * 0.5, aa * 0.5, d);

    vec4 c = vec4(0.0);
    c = poser(c, lisere, 0.12 * (1.0 - smoothstep(0.0, 7.0, d)) * step(0.0, d));
    c = poser(c, fond, dedans);

    float h = clamp(p.y / R * 0.5 + 0.5, 0.0, 1.0);
    c = poser(c, haut, dedans * 0.22 * (1.0 - smoothstep(0.0, 0.45, h)));
    c = poser(c, teinte, dedans * 0.20 * smoothstep(0.45, 1.0, h));

    // irisation près du bord, qui tourne avec la ride
    float bande = smoothstep(R - 13.0, R, r) * dedans;
    c = poser(c, mix(haut, teinte, 0.5 + 0.5 * sin(2.0 * a + onde.w + 1.3)), bande * bande * 0.30);
    c = poser(c, lisere, dedans * smoothstep(-1.5 - aa * 0.5, -1.5 + aa * 0.5, d));

    if (part > 0.005) {
        float t = fract(atan(p.x, -p.y) / TOUR);
        float trait = t <= part ? 1.0 - smoothstep(-aa * 0.5, aa * 0.5, abs(r - (R - 7.0)) - 2.0) : 0.0;
        vec2 debut = accroche(-TOUR * 0.25, 7.0);
        vec2 fin = accroche((part - 0.25) * TOUR, 7.0);
        float bouts = min(length(p - debut), length(p - fin)) - 2.0;
        c = poser(c, teinte, max(trait, 1.0 - smoothstep(-aa * 0.5, aa * 0.5, bouts)));
    }
    if (reglable > 0.5) {
        float l = length(p - accroche((max(part, 0.0) - 0.25) * TOUR, 7.0));
        c = poser(c, teinte, 1.0 - smoothstep(6.5 - aa * 0.5, 6.5 + aa * 0.5, l));
        c = poser(c, clair, 1.0 - smoothstep(4.5 - aa * 0.5, 4.5 + aa * 0.5, l));
    }

    // reflets : un trait en haut à gauche, un point en bas à droite
    vec2 centre = vec2(-0.40, -0.64);
    vec2 u = p - centre * rayon * forme(atan(centre.y, centre.x));
    float angle = radians(-36.0);
    vec2 local = vec2(cos(angle) * u.x + sin(angle) * u.y, -sin(angle) * u.x + cos(angle) * u.y);
    float capsule = length(vec2(max(abs(local.x) - 0.11 * rayon, 0.0), local.y)) - 0.09 * rayon;
    c = poser(c, vec4(1.0), reflet * 0.5 * (1.0 - smoothstep(-aa * 0.5, aa * 0.5, capsule)));

    vec2 bas = vec2(0.52, 0.58);
    float point = length(p - bas * rayon * forme(atan(bas.y, bas.x))) - 0.06 * rayon;
    c = poser(c, vec4(1.0), 0.35 * (1.0 - smoothstep(-aa * 0.5, aa * 0.5, point)));

    couleur = c * qt_Opacity;
}
