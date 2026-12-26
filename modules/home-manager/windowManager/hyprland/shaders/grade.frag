#version 300 es
precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;

layout(location = 0) out vec4 fragColor;

const float SATURATION = 1.06;
const float CONTRAST   = 1.03;
const float LIFT       = 0.004; // keeps shadow detail in the very dark wallpaper-derived palette

void main() {
    vec4 c = texture(tex, v_texcoord);
    vec3 col = c.rgb;

    // Rec.709 luma, so neutrals stay neutral
    float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col = mix(vec3(luma), col, SATURATION);

    col = (col - 0.5) * CONTRAST + 0.5;
    col += LIFT;

    fragColor = vec4(clamp(col, 0.0, 1.0), c.a);
}
