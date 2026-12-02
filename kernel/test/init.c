// SPDX-License-Identifier: GPL-2.0-only
/*
 * Smallest possible userspace for the kernel smoke test: kernel/test/smoke.sh
 * boots the kernel in QEMU with this program as /init. It prints what the
 * test checks, then powers the machine off.
 */
#include <stdio.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/utsname.h>
#include <unistd.h>

static void show_file(const char *path)
{
	char buf[512];
	FILE *f = fopen(path, "r");

	if (!f) {
		printf("SMOKE: cannot read %s\n", path);
		return;
	}
	while (fgets(buf, sizeof(buf), f))
		printf("SMOKE: %s", buf);
	fclose(f);
}

int main(void)
{
	struct utsname u;

	mount("proc", "/proc", "proc", 0, NULL);
	mount("sysfs", "/sys", "sysfs", 0, NULL);

	if (uname(&u) == 0)
		printf("SMOKE: release %s, machine %s\n", u.release, u.machine);
	show_file("/proc/cmdline");
	printf("SMOKE: pid %d, userspace reached\n", getpid());
	printf("SMOKE-OK\n");
	fflush(stdout);

	sync();
	reboot(RB_POWER_OFF);
	return 0;
}
