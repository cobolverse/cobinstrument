// SPDX-License-Identifier: MIT
// OTELREC test double. Each call changes RETURN-CODE deliberately.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int COBOTEL(char *rec) {
    static int depth, attempted, ended;
    char command[9], name[129];
    const char *fault = getenv("FAIL_STAGE");
    sscanf(rec,"%8s",command);
    int failed = 0;
    const char *popped = NULL;
    if (strcmp(command,"START")==0) {
        sscanf(rec+8,"%128s",name);
        fprintf(stderr,"%s\n",name);
        ++attempted;
        failed = (attempted==1 && !strcmp(fault,"root"))
              || (attempted==2 && !strcmp(fault,"outer"))
              || (attempted==3 && !strcmp(fault,"inner"))
              || (attempted>1 && !strcmp(fault,"all-children"));
        if (!failed) ++depth;
    } else {
        fprintf(stderr,"%s\n",command);
        if (!strcmp(command,"END")) {
            failed = !strcmp(fault,"depth");
            if (!failed) --depth;
            if (++ended==1 && !strncmp(fault,"popped-",7)) popped=fault+7;
        }
    }
    char *status = rec+8+128+55+1;
    memcpy(status,popped ? popped : (failed ? "06" : "00"),2);
    char *remaining = status+2+55;
    remaining[0] = '0';
    remaining[1] = '0'+depth;
    return 93;
}
