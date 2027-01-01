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
    if (!strcmp(mode,"bad-depth") && g) {
        for (int i = 0; i < k; ++i) {
            if (!memcmp(r+i*43,"CALL ",5)) {
                memcpy(r+i*43+39,"0042",4);
                break;
            }
        }
    }
    if (g && !strcmp(mode,"bad-header")) memcpy(r+36,"000",3);
    if (g) {
        for (int i=0; i<k-1; ++i) {
            char *row=r+i*43;
            if (!strcmp(mode,"bad-column") && !memcmp(row,"CALL ",5)) {
                memcpy(row+36,"013",3);
                break;
            }
            if (!strcmp(mode,"bad-guard") && !memcmp(row,"IF ",3)) {
                memcpy(row,"MOVE",4);
                break;
            }
            if (!strcmp(mode,"missing-close") && !memcmp(row,"NODE-END",8)) {
                memmove(row,row+43,(k-i-1)*43);
                return k-1;
            }
        }
    }
    if (!strcmp(mode,"bad-order") && g) {
        char *first = NULL;
        for (int i = 0; i < k; ++i) {
            if (memcmp(r+i*43,"CALL ",5)) continue;
            if (first) {
                char tmp[43];
                memcpy(tmp,first,43);
                memcpy(first,r+i*43,43);
                memcpy(r+i*43,tmp,43);
                break;
            }
            first = r+i*43;
        }
    }
    return k;
}

extern int __real_close(int);
int __wrap_close(int fd) {
    int bad = !strcmp(getenv("CI_FAULT"),"close")
        && (fcntl(fd,F_GETFL) & O_ACCMODE)==O_RDWR;
    int rc = __real_close(fd);
    return bad ? -1 : rc;
}
