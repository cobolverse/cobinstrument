      *> SPDX-License-Identifier: MIT
       01  CI-PLAN.
           05 CI-EVENT           PIC X(32).
           05 CI-LINE            PIC 9(4).
           05 CI-COLUMN          PIC 9(3).
           05 CI-DEPTH           PIC 9(4).
           05 CI-ACTION          PIC X(12).
           05 CI-STATUS          PIC X(2).
              88 CI-OK           VALUE "00".
              88 CI-OVER-LIMIT   VALUE "04".
              88 CI-UNSUPPORTED  VALUE "05".
              88 CI-BAD-STREAM   VALUE "06".
