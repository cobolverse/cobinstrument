      *> SPDX-License-Identifier: MIT
      *> Current transcript index and position on a cutaway floor.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. BUILDING.
       DATA DIVISION.
       LINKAGE SECTION.
       01 BUILD-REC.
          02 ACTION-ID        PIC S9(9) COMP-5.
          02 STEP-NO          PIC S9(9) COMP-5.
          02 TOTAL-STEPS      PIC S9(9) COMP-5.
          02 SELECTION-ID     PIC S9(9) COMP-5.
          02 ROOM-ID          PIC S9(9) COMP-5.
          02 RANGE-DEPTH      PIC S9(9) COMP-5.
          02 PLACE-X          PIC S9(9) COMP-5.
          02 PLACE-Z          PIC S9(9) COMP-5.
          02 ELEVATION        PIC S9(9) COMP-5.
       PROCEDURE DIVISION USING BUILD-REC.
       MAIN-LOGIC.
           IF ACTION-ID = 0 MOVE 1 TO STEP-NO END-IF
           IF ACTION-ID = 1 ADD 1 TO STEP-NO END-IF
           IF ACTION-ID = 2 MOVE SELECTION-ID TO STEP-NO END-IF
           IF STEP-NO > TOTAL-STEPS OR STEP-NO < 1
               MOVE 1 TO STEP-NO
           END-IF
           COMPUTE PLACE-X = (ROOM-ID - 1) * 24 - 36
           MOVE -13 TO PLACE-Z
           IF ROOM-ID > 4
               SUBTRACT 96 FROM PLACE-X
               MOVE 13 TO PLACE-Z
           END-IF
           COMPUTE ELEVATION = 3 + RANGE-DEPTH * 4
           GOBACK.
