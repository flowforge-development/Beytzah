// absput — one absolute pointer jump via uinput. No portal, no consent.
//
// This is deliberately *not* trusted. The compositor applies pointer
// acceleration to the jump and its absolute space is offset per output
// (measured: a +100 shift past x=1680, and the far right caps ~100px short).
// So the caller treats this as a coarse hint and lets the closed loop produce
// the exact landing. Never press after this alone.
//
//   absput X Y     jump in the compositor's ask space (0..3599, 0..1079)
//
// Exit: 0 sent · 2 no /dev/uinput
#include <fcntl.h>
#include <linux/input.h>
#include <linux/uinput.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/ioctl.h>

#define ASK_W 3600
#define ASK_H 1080

static void fail(const char *m) { fprintf(stderr, "absput: %s\n", m); exit(2); }

static void emit(int fd, int type, int code, int value)
{
    struct input_event ev = {0};
    ev.type = type; ev.code = code; ev.value = value;
    if (write(fd, &ev, sizeof ev) != sizeof ev) fail("write failed");
}

int main(int argc, char **argv)
{
    if (argc < 3) fail("usage: absput X Y");
    int x = atoi(argv[1]), y = atoi(argv[2]);
    if (x < 0) x = 0; if (x >= ASK_W) x = ASK_W - 1;
    if (y < 0) y = 0; if (y >= ASK_H) y = ASK_H - 1;

    int fd = open("/dev/uinput", O_WRONLY | O_NONBLOCK);
    if (fd < 0) fail("no write access to /dev/uinput (group input)");

    ioctl(fd, UI_SET_EVBIT, EV_ABS);
    ioctl(fd, UI_SET_EVBIT, EV_KEY);
    ioctl(fd, UI_SET_EVBIT, EV_SYN);
    ioctl(fd, UI_SET_ABSBIT, ABS_X);
    ioctl(fd, UI_SET_ABSBIT, ABS_Y);
    ioctl(fd, UI_SET_PROPBIT, INPUT_PROP_DIRECT);
    // BTN_LEFT is what makes the compositor treat this as an absolute pointer
    // rather than a touchscreen. Without it the device is created and ignored.
    ioctl(fd, UI_SET_KEYBIT, BTN_LEFT);
    ioctl(fd, UI_SET_KEYBIT, BTN_TOUCH);

    struct uinput_abs_setup ax = { .code = ABS_X,
        .absinfo = { .minimum = 0, .maximum = ASK_W - 1, .resolution = 1 } };
    struct uinput_abs_setup ay = { .code = ABS_Y,
        .absinfo = { .minimum = 0, .maximum = ASK_H - 1, .resolution = 1 } };
    if (ioctl(fd, UI_ABS_SETUP, &ax) < 0) fail("UI_ABS_SETUP ABS_X failed");
    if (ioctl(fd, UI_ABS_SETUP, &ay) < 0) fail("UI_ABS_SETUP ABS_Y failed");

    struct uinput_setup us = { .id = { .bustype = BUS_VIRTUAL,
        .vendor = 0x1209, .product = 0xAB53, .version = 1 } };
    strcpy(us.name, "beytzah-abs");
    if (ioctl(fd, UI_DEV_SETUP, &us) < 0) fail("UI_DEV_SETUP failed");
    if (ioctl(fd, UI_DEV_CREATE) < 0) fail("UI_DEV_CREATE failed");

    usleep(150000);   // compositor pickup

    // Two writes: the first jump is shaped by acceleration, the second is a
    // ~0px delta and lands closer. Still treated as a hint, not a result.
    for (int pass = 0; pass < 2; pass++) {
        emit(fd, EV_ABS, ABS_X, x);
        emit(fd, EV_ABS, ABS_Y, y);
        emit(fd, EV_SYN, SYN_REPORT, 0);
        usleep(25000);
    }
    usleep(50000);

    ioctl(fd, UI_DEV_DESTROY);
    close(fd);
    printf("%d %d\n", x, y);
    return 0;
}
