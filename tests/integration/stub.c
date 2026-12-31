// SPDX-License-Identifier: MIT
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// OTELREC failure stub. Report commands and clobber RETURN-CODE.
int COBOTEL(char *rec) {
    char name[9] = {0};
    sscanf(rec, "%8s", name);
    fprintf(stderr,"%s\n",name);
    memcpy(rec+8+128+55+1,strcmp(name,getenv("FAIL_AT")) ? "00" : "06",2);
    return 93;
}
