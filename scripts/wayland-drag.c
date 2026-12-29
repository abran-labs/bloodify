// Included by the private copy of ui/linux/shell_linux.c.
void bl_wayland_drag(uint64_t host) {
#if UI_LINUX_HAS_SHELL
    BORROW_SHELL(s, host);
    if (!s || s->dead || s->kind != UI_SURFACE_WAYLAND || !s->ptr_down ||
        !s->xdg_top || !s->wl_seat || !s->wl_dpy) return;
    xdg_toplevel_move(s->xdg_top, s->wl_seat, s->press_serial);
    if (wl_display_flush(s->wl_dpy) < 0 && errno != EAGAIN) shell_die(s);
#else
    (void)host;
#endif
}
