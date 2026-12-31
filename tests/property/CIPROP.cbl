      *> SPDX-License-Identifier: MIT
      *> Preserve previous output to expose sticky status or action.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CIPROP.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY CIPLAN.
       01  N PIC 9(6).
       01  I PIC 9(6).
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           ACCEPT N
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > N
               ACCEPT CI-PLAN(1:43)
               CALL "CICHECK" USING CI-PLAN
               DISPLAY CI-STATUS CI-ACTION
           END-PERFORM
           MOVE 0 TO RETURN-CODE
           STOP RUN.
