#version 320 es
precision highp float;
precision highp int;
uniform highp sampler2D tex;
in vec2 v_texcoord;
out vec4 fragColor;

void main() {
    ivec2 size = textureSize(tex, 0);
    ivec2 src = ivec2(v_texcoord * vec2(size)) - ivec2(SHIFT_X, SHIFT_Y);
    if (any(lessThan(src, ivec2(0))) || any(greaterThanEqual(src, size)))
        fragColor = vec4(0.0, 0.0, 0.0, 1.0);
    else
        fragColor = texelFetch(tex, src, 0);
}
