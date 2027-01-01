// SPDX-License-Identifier: MIT
// Linux file descriptors, no-replace publication and parser isolation.
#define _GNU_SOURCE
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#include <string.h>
#include <errno.h>
#include <limits.h>

int CIREAD(char *path, char *src) {
    int fd = open(path, O_RDONLY|O_NONBLOCK|O_NOFOLLOW|O_CLOEXEC);
    if (fd < 0) return -1;
    struct stat st;
    int n = 0;
    if (fstat(fd, &st) || !S_ISREG(st.st_mode)) n = -1;
    while (n >= 0 && n < 262145) {
        ssize_t k = read(fd, src+n, 262145-n);
        if (k == -1 && errno == EINTR) continue;
        if (k <= 0) {
            if (k) n = -1;
            break;
        }
        n += k;
    }
    return close(fd) ? -1 : n;
}

extern int ci_events(const char *, int, int, int, char *);
struct result { int count; char bytes[262144*43]; };

int CIPARSE(char *src, int n, int free_format, int generated, char *rows) {
    struct result *r = mmap(NULL, sizeof *r, PROT_READ|PROT_WRITE,
                            MAP_SHARED|MAP_ANONYMOUS, -1, 0);
    if (r == MAP_FAILED) return -1;
    pid_t pid = fork();
    if (!pid) {
        alarm(5);
        struct rlimit limit = {256<<20,256<<20}, zero = {0,0};
        int fd = open("/dev/null", O_WRONLY);
        if (setrlimit(RLIMIT_AS,&limit) || setrlimit(RLIMIT_CORE,&zero) ||
            dup2(fd,1)<0 || dup2(fd,2)<0) _exit(1);
        r->count = ci_events(src,n,free_format,generated,r->bytes);
        _exit(0);
    }
    int status, count = -1;
    if (pid > 0) {
        pid_t got;
        do { got = waitpid(pid,&status,0); } while (got<0 && errno==EINTR);
        if (got==pid && WIFEXITED(status) && !WEXITSTATUS(status)
            && r->count>0 && r->count<=262144) {
            count = r->count;
            memcpy(rows,r->bytes,count*43);
        }
    }
    munmap(r,sizeof *r);
    return count;
}

static int stage(char *path, const char *buf, int n) {
    int fd = mkstemp(path);
    if (fd < 0) return -1;
    int bad = fchmod(fd,0600) || write(fd,buf,n)!=n || fsync(fd);
    if (close(fd) || bad) {
        unlink(path);
        return -1;
    }
    return 0;
}

int CIWRITE(char *out, char *src, int n, char *map, int m) {
    char final[PATH_MAX], a[PATH_MAX], b[PATH_MAX];
    if (strlen(out) + sizeof ".map.json" > sizeof final) return -1;
    snprintf(final,sizeof final,"%s.map.json",out);
    snprintf(a,sizeof a,"%s.XXXXXX",out);
    snprintf(b,sizeof b,"%s.XXXXXX",out);
    if (stage(a,src,n)) return -1;
    int rc = -1;
    if (!stage(b,map,m)) {
        if (!link(b,final)) {
            rc = link(a,out);
            if (rc) unlink(final);
        }
        unlink(b);
    }
    unlink(a);
    return rc;
}
