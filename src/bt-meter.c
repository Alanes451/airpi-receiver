/* AirPi Receiver – Bluetooth level meter.
 * Reads raw S16_LE audio (from the ALSA "file" plugin through a pipe) and
 *  - touches /run/airpi/bt-meter about once a second (heartbeat: a stream is running),
 *  - touches /run/airpi/bt-sound when there is real sound (peak above threshold).
 * Phones (iPhones especially) often stream digital silence right after connecting;
 * that must not count as "playing". Uses ~0 % CPU. */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static void touch(const char *p) {
    int fd = open(p, O_WRONLY | O_CREAT | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW, 0644);
    if (fd >= 0) { futimens(fd, NULL); close(fd); }
}
static double now(void) {
    struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec + t.tv_nsec / 1e9;
}
int main(int argc, char **argv) {
    const char *dir = getenv("BT_METER_DIR") ? getenv("BT_METER_DIR") : "/run/airpi";
    int thresh = argc > 1 ? atoi(argv[1]) : 100;          /* ~ -50 dBFS */
    char hb[256], snd[256];
    snprintf(hb, sizeof hb, "%s/bt-meter", dir);
    snprintf(snd, sizeof snd, "%s/bt-sound", dir);
    static unsigned char buf[16384 + 1];
    size_t carry = 0;
    double last_hb = 0, last_snd = 0;
    for (;;) {
        ssize_t n = read(0, buf + carry, sizeof buf - 1 - carry);
        if (n <= 0) return 0;
        size_t len = carry + (size_t)n, i;
        int peak = 0;
        for (i = 0; i + 1 < len; i += 2) {
            int v = (short)(buf[i] | (buf[i + 1] << 8));
            if (v < 0) v = -v;
            if (v > peak) peak = v;
        }
        carry = len - i;
        if (carry) buf[0] = buf[len - 1];
        double t = now();
        if (t - last_hb >= 1.0) { touch(hb); last_hb = t; }
        if (peak > thresh && t - last_snd >= 0.5) { touch(snd); last_snd = t; }
    }
}
