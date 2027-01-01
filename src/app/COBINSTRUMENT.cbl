      *> SPDX-License-Identifier: MIT
       IDENTIFICATION DIVISION.
       PROGRAM-ID. COBINSTRUMENT.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLI-FILE ASSIGN TO "/proc/self/cmdline"
               ORGANIZATION IS BINARY SEQUENTIAL
               FILE STATUS IS ARG-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  CLI-FILE.
       01  ARG-BYTE             PIC X.
       WORKING-STORAGE SECTION.
       COPY CIPLAN.
       01  ARG-STATUS          PIC XX.
       01  ARG-OPEN            PIC 9.
       01  ARG-USED            BINARY-LONG.
       01  ARG                 PIC X(4096).
       01  SRC-PATH            PIC X(4097).
       01  DST-PATH            PIC X(4097).
       01  FMT                 PIC X(5).
       01  TARGET-FLAG         PIC 9.
       01  OPTION-COUNT        BINARY-LONG.
       01  SELECT-LOOPS        PIC 9.
       01  SELECT-PRINTS       PIC 9.
       01  OMIT-COUNT          BINARY-LONG.
       01  OMIT-LIST.
           02 OMIT-LINE        BINARY-LONG OCCURS 32.
       01  OMIT-POS            BINARY-LONG.
       01  OMIT-START          BINARY-LONG.
       01  OMIT-LENGTH         BINARY-LONG.
       01  OMIT-NUMBER         BINARY-LONG.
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
           02 LAST-TOKEN       BINARY-LONG OCCURS 4096.
           02 IGNORE-SITE      PIC 9 OCCURS 4096.
           02 BEGIN-SITE       BINARY-LONG OCCURS 4096.
           02 END-SITE         BINARY-LONG OCCURS 4096.
           02 TOKENS           BINARY-LONG OCCURS 4096.
       01  DATA-STREAM.
           02 ROW-REC OCCURS 262144.
              03 TAG-TEXT      PIC X(32).
              03 Y             PIC 9(4).
              03 X             PIC 9(3).
              03 D             PIC 9(4).
       01  DEPTH-COUNT         BINARY-LONG.
       01  LAST-CLOSER         BINARY-LONG.
       01  TOKEN-ID            BINARY-LONG.
       01  NODE-STACK.
           02 NODE-KIND        PIC X(32) OCCURS 17.
           02 NODE-SITE        BINARY-LONG OCCURS 17.
       01  SITE-COUNT          BINARY-LONG.
       01  IDX                 BINARY-LONG.
       01  SITE-NO             PIC 99.
       01  PARENT-NO           PIC 99.
       01  EXPECT-DEPTH        PIC 99.
       01  PARENT-GUARD        PIC X(20).
       01  PLAN-TABLE.
           02 CHILD-SITE OCCURS 32.
               03 SITE-TARGET  PIC X(7).
               03 SITE-NAME    PIC X(16).
               03 SITE-FIRST   BINARY-LONG.
               03 SITE-LAST    BINARY-LONG.
               03 SITE-PARENT  BINARY-LONG.
               03 SITE-LEVEL   BINARY-LONG.
               03 SITE-DEPTH   BINARY-LONG.
       01  MAP-VERSION         PIC 9 VALUE 1.
       01  PROGRAM-COUNT       BINARY-LONG.
       01  PARA-COUNT          BINARY-LONG.
       01  PROGRAM-NAME        PIC X(31).
       01  DECL-LINE           BINARY-LONG.
       01  ENTRY-LINE          BINARY-LONG.
       01  EXIT-LINE           BINARY-LONG.
      *> The source AST is retained until the generated parse
      *> matches every original statement and every planned CALL.
       01  EXPECTED-BODY BASED.
           02 SAVED-NODE       PIC X(43) OCCURS 262144.
       01  SAVED-COUNT         BINARY-LONG.
       01  NEXT-NODE           BINARY-LONG.
       01  EMITTED.
           02 SOURCE-NO        BINARY-LONG OCCURS 5200.
           02 GENERATED-ROW OCCURS 2400.
              03 EXPECT-TAG    PIC X(32).
              03 EXPECT-Y      PIC 9(4).
              03 EXPECT-X      PIC 9(3).
              03 EXPECT-D      PIC 9(4).
       01  GENERATED-COUNT     BINARY-LONG.
       01  NEXT-GENERATED      BINARY-LONG.
       01  CODE-DEPTH          BINARY-LONG.
       01  START-COL           BINARY-LONG.
       01  LAST-ROW            BINARY-LONG.
       01  CALL-COUNT          BINARY-LONG.
       01  IN-HANDLER          PIC 9.
       01  OP-TEXT             PIC X(16).
       01  CODE-TEXT           PIC X(65).
       01  NEW-SRC             PIC X(524288).
       01  MAP-TEXT            PIC X(524288).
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
           FREE EXPECTED-BODY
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
           ACCEPT OPTION-COUNT FROM ARGUMENT-NUMBER
           IF OPTION-COUNT NOT = 6 AND 7 PERFORM FAIL-JOB END-IF
           OPEN INPUT CLI-FILE
           IF ARG-STATUS NOT = "00" PERFORM BAD-STREAM END-IF
           MOVE 1 TO ARG-OPEN
      *> argv[0] is arbitrary process metadata, never an option.
           PERFORM FOREVER
               READ CLI-FILE
               IF ARG-STATUS NOT = "00" PERFORM BAD-STREAM END-IF
               IF ARG-BYTE = LOW-VALUE EXIT PERFORM END-IF
           END-PERFORM
           SUBTRACT 2 FROM OPTION-COUNT
           PERFORM OPTION-COUNT TIMES
               PERFORM NEXT-ARG
               IF ARG-USED = 0 OR ARG(ARG-USED:1) = SPACE
                   PERFORM FAIL-JOB
               END-IF
               EVALUATE TRUE
                   WHEN ARG = "--format=fixed" AND FMT = SPACES
                       MOVE "fixed" TO FMT
                   WHEN ARG = "--format=free" AND FMT = SPACES
                       MOVE "free" TO FMT
                       MOVE 1 TO FREE-FLAG
                   WHEN ARG(1:13) = "--instrument="
                       AND TARGET-FLAG = 0
                       MOVE 1 TO TARGET-FLAG
                       EVALUATE ARG(14:)
                           WHEN "program" CONTINUE
                           WHEN "program,perform"
                               MOVE 1 TO SELECT-LOOPS
                           WHEN "program,display"
                               MOVE 1 TO SELECT-PRINTS
                           WHEN "program,perform,display"
                               MOVE 1 TO SELECT-LOOPS SELECT-PRINTS
                           WHEN OTHER PERFORM FAIL-JOB
                       END-EVALUATE
                   WHEN ARG(1:16) = "--exclude-lines="
                       AND OMIT-COUNT = 0
                       PERFORM EXCLUSIONS
                   WHEN ARG = "--source" AND SRC-PATH = SPACES
                       PERFORM NEXT-ARG
                       IF ARG-USED = 0 PERFORM FAIL-JOB END-IF
                       STRING ARG(1:ARG-USED)
                           LOW-VALUE INTO SRC-PATH
                   WHEN ARG = "--output" AND DST-PATH = SPACES
                       PERFORM NEXT-ARG
                       IF ARG-USED = 0 PERFORM FAIL-JOB END-IF
                       STRING ARG(1:ARG-USED)
                           LOW-VALUE INTO DST-PATH
                   WHEN OTHER PERFORM FAIL-JOB
               END-EVALUATE
           END-PERFORM
           CLOSE CLI-FILE
           MOVE 0 TO ARG-OPEN
           IF ARG-STATUS NOT = "00" PERFORM BAD-STREAM END-IF
           IF FMT = SPACES OR TARGET-FLAG = 0
               OR SRC-PATH = SPACES OR DST-PATH = SPACES
               PERFORM FAIL-JOB
           END-IF
           IF SELECT-LOOPS = 1 OR SELECT-PRINTS = 1
               MOVE 2 TO MAP-VERSION
           ELSE
               IF OMIT-COUNT > 0 PERFORM FAIL-JOB END-IF
           END-IF.

      *> ACCEPT pads argument values with spaces. Use the native
      *> Linux NUL-separated arguments to retain exact path bytes.
       NEXT-ARG.
           MOVE SPACES TO ARG
           MOVE 0 TO ARG-USED
           PERFORM FOREVER
               READ CLI-FILE
               IF ARG-STATUS NOT = "00" PERFORM BAD-STREAM END-IF
               IF ARG-BYTE = LOW-VALUE EXIT PERFORM END-IF
               IF ARG-USED = LENGTH OF ARG PERFORM FAIL-JOB END-IF
               ADD 1 TO ARG-USED
               MOVE ARG-BYTE TO ARG(ARG-USED:1)
           END-PERFORM.

       EXCLUSIONS.
           MOVE 17 TO OMIT-POS
           COMPUTE OMIT-LENGTH =
               FUNCTION LENGTH(FUNCTION TRIM(ARG TRAILING))
           PERFORM FOREVER
               IF OMIT-POS > OMIT-LENGTH OR OMIT-COUNT = 32
                   OR ARG(OMIT-POS:1) = "0"
                   PERFORM FAIL-JOB
               END-IF
               MOVE OMIT-POS TO OMIT-START
               PERFORM UNTIL OMIT-POS > OMIT-LENGTH
                   OR ARG(OMIT-POS:1) = ","
                   IF ARG(OMIT-POS:1) NOT NUMERIC
                       OR OMIT-POS - OMIT-START >= 4
                       PERFORM FAIL-JOB
                   END-IF
                   ADD 1 TO OMIT-POS
               END-PERFORM
               IF OMIT-POS = OMIT-START PERFORM FAIL-JOB END-IF
               COMPUTE OMIT-NUMBER = FUNCTION NUMVAL(
                   ARG(OMIT-START:OMIT-POS - OMIT-START))
               IF OMIT-NUMBER > 4096 OR (OMIT-COUNT > 0
                   AND OMIT-NUMBER <= OMIT-LINE(OMIT-COUNT))
                   PERFORM FAIL-JOB
               END-IF
               ADD 1 TO OMIT-COUNT
               MOVE OMIT-NUMBER TO OMIT-LINE(OMIT-COUNT)
               MOVE 1 TO IGNORE-SITE(OMIT-NUMBER)
               IF OMIT-POS > OMIT-LENGTH EXIT PERFORM END-IF
               ADD 1 TO OMIT-POS
           END-PERFORM.

       FAIL-JOB.
           IF ARG-OPEN = 1 CLOSE CLI-FILE END-IF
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
               OR ROW-REC(NROWS)(33:11) NOT = ALL "0"
               PERFORM BAD-STREAM
           END-IF.

       PLAN-EDITS.
           PERFORM CHECK-COUNT
           ALLOCATE EXPECTED-BODY
           IF ADDRESS OF EXPECTED-BODY = NULL
               PERFORM BAD-STREAM
           END-IF
           PERFORM VARYING E FROM 1 BY 1 UNTIL E >= NROWS
               IF ROW-REC(E)(33:11) NOT NUMERIC
                   PERFORM BAD-STREAM
               END-IF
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
                   WHEN OTHER
                       ADD 1 TO SAVED-COUNT
                       MOVE ROW-REC(E) TO SAVED-NODE(SAVED-COUNT)
                       IF CI-EVENT = "NODE-END"
                           PERFORM NODE-CLOSE
                       ELSE
                           PERFORM NODE-START
                       END-IF
               END-EVALUATE
           END-PERFORM
           IF DEPTH-COUNT NOT = 0 PERFORM BAD-STREAM END-IF
           MOVE 0 TO ERR-LINE
           PERFORM VARYING IDX FROM 1 BY 1 UNTIL IDX > OMIT-COUNT
               IF IGNORE-SITE(OMIT-LINE(IDX)) = 1
                   MOVE OMIT-LINE(IDX) TO ERR-LINE
                   PERFORM REJECT-JOB
               END-IF
           END-PERFORM
           IF MAP-VERSION = 2 AND SITE-COUNT = 0
               PERFORM REJECT-JOB
           END-IF
           IF PROGRAM-COUNT NOT = 1 OR PARA-COUNT NOT = 1
               OR DECL-LINE = 0 OR ENTRY-LINE <= DECL-LINE
               OR EXIT-LINE <= ENTRY-LINE
               PERFORM REJECT-JOB
           END-IF.

       TOKEN-CHECK.
           MOVE E TO LAST-TOKEN(CI-LINE)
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
           MOVE 0 TO NODE-SITE(DEPTH-COUNT)
           IF (SELECT-LOOPS = 1 AND CI-EVENT = "PERFORM")
               OR (SELECT-PRINTS = 1 AND CI-EVENT = "DISPLAY")
               PERFORM OPEN-SITE
           END-IF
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

      *> Keep direct and selected nesting distinct. An excluded
      *> loop does not prevent selection of a descendant.
       OPEN-SITE.
           IF IGNORE-SITE(CI-LINE) = 1
               MOVE 2 TO IGNORE-SITE(CI-LINE)
               EXIT PARAGRAPH
           END-IF
           IF SITE-COUNT >= 32
               MOVE 4 TO ERR-NO PERFORM FAIL-JOB
           END-IF
           IF FIRST-COL(CI-LINE) NOT = CI-COLUMN
               PERFORM REJECT-JOB
           END-IF
           ADD 1 TO SITE-COUNT
           MOVE SITE-COUNT TO IDX NODE-SITE(DEPTH-COUNT)
               BEGIN-SITE(CI-LINE)
           MOVE CI-LINE TO SITE-FIRST(IDX) INPUT-NO
           MOVE CI-DEPTH TO SITE-DEPTH(IDX)
           MOVE FUNCTION LOWER-CASE(CI-EVENT(1:7))
               TO SITE-TARGET(IDX)
           STRING CI-EVENT(1:7) ".L" FUNCTION TRIM(INPUT-NO)
               INTO SITE-NAME(IDX)
           MOVE 1 TO SITE-LEVEL(IDX)
           COMPUTE J = DEPTH-COUNT - 1
           PERFORM UNTIL J < 1
               IF NODE-SITE(J) > 0
                   MOVE NODE-SITE(J) TO SITE-PARENT(IDX)
                   COMPUTE SITE-LEVEL(IDX) =
                       SITE-LEVEL(NODE-SITE(J)) + 1
                   EXIT PERFORM
               END-IF
               SUBTRACT 1 FROM J
           END-PERFORM.

       CLOSE-SITE.
           MOVE NODE-SITE(DEPTH-COUNT) TO IDX
           MOVE LAST-TOKEN(CI-LINE) TO K
           IF K = 0 OR X(K) NOT = CI-COLUMN
               OR TAG-TEXT(K + 1) = "@." OR CI-LINE >= L
               PERFORM REJECT-JOB
           END-IF
           MOVE CI-LINE TO SITE-LAST(IDX)
           MOVE IDX TO END-SITE(CI-LINE + 1).

       NODE-CLOSE.
           IF DEPTH-COUNT NOT = CI-DEPTH + 1
               PERFORM BAD-STREAM
           END-IF
           IF NODE-SITE(DEPTH-COUNT) > 0 PERFORM CLOSE-SITE END-IF
           EVALUATE NODE-KIND(DEPTH-COUNT)
               WHEN "IF" WHEN "PERFORM"
                   MOVE LAST-TOKEN(CI-LINE) TO TOKEN-ID
                   PERFORM UNTIL TOKEN-ID < 1
                       OR Y(TOKEN-ID) NOT = CI-LINE
                       OR X(TOKEN-ID) <= CI-COLUMN
                       SUBTRACT 1 FROM TOKEN-ID
                   END-PERFORM
                   IF TOKEN-ID <= LAST-CLOSER
                       OR Y(TOKEN-ID) NOT = CI-LINE
                       OR X(TOKEN-ID) NOT = CI-COLUMN
                       PERFORM REJECT-JOB
                   END-IF
                   IF NODE-KIND(DEPTH-COUNT) = "IF"
                       IF TAG-TEXT(TOKEN-ID) NOT = "@END-IF"
                           PERFORM REJECT-JOB
                       END-IF
                   ELSE
                       IF TAG-TEXT(TOKEN-ID) NOT = "@END-PERFORM"
                           PERFORM REJECT-JOB
                       END-IF
                   END-IF
                   MOVE TOKEN-ID TO LAST-CLOSER
           END-EVALUATE
           SUBTRACT 1 FROM DEPTH-COUNT.

       CHECK-REPARSE.
           PERFORM CHECK-COUNT
           IF NROWS < 3 OR TAG-TEXT(1) NOT = "PROGRAM"
               OR TAG-TEXT(2) NOT = "PARAGRAPH"
               PERFORM BAD-STREAM
           END-IF
           PERFORM VARYING E FROM 1 BY 1 UNTIL E >= NROWS
               IF ROW-REC(E)(33:11) NOT NUMERIC OR Y(E) < 1
                   OR Y(E) > OUT-LINE OR X(E) < 1
                   OR X(E) > 255 OR Y(E) < LAST-ROW
                   PERFORM BAD-STREAM
               END-IF
               MOVE Y(E) TO LAST-ROW
               EVALUATE TRUE
                   WHEN E <= 2
                       IF D(E) NOT = 0 PERFORM BAD-STREAM END-IF
                   WHEN SOURCE-NO(Y(E)) > 0
                       ADD 1 TO NEXT-NODE
                       IF NEXT-NODE > SAVED-COUNT
                           PERFORM BAD-STREAM
                       END-IF
                       MOVE SOURCE-NO(Y(E)) TO Y(E)
                       IF ROW-REC(E) NOT = SAVED-NODE(NEXT-NODE)
                           PERFORM BAD-STREAM
                       END-IF
                   WHEN OTHER
                       ADD 1 TO NEXT-GENERATED
                       IF NEXT-GENERATED > GENERATED-COUNT OR
                           ROW-REC(E) NOT =
                           GENERATED-ROW(NEXT-GENERATED)
                           PERFORM BAD-STREAM
                       END-IF
                       IF TAG-TEXT(E) = "CALL"
                           ADD 1 TO CALL-COUNT
                       END-IF
               END-EVALUATE
           END-PERFORM
           IF NEXT-NODE NOT = SAVED-COUNT
               OR NEXT-GENERATED NOT = GENERATED-COUNT
               OR CALL-COUNT NOT = 5 + SITE-COUNT * 2
               PERFORM BAD-STREAM
           END-IF.

      *> Each template line holds one primary statement or a
      *> continuation. Handler bodies belong to their CALL node.
      *> Record expected events separately from the parser result.
       EXPECT-LINE.
           MOVE 1 TO START-COL
           PERFORM UNTIL CODE-TEXT(START-COL:1) NOT = SPACE
               ADD 1 TO START-COL
           END-PERFORM
           MOVE SPACES TO OP-TEXT
           UNSTRING CODE-TEXT(START-COL:) DELIMITED BY SPACE
               INTO OP-TEXT
           END-UNSTRING
           IF IN-HANDLER = 1 AND OP-TEXT NOT = "END-CALL"
               EXIT PARAGRAPH
           END-IF
           EVALUATE OP-TEXT
               WHEN "AND" EXIT PARAGRAPH
               WHEN "END-IF" WHEN "END-CALL"
                   MOVE 0 TO IN-HANDLER
                   SUBTRACT 1 FROM CODE-DEPTH
                   MOVE "NODE-END" TO OP-TEXT
                   PERFORM EXPECT-ROW
               WHEN "CALL" WHEN "IF"
                   PERFORM EXPECT-ROW
                   ADD 1 TO CODE-DEPTH
                   IF OP-TEXT = "CALL" MOVE 1 TO IN-HANDLER END-IF
               WHEN "MOVE" WHEN "ADD" WHEN "INITIALIZE"
                   PERFORM EXPECT-ROW
                   COMPUTE START-COL = FUNCTION LENGTH(
                       FUNCTION TRIM(CODE-TEXT TRAILING))
                   IF CODE-TEXT(START-COL:1) NOT = ")"
                       PERFORM UNTIL CODE-TEXT(START-COL - 1:1)
                           = SPACE
                           SUBTRACT 1 FROM START-COL
                       END-PERFORM
                   END-IF
                   MOVE "NODE-END" TO OP-TEXT
                   PERFORM EXPECT-ROW
               WHEN OTHER PERFORM BAD-STREAM
           END-EVALUATE.

       EXPECT-ROW.
           ADD 1 TO GENERATED-COUNT
           IF GENERATED-COUNT > 2400 PERFORM BAD-STREAM END-IF
           MOVE OP-TEXT TO EXPECT-TAG(GENERATED-COUNT)
           COMPUTE EXPECT-Y(GENERATED-COUNT) = OUT-LINE + 1
           COMPUTE EXPECT-X(GENERATED-COUNT) = START-COL + 7
           MOVE CODE-DEPTH TO EXPECT-D(GENERATED-COUNT)
           IF CI-ACTION NOT = "entry" AND "exit"
               ADD SITE-DEPTH(IDX) TO EXPECT-D(GENERATED-COUNT)
           END-IF.

       EMIT-RESULT.
           STRING '{"version":' MAP-VERSION ',"program":"'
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
               END-EVALUATE
               IF END-SITE(I) > 0
                   MOVE END-SITE(I) TO IDX SITE-NO
                   MOVE SITE-LEVEL(IDX) TO EXPECT-DEPTH
                   IF SITE-TARGET(IDX) = "display"
                       MOVE "display-end" TO CI-ACTION
                   ELSE
                       MOVE "perform-end" TO CI-ACTION
                   END-IF
                   PERFORM FINISH-CHILD
               END-IF
               IF BEGIN-SITE(I) > 0
                   MOVE BEGIN-SITE(I) TO IDX SITE-NO
                   IF SITE-TARGET(IDX) = "display"
                       MOVE "display-open" TO CI-ACTION
                   ELSE
                       MOVE "perform-open" TO CI-ACTION
                   END-IF
                   PERFORM START-CHILD
               END-IF
               IF I = EXIT-LINE
                   MOVE "exit" TO CI-ACTION
                   PERFORM EXIT-BLOCK
               END-IF
               COMPUTE K = OFFS(I + 1) - OFFS(I)
               IF SPTR + K > 524289 PERFORM BAD-STREAM END-IF
               STRING SRC(OFFS(I):K) INTO NEW-SRC WITH POINTER SPTR
               MOVE "source" TO CI-ACTION
               PERFORM MAP-LINE
           END-PERFORM
           IF MAP-VERSION = 2 PERFORM MAP-SITES END-IF
           STRING ']}' X"0A" INTO MAP-TEXT WITH POINTER MPTR.

       MAP-SITES.
           STRING '],"sites":[' INTO MAP-TEXT WITH POINTER MPTR
           PERFORM VARYING IDX FROM 1 BY 1 UNTIL IDX > SITE-COUNT
               IF MPTR > 524100 PERFORM BAD-STREAM END-IF
               IF IDX > 1
                   STRING "," INTO MAP-TEXT WITH POINTER MPTR
               END-IF
               MOVE SITE-FIRST(IDX) TO INPUT-NO
               MOVE SITE-LAST(IDX) TO OUTPUT-NO
               STRING '{"target":"' SITE-TARGET(IDX)
                   '","first":' FUNCTION TRIM(INPUT-NO)
                   ',"last":' FUNCTION TRIM(OUTPUT-NO)
                   ',"name":"' FUNCTION TRIM(SITE-NAME(IDX)) '"}'
                   INTO MAP-TEXT WITH POINTER MPTR
           END-PERFORM.

       MAP-LINE.
           IF OUT-LINE NOT = 0
               STRING "," INTO MAP-TEXT WITH POINTER MPTR
           END-IF
           ADD 1 TO OUT-LINE
           IF OUT-LINE > 5200 OR MPTR > 524100
               PERFORM BAD-STREAM
           END-IF
           IF CI-ACTION = "source"
               MOVE I TO SOURCE-NO(OUT-LINE)
           END-IF
           MOVE I TO INPUT-NO
           MOVE OUT-LINE TO OUTPUT-NO
           STRING '{"out":' FUNCTION TRIM(OUTPUT-NO)
               ',"in":' FUNCTION TRIM(INPUT-NO)
               ',"kind":"' FUNCTION TRIM(CI-ACTION) '"}'
               INTO MAP-TEXT WITH POINTER MPTR.

       INSERT-LINE.
           IF SPTR > 524200 PERFORM BAD-STREAM END-IF
           IF CI-ACTION NOT = "declarations"
               PERFORM EXPECT-LINE
           END-IF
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
           PERFORM INSERT-LINE
           IF MAP-VERSION = 2 PERFORM CHILD-DATA END-IF.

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
           IF MAP-VERSION = 2
               MOVE '    IF CI-STARTED AND CI-HEALTH = 1'
                   TO CODE-TEXT
           ELSE
               MOVE '    IF CI-STARTED' TO CODE-TEXT
           END-IF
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

       CHILD-DATA.
           MOVE '01  CI-HEALTH PIC 9 VALUE 1.' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '01  CI-TRIED PIC 99 VALUE 0.' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '01  CI-SITES.' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    02 CI-OPEN PIC 9 OCCURS 32 TIMES.' TO CODE-TEXT
           PERFORM INSERT-LINE.

       START-CHILD.
           MOVE SPACES TO CODE-TEXT
           IF SITE-PARENT(IDX) = 0
               MOVE "CI-ACTIVE" TO PARENT-GUARD
           ELSE
               MOVE SITE-PARENT(IDX) TO PARENT-NO
               MOVE SPACES TO PARENT-GUARD
               STRING "CI-OPEN(" PARENT-NO ")"
                   INTO PARENT-GUARD
           END-IF
           MOVE '    MOVE RETURN-CODE TO CI-SAVED' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE SPACES TO CODE-TEXT
           STRING
               '    MOVE 0 TO CI-OPEN('
               SITE-NO
               ')'
               INTO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE SPACES TO CODE-TEXT
           STRING
               '    IF '
               FUNCTION TRIM(PARENT-GUARD)
               ' = 1'
               INTO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        AND CI-HEALTH = 1 AND CI-TRIED < 31'
               TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        ADD 1 TO CI-TRIED' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE SPACES TO CODE-TEXT
           STRING
               '        MOVE "'
               FUNCTION TRIM(SITE-NAME(IDX))
               '" TO OTEL-NAME'
               INTO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        MOVE 0 TO OTEL-RESULT' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        MOVE "START" TO OTEL-OP' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        CALL "COBOTEL" USING OTEL-REC' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            ON EXCEPTION CONTINUE' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            NOT ON EXCEPTION' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '                IF OTEL-OK' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE SPACES TO CODE-TEXT
           STRING
               '                    MOVE 1 TO CI-OPEN('
               SITE-NO
               ')'
               INTO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '                END-IF' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        END-CALL' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    END-IF' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    MOVE CI-SAVED TO RETURN-CODE' TO CODE-TEXT
           PERFORM INSERT-LINE.

       FINISH-CHILD.
           MOVE '    MOVE RETURN-CODE TO CI-SAVED' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE SPACES TO CODE-TEXT
           STRING
               '    IF CI-OPEN('
               SITE-NO
               ') = 1 AND CI-HEALTH = 1'
               INTO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        MOVE "END" TO OTEL-OP' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        CALL "COBOTEL" USING OTEL-REC' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            ON EXCEPTION MOVE 0 TO CI-HEALTH'
               TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '            NOT ON EXCEPTION' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE SPACES TO CODE-TEXT
           STRING
               '                IF OTEL-DEPTH NOT = '
               EXPECT-DEPTH
               INTO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '                    MOVE 0 TO CI-HEALTH' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '                END-IF' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '        END-CALL' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    END-IF' TO CODE-TEXT
           PERFORM INSERT-LINE
           MOVE '    MOVE CI-SAVED TO RETURN-CODE' TO CODE-TEXT
           PERFORM INSERT-LINE.
