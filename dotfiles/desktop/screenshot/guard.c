#define _GNU_SOURCE
#include <wayland-client.h>
#include "wlr-layer-shell-client.h"
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

// Transparent, pointer-only layers hold an invisible cursor during capture.
// They never take keyboard focus, so focused-window screenshots still work.
struct output {
    struct wl_output *output;
    struct wl_surface *surface;
    struct zwlr_layer_surface_v1 *layer;
    struct wl_buffer *buffer;
    bool presented;
    struct output *next;
};
static struct wl_display *display;
static struct wl_compositor *compositor;
static struct wl_shm *shm;
static struct zwlr_layer_shell_v1 *shell;
static struct wl_pointer *pointer;
static struct output *outputs;
static bool ready;
static bool pointer_entered;

static void fail(const char *message) {
    fprintf(stderr, "screenshot-pointer-guard: %s\n", message);
    exit(1);
}

static void entered(void *data, struct wl_pointer *p, uint32_t serial,
                    struct wl_surface *surface, wl_fixed_t x, wl_fixed_t y) {
    (void)data; (void)surface; (void)x; (void)y;
    pointer_entered = true;
    wl_pointer_set_cursor(p, serial, NULL, 0, 0);
    wl_display_flush(display);
}
static void left(void *d, struct wl_pointer *p, uint32_t s, struct wl_surface *w) {}
static void motion(void *d, struct wl_pointer *p, uint32_t t, wl_fixed_t x, wl_fixed_t y) {}
static void button(void *d, struct wl_pointer *p, uint32_t s, uint32_t t, uint32_t b, uint32_t state) {}
static void axis(void *d, struct wl_pointer *p, uint32_t t, uint32_t a, wl_fixed_t v) {}
static const struct wl_pointer_listener pointer_listener = {
    .enter=entered, .leave=left, .motion=motion, .button=button, .axis=axis,
};
static void capabilities(void *data, struct wl_seat *seat, uint32_t caps) {
    if ((caps & WL_SEAT_CAPABILITY_POINTER) && !pointer) {
        pointer = wl_seat_get_pointer(seat);
        wl_pointer_add_listener(pointer, &pointer_listener, NULL);
    }
}
static const struct wl_seat_listener seat_listener = {.capabilities=capabilities};

static void frame_done(void *data, struct wl_callback *callback, uint32_t time) {
    struct output *out = data;
    wl_callback_destroy(callback);
    out->presented = true;
}
static const struct wl_callback_listener frame_listener = {.done=frame_done};

static void configured(void *data, struct zwlr_layer_surface_v1 *layer,
                       uint32_t serial, uint32_t width, uint32_t height) {
    struct output *out = data;
    zwlr_layer_surface_v1_ack_configure(layer, serial);
    if (out->buffer) return;
    if (!width || !height || width > 32768 || height > 32768) fail("invalid output size");
    size_t size = (size_t)width * height * 4;
    int fd = memfd_create("screenshot-transparent-layer", MFD_CLOEXEC);
    if (fd < 0 || ftruncate(fd, (off_t)size) < 0) fail("cannot allocate transparent buffer");
    struct wl_shm_pool *pool = wl_shm_create_pool(shm, fd, (int)size);
    out->buffer = wl_shm_pool_create_buffer(pool, 0, width, height, width * 4, WL_SHM_FORMAT_ARGB8888);
    wl_shm_pool_destroy(pool);
    close(fd);
    wl_surface_attach(out->surface, out->buffer, 0, 0);
    wl_surface_damage(out->surface, 0, 0, width, height);
    struct wl_callback *callback = wl_surface_frame(out->surface);
    wl_callback_add_listener(callback, &frame_listener, out);
    wl_surface_commit(out->surface);
}
static void closed(void *data, struct zwlr_layer_surface_v1 *layer) { fail("layer closed before capture finished"); }
static const struct zwlr_layer_surface_v1_listener layer_listener = {.configure=configured, .closed=closed};

static void global(void *data, struct wl_registry *registry, uint32_t name,
                   const char *interface, uint32_t version) {
    if (!strcmp(interface, "wl_compositor"))
        compositor = wl_registry_bind(registry, name, &wl_compositor_interface, 4);
    else if (!strcmp(interface, "wl_shm"))
        shm = wl_registry_bind(registry, name, &wl_shm_interface, 1);
    else if (!strcmp(interface, "zwlr_layer_shell_v1"))
        shell = wl_registry_bind(registry, name, &zwlr_layer_shell_v1_interface, 1);
    else if (!strcmp(interface, "wl_seat")) {
        struct wl_seat *seat = wl_registry_bind(registry, name, &wl_seat_interface, 1);
        wl_seat_add_listener(seat, &seat_listener, NULL);
    } else if (!strcmp(interface, "wl_output")) {
        struct output *out = calloc(1, sizeof(*out));
        if (!out) fail("allocation failed");
        out->output = wl_registry_bind(registry, name, &wl_output_interface, 1);
        out->next = outputs;
        outputs = out;
    }
}
static void removed(void *d, struct wl_registry *r, uint32_t name) {}
static const struct wl_registry_listener registry_listener = {.global=global, .global_remove=removed};

int main(void) {
    struct timespec started;
    clock_gettime(CLOCK_MONOTONIC, &started);
    display = wl_display_connect(NULL);
    if (!display) fail("cannot connect to Wayland");
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registry_listener, NULL);
    if (wl_display_roundtrip(display) < 0 || wl_display_roundtrip(display) < 0)
        fail("cannot read Wayland globals");
    if (!compositor || !shm || !shell || !outputs) fail("required Wayland protocol unavailable");
    for (struct output *out=outputs; out; out=out->next) {
        out->surface = wl_compositor_create_surface(compositor);
        out->layer = zwlr_layer_shell_v1_get_layer_surface(shell, out->surface, out->output,
            ZWLR_LAYER_SHELL_V1_LAYER_OVERLAY, "noctalia-cursor-guard");
        zwlr_layer_surface_v1_set_anchor(out->layer, 15);
        zwlr_layer_surface_v1_set_size(out->layer, 0, 0);
        zwlr_layer_surface_v1_set_exclusive_zone(out->layer, -1);
        zwlr_layer_surface_v1_set_keyboard_interactivity(out->layer, 0);
        zwlr_layer_surface_v1_add_listener(out->layer, &layer_listener, out);
        wl_surface_commit(out->surface);
    }
    for (;;) {
        if (wl_display_dispatch_pending(display) < 0) break;
        bool presented = true;
        for (struct output *out=outputs; out; out=out->next) presented &= out->presented;
        if (presented && (!pointer || pointer_entered) && !ready) {
            // Ensure set_cursor has reached the compositor before allowing capture.
            if (wl_display_roundtrip(display) < 0) fail("Wayland sync failed");
            puts("ready");
            fflush(stdout);
            ready = true;
        }
        wl_display_flush(display);
        struct pollfd fds[] = {{wl_display_get_fd(display), POLLIN, 0}, {STDIN_FILENO, POLLIN, 0}};
        int result = poll(fds, 2, 5000);
        if (result <= 0 || fds[1].revents) break;
        if (fds[0].revents & (POLLERR | POLLHUP)) break;
        if (fds[0].revents & POLLIN && wl_display_dispatch(display) < 0) break;
        struct timespec now;
        clock_gettime(CLOCK_MONOTONIC, &now);
        if (now.tv_sec - started.tv_sec >= 10) break;
    }
    wl_display_disconnect(display);
    return ready ? 0 : 1;
}
