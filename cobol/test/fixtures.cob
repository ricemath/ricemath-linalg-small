      *> Given the generated fixtures, when each COBOL call runs, then every
      *> status and every result agrees with tests/fixtures/values.tsv.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FIXTURES.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT FIXTURE-FILE ASSIGN TO DYNAMIC FIXTURE-PATH
               ORGANIZATION IS LINE SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  FIXTURE-FILE.
       01  LINE-REC          PIC X(2048).
       WORKING-STORAGE SECTION.
       COPY RMSTATUS.
       COPY RMCALLS.
       01  FIXTURE-PATH      PIC X(512) VALUE "tests/fixtures/values.tsv".
       01  CMD-LINE          PIC X(512).
       01  AT-END-FLAG       PIC 9 VALUE 0.
       01  F-FUNC            PIC X(40).
       01  F-ARGS            PIC X(1500).
       01  F-ERR             PIC X(20).
       01  F-VAL             PIC X(1000).
       01  F-SCALE           PIC X(20).
       01  A1                PIC X(1500).
       01  A2                PIC X(1500).
       01  A3                PIC X(1500).
       01  LIST-TEXT         PIC X(1500).
       01  LIST-LEN          BINARY-LONG.
       01  ITEM-TABLE.
           05  ITEM-TEXT     PIC X(40) OCCURS 600.
       01  ITEM-COUNT        BINARY-LONG.
       01  PTR               BINARY-LONG.
       01  NUM-TEXT          PIC X(40).
       01  NUM-LEN           BINARY-DOUBLE UNSIGNED.
       01  NUM-VALUE         BINARY-DOUBLE.
       01  PARSE-RC          BINARY-LONG.
       01  N                 BINARY-LONG.
       01  NCOLS              BINARY-LONG.
       01  I                 BINARY-LONG.
       01  J                 BINARY-LONG.
       01  OP                BINARY-LONG.
       01  HITS              BINARY-LONG OCCURS 6 VALUE 0.
       01  ENTRIES.
           05  ENTRY-VALUE   BINARY-DOUBLE OCCURS 600.
       01  RHS.
           05  RHS-VALUE     BINARY-DOUBLE OCCURS 600.
       01  WORK-BYTES        PIC X(65536).
       01  SCALAR.
           COPY RMINTEGER REPLACING ==:P:== BY ==SCALAR==.
       01  OUT-INTS.
           05  OUT-INT OCCURS 100.
           COPY RMINTEGER REPLACING ==:P:== BY ==OUT==.
       01  OUT-RATS.
           05  OUT-RAT OCCURS 100.
           COPY RMRATIONAL REPLACING ==:P:== BY ==RAT==.
       01  PIVOTS            BINARY-DOUBLE UNSIGNED.
       01  ERR-DETAIL.
           COPY RMDETAIL REPLACING ==:P:== BY ==DETAIL==.
       01  STATUS-CODE       BINARY-LONG.
       01  EXPECTED-STATUS   BINARY-LONG.
       01  TXT               PIC X(48).
       01  TXT2              PIC X(48).
       01  TXT-LEN           BINARY-DOUBLE UNSIGNED VALUE 48.
       01  ACTUAL            PIC X(1500).
       01  APTR              BINARY-LONG.
       01  OUT-COUNT         BINARY-LONG.
       01  RANK-EDIT         PIC Z(17)9.
       01  NONZERO-ROWS      BINARY-LONG.
       01  ROW-NONZERO       PIC 9.
       01  EXPECTED-PIVOTS   BINARY-DOUBLE UNSIGNED.
       PROCEDURE DIVISION.
       MAIN.
           ACCEPT CMD-LINE FROM COMMAND-LINE
           IF CMD-LINE NOT = SPACES
               MOVE CMD-LINE TO FIXTURE-PATH
           END-IF
           OPEN INPUT FIXTURE-FILE
           PERFORM UNTIL AT-END-FLAG = 1
               READ FIXTURE-FILE
                   AT END MOVE 1 TO AT-END-FLAG
                   NOT AT END PERFORM ONE-LINE
               END-READ
           END-PERFORM
           CLOSE FIXTURE-FILE
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 6
               IF HITS (I) = 0
                   DISPLAY "a function has no fixture"
                   PERFORM FAIL
               END-IF
           END-PERFORM
           DISPLAY "COBOL fixtures OK: " HITS (1) " " HITS (2) " "
               HITS (3) " " HITS (4) " " HITS (5) " " HITS (6)
           STOP RUN.

       ONE-LINE.
           IF LINE-REC (1:1) = "#" OR LINE-REC (1:8) = "function"
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO F-FUNC F-ARGS F-ERR F-VAL F-SCALE
           UNSTRING LINE-REC DELIMITED BY X"09" INTO
               F-FUNC F-ARGS F-ERR F-VAL F-SCALE
           MOVE SPACES TO A1 A2 A3
           UNSTRING F-ARGS DELIMITED BY ";" INTO A1 A2 A3
           MOVE A1 TO NUM-TEXT
           PERFORM PARSE-NUMBER
           MOVE NUM-VALUE TO N
           MOVE N TO NCOLS
           EVALUATE FUNCTION TRIM(F-FUNC)
               WHEN "determinant" MOVE 1 TO OP
               WHEN "solve" MOVE 2 TO OP
               WHEN "adjugate" MOVE 3 TO OP
               WHEN "rank" MOVE 4 TO OP
               WHEN "rref" MOVE 5 TO OP
               WHEN "characteristic_polynomial" MOVE 6 TO OP
               WHEN OTHER
                   DISPLAY "unknown fixture function"
                   PERFORM FAIL
           END-EVALUATE
           IF OP = 4 OR OP = 5
               MOVE A2 TO NUM-TEXT
               PERFORM PARSE-NUMBER
               MOVE NUM-VALUE TO NCOLS
               MOVE A3 TO LIST-TEXT
           ELSE
               MOVE A2 TO LIST-TEXT
           END-IF
           PERFORM SPLIT-LIST
           IF ITEM-COUNT > 100
               DISPLAY "fixture is larger than the test tables"
               PERFORM FAIL
           END-IF
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > ITEM-COUNT
               MOVE ITEM-TEXT (I) TO NUM-TEXT
               PERFORM PARSE-NUMBER
               MOVE NUM-VALUE TO ENTRY-VALUE (I)
           END-PERFORM
           MOVE ITEM-COUNT TO RM-LEN
           MOVE N TO RM-ROWS
           MOVE NCOLS TO RM-COLUMNS
           MOVE 65536 TO RM-WORK-LEN
           IF OP = 2
               MOVE A3 TO LIST-TEXT
               PERFORM SPLIT-LIST
               PERFORM VARYING I FROM 1 BY 1 UNTIL I > ITEM-COUNT
                   MOVE ITEM-TEXT (I) TO NUM-TEXT
                   PERFORM PARSE-NUMBER
                   MOVE NUM-VALUE TO RHS-VALUE (I)
               END-PERFORM
               MOVE ITEM-COUNT TO RM-B-LEN
           END-IF
           MOVE RM-LEN TO OUT-COUNT
           IF OP = 2
               MOVE N TO OUT-COUNT
           END-IF
           IF OP = 6
               COMPUTE OUT-COUNT = N + 1
           END-IF
           MOVE OUT-COUNT TO RM-OUT-LEN
           PERFORM RESET-OUTPUTS
           PERFORM CALL-C
           MOVE RM-SUCCESS TO EXPECTED-STATUS
           IF FUNCTION TRIM(F-ERR) = "singular"
               MOVE RM-INVALID-INPUT TO EXPECTED-STATUS
           END-IF
           IF FUNCTION TRIM(F-ERR) = "overflow"
               MOVE RM-OVERFLOW TO EXPECTED-STATUS
           END-IF
           IF STATUS-CODE NOT = EXPECTED-STATUS
               DISPLAY "wrong status " STATUS-CODE
               PERFORM FAIL
           END-IF
           IF DETAIL-KIND NOT = STATUS-CODE
               DISPLAY "detail kind differs from the status"
               PERFORM FAIL
           END-IF
           ADD 1 TO HITS (OP)
           IF STATUS-CODE NOT = RM-SUCCESS
               PERFORM CHECK-UNCHANGED
           ELSE
               PERFORM CHECK-VALUE
           END-IF
           .

       RESET-OUTPUTS.
           MOVE 97 TO SCALAR-LOW
           MOVE 0 TO SCALAR-HIGH
           MOVE 97 TO PIVOTS
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 100
               MOVE 97 TO OUT-LOW (I) RAT-NUM-LOW (I) RAT-DEN-LOW (I)
               MOVE 0 TO OUT-HIGH (I) RAT-NUM-HIGH (I) RAT-DEN-HIGH (I)
           END-PERFORM
           .

       CALL-C.
           EVALUATE OP
               WHEN 1
                   CALL "rmc_determinant" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE WORK-BYTES
                       BY VALUE RM-WORK-LEN
                       BY REFERENCE SCALAR ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 2
                   CALL "rmc_solve" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE WORK-BYTES
                       BY VALUE RM-WORK-LEN
                       BY REFERENCE OUT-INTS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE SCALAR ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 3
                   CALL "rmc_adjugate" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE WORK-BYTES
                       BY VALUE RM-WORK-LEN
                       BY REFERENCE OUT-INTS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 4
                   CALL "rmc_rank" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE WORK-BYTES
                       BY VALUE RM-WORK-LEN
                       BY REFERENCE PIVOTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 5
                   CALL "rmc_rref" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE WORK-BYTES
                       BY VALUE RM-WORK-LEN
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE PIVOTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 6
                   CALL "rmc_characteristic_polynomial" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE WORK-BYTES
                       BY VALUE RM-WORK-LEN
                       BY REFERENCE OUT-INTS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
           END-EVALUATE
           .

       CHECK-UNCHANGED.
           IF SCALAR-LOW NOT = 97 OR SCALAR-HIGH NOT = 0
               OR PIVOTS NOT = 97
               DISPLAY "an error changed a scalar result"
               PERFORM FAIL
           END-IF
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 100
               IF OUT-LOW (I) NOT = 97 OR OUT-HIGH (I) NOT = 0
                   OR RAT-NUM-LOW (I) NOT = 97
                   OR RAT-DEN-LOW (I) NOT = 97
                   DISPLAY "an error changed an output"
                   PERFORM FAIL
               END-IF
           END-PERFORM
           .

       CHECK-VALUE.
           MOVE SPACES TO ACTUAL
           MOVE 1 TO APTR
           EVALUATE OP
               WHEN 1
                   PERFORM APPEND-SCALAR
               WHEN 4
                   MOVE PIVOTS TO RANK-EDIT
                   STRING FUNCTION TRIM(RANK-EDIT) DELIMITED BY SIZE
                       INTO ACTUAL WITH POINTER APTR
               WHEN 2
                   PERFORM VARYING I FROM 1 BY 1 UNTIL I > N
                       PERFORM APPEND-OUT
                       PERFORM APPEND-COMMA
                   END-PERFORM
                   PERFORM APPEND-SCALAR
               WHEN 3 WHEN 6
                   PERFORM VARYING I FROM 1 BY 1 UNTIL I > OUT-COUNT
                       PERFORM APPEND-OUT
                       IF I < OUT-COUNT
                           PERFORM APPEND-COMMA
                       END-IF
                   END-PERFORM
               WHEN 5
                   PERFORM VARYING I FROM 1 BY 1 UNTIL I > OUT-COUNT
                       PERFORM APPEND-RATIO
                       IF I < OUT-COUNT
                           PERFORM APPEND-COMMA
                       END-IF
                   END-PERFORM
                   PERFORM CHECK-RREF-RANK
           END-EVALUATE
           IF FUNCTION TRIM(ACTUAL) NOT = FUNCTION TRIM(F-VAL)
               DISPLAY "expected " FUNCTION TRIM(F-VAL)
               DISPLAY "got      " FUNCTION TRIM(ACTUAL)
               PERFORM FAIL
           END-IF
           .

       APPEND-COMMA.
           STRING "," DELIMITED BY SIZE INTO ACTUAL WITH POINTER APTR
           .

       APPEND-SCALAR.
           CALL "rmc_integer_text" USING
               BY REFERENCE SCALAR TXT BY VALUE TXT-LEN
           END-CALL
           STRING FUNCTION TRIM(TXT) DELIMITED BY SIZE
               INTO ACTUAL WITH POINTER APTR
           .

       APPEND-OUT.
           CALL "rmc_integer_text" USING
               BY REFERENCE OUT-LOW (I) TXT BY VALUE TXT-LEN
           END-CALL
           STRING FUNCTION TRIM(TXT) DELIMITED BY SIZE
               INTO ACTUAL WITH POINTER APTR
           .

       APPEND-RATIO.
           CALL "rmc_integer_text" USING
               BY REFERENCE RAT-NUM-LOW (I) TXT BY VALUE TXT-LEN
           END-CALL
           CALL "rmc_integer_text" USING
               BY REFERENCE RAT-DEN-LOW (I) TXT2 BY VALUE TXT-LEN
           END-CALL
           STRING FUNCTION TRIM(TXT) DELIMITED BY SIZE
               INTO ACTUAL WITH POINTER APTR
           IF FUNCTION TRIM(TXT2) NOT = "1"
               STRING "/" FUNCTION TRIM(TXT2) DELIMITED BY SIZE
                   INTO ACTUAL WITH POINTER APTR
           END-IF
           .

      *> The rank that rref reports is the number of rows with a nonzero entry.
       CHECK-RREF-RANK.
           MOVE 0 TO NONZERO-ROWS
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > N
               MOVE 0 TO ROW-NONZERO
               PERFORM VARYING J FROM 1 BY 1 UNTIL J > NCOLS
                   COMPUTE RM-LEN = (I - 1) * NCOLS + J
                   IF RAT-NUM-LOW (RM-LEN) NOT = 0
                       OR RAT-NUM-HIGH (RM-LEN) NOT = 0
                       MOVE 1 TO ROW-NONZERO
                   END-IF
               END-PERFORM
               ADD ROW-NONZERO TO NONZERO-ROWS
           END-PERFORM
           MOVE NONZERO-ROWS TO EXPECTED-PIVOTS
           IF PIVOTS NOT = EXPECTED-PIVOTS
               DISPLAY "rref rank differs from its nonzero rows"
               PERFORM FAIL
           END-IF
           .

       SPLIT-LIST.
           MOVE 0 TO ITEM-COUNT
           IF LIST-TEXT = SPACES
               EXIT PARAGRAPH
           END-IF
           COMPUTE LIST-LEN =
               FUNCTION LENGTH(FUNCTION TRIM(LIST-TEXT TRAILING))
           MOVE 1 TO PTR
           PERFORM UNTIL PTR > LIST-LEN
               ADD 1 TO ITEM-COUNT
               UNSTRING LIST-TEXT (1:LIST-LEN) DELIMITED BY ","
                   INTO ITEM-TEXT (ITEM-COUNT) WITH POINTER PTR
           END-PERFORM
           .

       PARSE-NUMBER.
           COMPUTE NUM-LEN = FUNCTION LENGTH(FUNCTION TRIM(NUM-TEXT))
           CALL "rmc_parse_i64" USING
               BY REFERENCE NUM-TEXT
               BY VALUE NUM-LEN
               BY REFERENCE NUM-VALUE
               RETURNING PARSE-RC
           END-CALL
           IF PARSE-RC NOT = 0
               DISPLAY "bad number in the fixture: " NUM-TEXT
               PERFORM FAIL
           END-IF
           .

       FAIL.
           DISPLAY "FAIL: " FUNCTION TRIM(F-FUNC) " "
               FUNCTION TRIM(F-ARGS (1:200))
           MOVE 1 TO RETURN-CODE
           STOP RUN
           .
