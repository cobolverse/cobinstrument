// SPDX-License-Identifier: MIT
// Linked only into the test binary. Avoid shipping a runtime fault switch.
#include <unistd.h>
#include <stdlib.h>
#include <string.h>
#include <signal.h>
#include <fcntl.h>

extern int __real_ci_events(char *,int,int,int,char *);
int __wrap_ci_events(char *s,int n,int f,int g,char *r) {
    const char *mode = getenv("CI_FAULT");
    if (!strcmp(mode,"timeout")) for (;;) pause();
    if (!strcmp(mode,"crash")) raise(SIGKILL);
    int k = __real_ci_events(s,n,f,g,r);
    if (!strcmp(mode,"truncated")) return k-1;
    if (!strcmp(mode,"offset")) memcpy(r+32,"9999",4);
    if (!strcmp(mode,"scope") && g) memcpy(r,"OTHER",5);
    return k;
}

extern int __real_close(int);
int __wrap_close(int fd) {
    int bad = !strcmp(getenv("CI_FAULT"),"close")
        && (fcntl(fd,F_GETFL) & O_ACCMODE)==O_RDWR;
    int rc = __real_close(fd);
    return bad ? -1 : rc;
}
