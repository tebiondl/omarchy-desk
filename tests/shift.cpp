// Exercise the generated shaders against Hyprland's installed vertex shader on Mesa.
#include <EGL/egl.h>
#include <GLES3/gl32.h>
#include <cassert>
#include <fstream>
#include <iostream>
#include <vector>

constexpr int W = 1920, H = 1200;
constexpr const char* vertex =
#include <hyprland/src/render/shaders/tex320.vert.inc>
;

void attach(GLuint program, GLenum kind, const char* src) {
    auto s = glCreateShader(kind);
    glShaderSource(s, 1, &src, nullptr);
    glCompileShader(s);
    GLint ok;
    glGetShaderiv(s, GL_COMPILE_STATUS, &ok);
    if (!ok) {
        char log[4096] = {};
        glGetShaderInfoLog(s, sizeof(log), nullptr, log);
        std::cerr << log << '\n';
        std::exit(1);
    }
    glAttachShader(program, s);
    glDeleteShader(s);
}

int main(int argc, char** argv) {
    assert(argc == 4);
    auto display = eglGetDisplay(EGL_DEFAULT_DISPLAY);
    assert(eglInitialize(display, nullptr, nullptr));
    EGLConfig cfg;
    EGLint count;
    const EGLint attr[] = {EGL_SURFACE_TYPE, EGL_PBUFFER_BIT, EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT,
                           EGL_RED_SIZE, 8, EGL_GREEN_SIZE, 8, EGL_BLUE_SIZE, 8, EGL_ALPHA_SIZE, 8, EGL_NONE};
    assert(eglChooseConfig(display, attr, &cfg, 1, &count) && count == 1);
    const EGLint dims[] = {EGL_WIDTH, W, EGL_HEIGHT, H, EGL_NONE};
    const EGLint version[] = {EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE};
    auto surface = eglCreatePbufferSurface(display, cfg, dims);
    auto context = eglCreateContext(display, cfg, EGL_NO_CONTEXT, version);
    assert(eglMakeCurrent(display, surface, surface, context));

    GLuint program = glCreateProgram();
    std::ifstream input(argv[1]);
    std::string source((std::istreambuf_iterator<char>(input)), {});
    attach(program, GL_VERTEX_SHADER, vertex);
    attach(program, GL_FRAGMENT_SHADER, source.c_str());
    glBindAttribLocation(program, 0, "pos");
    glBindAttribLocation(program, 1, "texcoord");
    glLinkProgram(program);
    GLint linked;
    glGetProgramiv(program, GL_LINK_STATUS, &linked);
    assert(linked);
    glUseProgram(program);
    const GLfloat matrix[] = {1,0,0, 0,1,0, 0,0,1};
    glUniformMatrix3fv(glGetUniformLocation(program, "proj"), 1, GL_FALSE, matrix);
    const GLfloat vertices[] = {-1,-1, 1,-1, -1,1, 1,1};
    const GLfloat uv[] = {0,0, 1,0, 0,1, 1,1};
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 0, vertices);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 0, uv);
    glEnableVertexAttribArray(0);
    glEnableVertexAttribArray(1);
    std::vector<uint32_t> src(W*H), dst(W*H);
    for (int i = 0; i < W*H; ++i) src[i] = 0xff000001u + i;
    GLuint tex;
    glGenTextures(1, &tex);
    glBindTexture(GL_TEXTURE_2D, tex);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, W, H, 0, GL_RGBA, GL_UNSIGNED_BYTE, src.data());
    glDisable(GL_DITHER);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    glReadPixels(0, 0, W, H, GL_RGBA, GL_UNSIGNED_BYTE, dst.data());
    assert(glGetError() == GL_NO_ERROR);
    const int dx = std::stoi(argv[2]), dy = std::stoi(argv[3]);
    for (int y = 0; y < H; ++y) for (int x = 0; x < W; ++x) {
        const int u = x - dx, v = y - dy;
        const auto expected = u < 0 || u >= W || v < 0 || v >= H ? 0xff000000u : src[v*W+u];
        assert(dst[y*W+x] == expected);
    }
    std::cout << "Shift (" << dx << ", " << dy << ") OK\n";
    eglTerminate(display);
}
