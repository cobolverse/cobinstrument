       IDENTIFICATION DIVISION.
       PROGRAM-ID. SORTER.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  BATCH-NO PIC 9 VALUE 0.
       01  SLOT-NO  PIC 9 VALUE 0.
       01  PACKS    PIC 99 VALUE 0.
       PROCEDURE DIVISION.
       SORT-PACKS.
           PERFORM UNTIL BATCH-NO = 2
               MOVE 0 TO SLOT-NO
               PERFORM UNTIL SLOT-NO = 3
                   ADD 1 TO PACKS
                   ADD 1 TO SLOT-NO
               END-PERFORM
               ADD 1 TO BATCH-NO
           END-PERFORM
           DISPLAY "PACKS " PACKS
           STOP RUN.
