      *> SPDX-License-Identifier: MIT
       IDENTIFICATION DIVISION.
       PROGRAM-ID. COBINSTRUMENT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY CIPLAN.
       01  ARG                 PIC X(4096).
       01  SRC-PATH            PIC X(4097).
       01  DST-PATH            PIC X(4097).
       01  FMT                 PIC X(5).
       01  TARGET-FLAG         PIC 9.
       01  FREE-FLAG           BINARY-LONG.
       01  N                   BINARY-LONG.
       01  I                   BINARY-LONG.
       01  J                   BINARY-LONG.
       01  K                   BINARY-LONG.
       01  W                   BINARY-LONG.
       01  E                   BINARY-LONG.
       01  L                   BINARY-LONG.
       01  NL                  BINARY-LONG.
       01  NROWS               BINARY-LONG.
       01  SRC                 PIC X(262145).
       01  INDEXES.
           02 OFFS             BINARY-LONG OCCURS 4097.
           02 FIRST-COL        BINARY-LONG OCCURS 4096.
           02 TOKENS           BINARY-LONG OCCURS 4096.
       01  DATA-STREAM.
           02 ROW-REC OCCURS 262144.
              03 TAG-TEXT      PIC X(32).
              03 Y             PIC 9(4).
              03 X             PIC 9(3).
              03 D             PIC 9(4).
       01  DEPTH-COUNT         BINARY-LONG.
       01  NODE-STACK.
           02 NODE-KIND        PIC X(32) OCCURS 17.
       01  PROGRAM-COUNT       BINARY-LONG.
       01  PARA-COUNT          BINARY-LONG.
       01  PROGRAM-NAME        PIC X(31).
       01  DECL-LINE           BINARY-LONG.
       01  ENTRY-LINE          BINARY-LONG.
       01  EXIT-LINE           BINARY-LONG.
       01  CALL-COUNT          BINARY-LONG.
       01  CODE-TEXT           PIC X(65).
       01  NEW-SRC             PIC X(275000).
       01  MAP-TEXT            PIC X(275000).
       01  SPTR                BINARY-LONG VALUE 1.
       01  MPTR                BINARY-LONG VALUE 1.
       01  OUT-LINE            BINARY-LONG.
       01  INPUT-NO            PIC ZZZ9.
       01  OUTPUT-NO           PIC ZZZ9.
       01  ERR-NO              PIC 99.
       01  ERR-LINE            PIC ZZZ9.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM OPTIONS-IN
           CALL "CIREAD" USING SRC-PATH SRC RETURNING N
           IF N < 0
               MOVE 3 TO ERR-NO PERFORM FAIL-JOB
           END-IF
           PERFORM LINE-INDEX
           CALL "CIPARSE" USING SRC BY VALUE N FREE-FLAG 0
               BY REFERENCE DATA-STREAM RETURNING NROWS
           PERFORM PLAN-EDITS
           PERFORM EMIT-RESULT
           COMPUTE I = SPTR - 1
           CALL "CIPARSE" USING NEW-SRC BY VALUE I FREE-FLAG 1
               BY REFERENCE DATA-STREAM RETURNING NROWS
           PERFORM CHECK-REPARSE
           COMPUTE J = MPTR - 1
           CALL "CIWRITE" USING DST-PATH NEW-SRC BY VALUE I
               BY REFERENCE MAP-TEXT BY VALUE J RETURNING K
           IF K NOT = 0
               MOVE 7 TO ERR-NO PERFORM FAIL-JOB
           END-IF
           MOVE 0 TO RETURN-CODE
           STOP RUN.

       OPTIONS-IN.
           MOVE 2 TO ERR-NO
           MOVE 0 TO ERR-LINE
           ACCEPT I FROM ARGUMENT-NUMBER
           IF I NOT = 6 PERFORM FAIL-JOB END-IF
           PERFORM 4 TIMES
               ACCEPT ARG FROM ARGUMENT-VALUE
               EVALUATE TRUE
                   WHEN ARG = "--format=fixed" AND FMT = SPACES
                       MOVE "fixed" TO FMT
                   WHEN ARG = "--format=free" AND FMT = SPACES
                       MOVE "free" TO FMT
                       MOVE 1 TO FREE-FLAG
                   WHEN ARG = "--instrument=program"
                       AND TARGET-FLAG = 0
                       MOVE 1 TO TARGET-FLAG
                   WHEN ARG = "--source" AND SRC-PATH = SPACES
                       ACCEPT ARG FROM ARGUMENT-VALUE
                       IF ARG = SPACES PERFORM FAIL-JOB END-IF
                       STRING FUNCTION TRIM(ARG TRAILING)
                           LOW-VALUE INTO SRC-PATH
                   WHEN ARG = "--output" AND DST-PATH = SPACES
                       ACCEPT ARG FROM ARGUMENT-VALUE
                       IF ARG = SPACES PERFORM FAIL-JOB END-IF
                       STRING FUNCTION TRIM(ARG TRAILING)
                           LOW-VALUE INTO DST-PATH
                   WHEN OTHER PERFORM FAIL-JOB
               END-EVALUATE
           END-PERFORM.

       FAIL-JOB.
           DISPLAY "CI-" ERR-NO " line=" FUNCTION TRIM(ERR-LINE)
               UPON STDERR
           MOVE ERR-NO TO RETURN-CODE
           STOP RUN.

       LINE-INDEX.
           MOVE 4 TO ERR-NO
           IF N > 262144 PERFORM FAIL-JOB END-IF
           MOVE 1 TO OFFS(1)
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > N
               COMPUTE W = I - OFFS(L + 1) + 1
               COMPUTE ERR-LINE = L + 1
               IF L = 4096 PERFORM FAIL-JOB END-IF
               EVALUATE TRUE
                   WHEN SRC(I:1) = X"0A"
                       IF NL = 2 PERFORM FAIL-JOB END-IF
                       MOVE 1 TO NL
                   WHEN SRC(I:1) = X"0D"
                       IF NL = 1 OR I = N
                           OR SRC(I + 1:1) NOT = X"0A"
                           PERFORM FAIL-JOB
                       END-IF
                       MOVE 2 TO NL
                       ADD 1 TO I
                   WHEN SRC(I:1) < SPACE OR SRC(I:1) > "~"
                   WHEN W > 255
                       PERFORM FAIL-JOB
                   WHEN FREE-FLAG = 0 PERFORM FIXED-COLUMN
               END-EVALUATE
               IF SRC(I:1) = X"0A"
                   ADD 1 TO L
                   COMPUTE OFFS(L + 1) = I + 1
               END-IF
           END-PERFORM
           IF OFFS(L + 1) NOT = N + 1 PERFORM FAIL-JOB END-IF
           MOVE 0 TO ERR-LINE
           IF N = 0 PERFORM REJECT-JOB END-IF.

       FIXED-COLUMN.
           EVALUATE TRUE
               WHEN W > 80
               WHEN W > 72 AND SRC(I:1) NOT = SPACE
               WHEN W < 7 AND SRC(I:1) NOT = SPACE
                   AND SRC(I:1) IS NOT NUMERIC
                   PERFORM FAIL-JOB
               WHEN W = 7
                   EVALUATE SRC(I:1)
                       WHEN " " WHEN "*" WHEN "/" CONTINUE
                       WHEN "D" WHEN "d" WHEN "-" PERFORM REJECT-JOB
                       WHEN OTHER PERFORM FAIL-JOB
                   END-EVALUATE
           END-EVALUATE.

       REJECT-JOB.
           MOVE 5 TO ERR-NO PERFORM FAIL-JOB.

       BAD-STREAM.
           MOVE 0 TO ERR-LINE
           MOVE 6 TO ERR-NO PERFORM FAIL-JOB.

       CHECK-COUNT.
           IF NROWS < 1 OR NROWS > 262144
               PERFORM BAD-STREAM
           END-IF
           IF TAG-TEXT(NROWS) NOT = "FINISH"
               PERFORM BAD-STREAM
           END-IF.

       PLAN-EDITS.
           PERFORM CHECK-COUNT
           PERFORM VARYING E FROM 1 BY 1 UNTIL E >= NROWS
               MOVE Y(E) TO ERR-LINE CI-LINE
               MOVE X(E) TO CI-COLUMN
               MOVE D(E) TO CI-DEPTH
               MOVE TAG-TEXT(E) TO CI-EVENT
               IF CI-EVENT = "OTHER" OR "DIRECTIVE"
                   PERFORM REJECT-JOB
               END-IF
               IF CI-LINE < 1 OR CI-LINE > L
                   OR CI-COLUMN < 1 OR CI-COLUMN >
                       OFFS(CI-LINE + 1) - OFFS(CI-LINE) - NL
                   PERFORM BAD-STREAM
               END-IF
               EVALUATE TRUE
                   WHEN CI-EVENT(1:1) = "@" PERFORM TOKEN-CHECK
                   WHEN CI-EVENT = "PROGRAM" ADD 1 TO PROGRAM-COUNT
                   WHEN CI-EVENT = "PARAGRAPH" ADD 1 TO PARA-COUNT
                   WHEN CI-EVENT = "NODE-END" PERFORM NODE-CLOSE
                   WHEN OTHER PERFORM NODE-START
               END-EVALUATE
           END-PERFORM
           IF DEPTH-COUNT NOT = 0 PERFORM BAD-STREAM END-IF
           MOVE 0 TO ERR-LINE
           IF PROGRAM-COUNT NOT = 1 OR PARA-COUNT NOT = 1
               OR DECL-LINE = 0 OR ENTRY-LINE <= DECL-LINE
               OR EXIT-LINE <= ENTRY-LINE
               PERFORM REJECT-JOB
           END-IF.

       TOKEN-CHECK.
           ADD 1 TO TOKENS(CI-LINE)
           IF FIRST-COL(CI-LINE) = 0
               MOVE CI-COLUMN TO FIRST-COL(CI-LINE)
           END-IF
           EVALUATE E
               WHEN 1 IF CI-EVENT NOT = "@IDENTIFICATION"
                   PERFORM REJECT-JOB END-IF
               WHEN 2 WHEN 9 IF CI-EVENT NOT = "@DIVISION"
                   PERFORM REJECT-JOB END-IF
               WHEN 3 WHEN 5 WHEN 7 WHEN 10 WHEN 13
                   IF CI-EVENT NOT = "@." PERFORM REJECT-JOB END-IF
               WHEN 4 IF CI-EVENT NOT = "@PROGRAM-ID"
                   PERFORM REJECT-JOB END-IF
               WHEN 6 PERFORM CHECK-NAME
               WHEN 8 IF CI-EVENT NOT = "@DATA"
                   PERFORM REJECT-JOB END-IF
               WHEN 11 IF CI-EVENT NOT = "@WORKING-STORAGE"
                   PERFORM REJECT-JOB END-IF
               WHEN 12 IF CI-EVENT NOT = "@SECTION"
                   PERFORM REJECT-JOB END-IF
           END-EVALUATE
           EVALUATE TRUE
               WHEN CI-EVENT(1:4) = "@CI-"
               WHEN CI-EVENT(1:6) = "@OTEL-"
               WHEN CI-EVENT = "@OTELREC" OR "@COBOTEL"
               WHEN CI-EVENT = "@REPLACE" OR "@COPY"
               WHEN CI-EVENT = "@FUNCTION"
               WHEN E > 13 AND CI-EVENT = "@SECTION"
                   PERFORM REJECT-JOB
               WHEN CI-EVENT = "@PROCEDURE"
                   IF E <= 13 OR DECL-LINE NOT = 0
                       OR E + 2 >= NROWS OR TOKENS(CI-LINE) > 1
                       OR TAG-TEXT(E + 1) NOT = "@DIVISION"
                       OR TAG-TEXT(E + 2) NOT = "@."
                       OR Y(E + 2) NOT = CI-LINE
                       PERFORM REJECT-JOB
                   END-IF
                   MOVE "PROCEDURE" TO CI-EVENT
                   PERFORM CLASSIFY
                   MOVE CI-LINE TO DECL-LINE
           END-EVALUATE.

       CHECK-NAME.
           MOVE CI-EVENT(2:) TO PROGRAM-NAME
           COMPUTE J = FUNCTION LENGTH(FUNCTION TRIM(PROGRAM-NAME))
           IF J < 1 OR J > 30
               OR PROGRAM-NAME(1:1) < "A"
               OR PROGRAM-NAME(1:1) > "Z"
               OR PROGRAM-NAME(J:1) = "-"
               PERFORM REJECT-JOB
           END-IF
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > J
               IF PROGRAM-NAME(K:1) NOT ALPHABETIC
                   AND PROGRAM-NAME(K:1) NOT NUMERIC
                   AND PROGRAM-NAME(K:1) NOT = "-"
                   PERFORM REJECT-JOB
               END-IF
           END-PERFORM.

       CLASSIFY.
           CALL "CICHECK" USING CI-PLAN
           IF NOT CI-OK
               MOVE CI-STATUS TO ERR-NO PERFORM FAIL-JOB
           END-IF.

       NODE-START.
           IF EXIT-LINE > 0 PERFORM REJECT-JOB END-IF
           IF CI-DEPTH NOT = DEPTH-COUNT PERFORM BAD-STREAM END-IF
           PERFORM CLASSIFY
           ADD 1 TO DEPTH-COUNT
           MOVE CI-EVENT TO NODE-KIND(DEPTH-COUNT)
           IF CI-ACTION = "exit"
               IF FIRST-COL(CI-LINE) NOT = CI-COLUMN
                   OR (CI-EVENT = "STOP" AND TOKENS(CI-LINE) NOT = 3)
                   OR (CI-EVENT = "GOBACK" AND TOKENS(CI-LINE) NOT = 2)
                   PERFORM REJECT-JOB
               END-IF
               MOVE CI-LINE TO EXIT-LINE
           ELSE
               IF ENTRY-LINE = 0
                   IF FIRST-COL(CI-LINE) NOT = CI-COLUMN
                       OR DECL-LINE = 0 OR TOKENS(DECL-LINE) NOT = 3
                       PERFORM REJECT-JOB
                   END-IF
                   MOVE "FIRST" TO CI-EVENT
                   PERFORM CLASSIFY
                   MOVE CI-LINE TO ENTRY-LINE
               END-IF
           END-IF.

       NODE-CLOSE.
           IF DEPTH-COUNT NOT = CI-DEPTH + 1
               PERFORM BAD-STREAM
           END-IF
           COMPUTE J = OFFS(CI-LINE) + CI-COLUMN - 1
           EVALUATE NODE-KIND(DEPTH-COUNT)
               WHEN "IF"
                   IF FUNCTION UPPER-CASE(SRC(J:6)) NOT = "END-IF"
                       PERFORM REJECT-JOB
                   END-IF
               WHEN "PERFORM"
                   IF FUNCTION UPPER-CASE(SRC(J:11))
                       NOT = "END-PERFORM"
                       PERFORM REJECT-JOB
                   END-IF
           END-EVALUATE
           SUBTRACT 1 FROM DEPTH-COUNT.

       CHECK-REPARSE.
           PERFORM CHECK-COUNT
           MOVE 0 TO PROGRAM-COUNT
           PERFORM VARYING E FROM 1 BY 1 UNTIL E >= NROWS
               EVALUATE TAG-TEXT(E)
                   WHEN "PROGRAM" ADD 1 TO PROGRAM-COUNT
                   WHEN "CALL" ADD 1 TO CALL-COUNT
                   WHEN OTHER PERFORM BAD-STREAM
               END-EVALUATE
           END-PERFORM
           IF PROGRAM-COUNT NOT = 1 OR CALL-COUNT NOT = 5
               PERFORM BAD-STREAM
           END-IF.

       EMIT-RESULT.
           STRING '{"version":1,"program":"'
               FUNCTION TRIM(PROGRAM-NAME)
               '","format":"' FUNCTION TRIM(FMT) '","lines":['
               INTO MAP-TEXT WITH POINTER MPTR
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > L
               EVALUATE I
                   WHEN DECL-LINE
                       MOVE "declarations" TO CI-ACTION
                       PERFORM DECLARATIONS-BLOCK
                   WHEN ENTRY-LINE
                       MOVE "entry" TO CI-ACTION
                       PERFORM ENTRY-BLOCK
                   WHEN EXIT-LINE
                       MOVE "exit" TO CI-ACTION
                       PERFORM EXIT-BLOCK
               END-EVALUATE
               COMPUTE K = OFFS(I + 1) - OFFS(I)
               STRING SRC(OFFS(I):K) INTO NEW-SRC WITH POINTER SPTR
               MOVE "source" TO CI-ACTION
               PERFORM MAP-LINE
           END-PERFORM
           STRING ']}' X"0A" INTO MAP-TEXT WITH POINTER MPTR.

       MAP-LINE.
           IF OUT-LINE NOT = 0
               STRING "," INTO MAP-TEXT WITH POINTER MPTR
           END-IF
           ADD 1 TO OUT-LINE
           MOVE I TO INPUT-NO
           MOVE OUT-LINE TO OUTPUT-NO
           STRING '{"out":' FUNCTION TRIM(OUTPUT-NO)
               ',"in":' FUNCTION TRIM(INPUT-NO)
               ',"kind":"' FUNCTION TRIM(CI-ACTION) '"}'
               INTO MAP-TEXT WITH POINTER MPTR.

       INSERT-LINE.
           STRING "       " FUNCTION TRIM(CODE-TEXT TRAILING)
               SRC(N - NL + 1:NL) INTO NEW-SRC WITH POINTER SPTR
           PERFORM MAP-LINE.

       DECLARATIONS-BLOCK.
           MOVE 'COPY OTELREC.' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '01  CI-SAVED PIC S9(9) COMP-5.' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '01  CI-LIVE PIC 9.' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    88 CI-READY VALUE 1.' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '01  CI-ACTIVE PIC 9.' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    88 CI-STARTED VALUE 1.' TO CODE-TEXT
           PERFORM INSERT-LINE.

       ENTRY-BLOCK.
           MOVE '    MOVE RETURN-CODE TO CI-SAVED' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    MOVE 0 TO CI-LIVE CI-ACTIVE' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    INITIALIZE OTEL-REC' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    MOVE "INIT" TO OTEL-OP' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    CALL "COBOTEL" USING OTEL-REC' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        ON EXCEPTION CONTINUE' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        NOT ON EXCEPTION' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            IF OTEL-OK SET CI-READY TO TRUE END-IF'
               TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    END-CALL' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    IF CI-READY' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE SPACES TO CODE-TEXT
           STRING '        MOVE "' FUNCTION TRIM(PROGRAM-NAME)
               '" TO OTEL-NAME' INTO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        MOVE "START" TO OTEL-OP' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        CALL "COBOTEL" USING OTEL-REC' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            ON EXCEPTION CONTINUE' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            NOT ON EXCEPTION' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '              IF OTEL-OK SET CI-STARTED TO TRUE END-IF'
               TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        END-CALL' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    END-IF' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    MOVE CI-SAVED TO RETURN-CODE' TO CODE-TEXT
           PERFORM INSERT-LINE.

       EXIT-BLOCK.
           MOVE '    MOVE RETURN-CODE TO CI-SAVED' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    IF CI-STARTED' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        MOVE "END" TO OTEL-OP' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        CALL "COBOTEL" USING OTEL-REC' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            ON EXCEPTION CONTINUE' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        END-CALL' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    END-IF' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    IF CI-READY' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        MOVE "FLUSH" TO OTEL-OP' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        CALL "COBOTEL" USING OTEL-REC' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            ON EXCEPTION CONTINUE' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        END-CALL' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        MOVE "STOP" TO OTEL-OP' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        CALL "COBOTEL" USING OTEL-REC' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            ON EXCEPTION CONTINUE' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        END-CALL' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    END-IF' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    MOVE CI-SAVED TO RETURN-CODE' TO CODE-TEXT
           PERFORM INSERT-LINE.
