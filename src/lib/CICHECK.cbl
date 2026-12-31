      *> SPDX-License-Identifier: MIT
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CICHECK.
       DATA DIVISION.
       LINKAGE SECTION.
       COPY CIPLAN.
       PROCEDURE DIVISION USING CI-PLAN.
       MAIN-LOGIC.
           PERFORM DISPATCH
           GOBACK.

       DISPATCH.
           MOVE SPACES TO CI-ACTION
           SET CI-OK TO TRUE
           EVALUATE TRUE
               WHEN CI-EVENT = SPACES
                   SET CI-BAD-STREAM TO TRUE
               WHEN CI-LINE < 1 OR CI-LINE > 4096
               WHEN CI-COLUMN < 1 OR CI-COLUMN > 255
                   SET CI-BAD-STREAM TO TRUE
               WHEN CI-DEPTH > 16
                   SET CI-OVER-LIMIT TO TRUE
               WHEN CI-EVENT = "IF" OR "PERFORM"
                   IF CI-DEPTH + 1 > 16
                       SET CI-OVER-LIMIT TO TRUE
                   END-IF
               WHEN CI-EVENT = "PROCEDURE" OR "FIRST"
                   IF CI-DEPTH NOT = 0
                       SET CI-BAD-STREAM TO TRUE
                   ELSE
                       IF CI-EVENT = "FIRST"
                           MOVE "entry" TO CI-ACTION
                       ELSE
                           MOVE "declarations" TO CI-ACTION
                       END-IF
                   END-IF
               WHEN CI-EVENT = "STOP" OR "GOBACK"
                   IF CI-DEPTH = 0
                       MOVE "exit" TO CI-ACTION
                   ELSE
                       SET CI-UNSUPPORTED TO TRUE
                   END-IF
               WHEN CI-EVENT = "DISPLAY" OR "MOVE" OR "ADD"
               WHEN CI-EVENT = "SUBTRACT" OR "COMPUTE"
               WHEN CI-EVENT = "CONTINUE"
                   CONTINUE
               WHEN OTHER
                   SET CI-UNSUPPORTED TO TRUE
           END-EVALUATE.
