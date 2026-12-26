      *> Given the rows of tests/fixtures/spaces.tsv, when each COBOL call runs,
      *> then every status and every result agrees with the file.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SPACES.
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
       01  FIXTURE-PATH      PIC X(512) VALUE "tests/fixtures/spaces.tsv".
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
       01  A4                PIC X(1500).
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
       01  NCOLS             BINARY-LONG.
       01  I                 BINARY-LONG.
       01  OP                BINARY-LONG.
       01  HITS              BINARY-LONG OCCURS 5 VALUE 0.
       01  ENTRIES.
           05  ENTRY-VALUE   BINARY-DOUBLE OCCURS 600.
       01  RHS.
           05  RHS-VALUE     BINARY-DOUBLE OCCURS 600.
       01  PARAM             BINARY-DOUBLE VALUE 0.
       01  COUNTS.
           05  COUNT-VALUE   BINARY-DOUBLE UNSIGNED OCCURS 2.
       01  OUT-RATS.
           05  OUT-RAT OCCURS 600.
           COPY RMRATIONAL REPLACING ==:P:== BY ==RAT==.
       01  SOL-RATS.
           05  SOL-RAT OCCURS 600.
           COPY RMRATIONAL REPLACING ==:P:== BY ==SOL==.
       01  SOL-LEN           BINARY-DOUBLE UNSIGNED.
       01  NO-X-LEN          BINARY-DOUBLE UNSIGNED VALUE 0.
       01  ERR-DETAIL.
           COPY RMDETAIL REPLACING ==:P:== BY ==DETAIL==.
       01  STATUS-CODE       BINARY-LONG.
       01  EXPECTED-STATUS   BINARY-LONG.
       01  TXT               PIC X(100).
       01  TXT-LEN           BINARY-DOUBLE UNSIGNED VALUE 100.
       01  ACTUAL            PIC X(1500).
       01  EXPECTED          PIC X(1000).
       01  APTR              BINARY-LONG.
       01  COUNT-EDIT        PIC Z(17)9.
       01  SHOWN             BINARY-LONG.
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
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
               IF HITS (I) = 0
                   DISPLAY "a function has no fixture"
                   PERFORM FAIL
               END-IF
           END-PERFORM
           DISPLAY "COBOL space fixtures OK: " HITS (1) " " HITS (2)
               " " HITS (3) " " HITS (4) " " HITS (5)
           STOP RUN.

       ONE-LINE.
           IF LINE-REC (1:1) = "#" OR LINE-REC (1:8) = "function"
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO F-FUNC F-ARGS F-ERR F-VAL F-SCALE
           UNSTRING LINE-REC DELIMITED BY X"09" INTO
               F-FUNC F-ARGS F-ERR F-VAL F-SCALE
           MOVE SPACES TO A1 A2 A3 A4
           UNSTRING F-ARGS DELIMITED BY ";" INTO A1 A2 A3 A4
           MOVE A1 TO NUM-TEXT
           PERFORM PARSE-NUMBER
           MOVE NUM-VALUE TO N
           MOVE N TO NCOLS
           EVALUATE FUNCTION TRIM(F-FUNC)
               WHEN "inverse" MOVE 1 TO OP
               WHEN "rank_nullity" MOVE 2 TO OP
               WHEN "nullspace_integer" MOVE 3 TO OP
               WHEN "positive_definite" MOVE 4 TO OP
               WHEN "least_squares" MOVE 5 TO OP
               WHEN OTHER
                   DISPLAY "unknown fixture function"
                   PERFORM FAIL
           END-EVALUATE
           IF OP = 1 OR OP = 4
               MOVE A2 TO LIST-TEXT
           ELSE
               MOVE A2 TO NUM-TEXT
               PERFORM PARSE-NUMBER
               MOVE NUM-VALUE TO NCOLS
               MOVE A3 TO LIST-TEXT
           END-IF
           PERFORM SPLIT-LIST
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > ITEM-COUNT
               MOVE ITEM-TEXT (I) TO NUM-TEXT
               PERFORM PARSE-NUMBER
               MOVE NUM-VALUE TO ENTRY-VALUE (I)
           END-PERFORM
           MOVE ITEM-COUNT TO RM-LEN
           MOVE N TO RM-ROWS
           MOVE NCOLS TO RM-COLUMNS
           MOVE 0 TO RM-B-LEN
           IF OP = 5
               MOVE A4 TO LIST-TEXT
               PERFORM SPLIT-LIST
               PERFORM VARYING I FROM 1 BY 1 UNTIL I > ITEM-COUNT
                   MOVE ITEM-TEXT (I) TO NUM-TEXT
                   PERFORM PARSE-NUMBER
                   MOVE NUM-VALUE TO RHS-VALUE (I)
               END-PERFORM
               MOVE ITEM-COUNT TO RM-B-LEN
           END-IF
           MOVE 600 TO RM-OUT-LEN
           MOVE 0 TO SOL-LEN
           PERFORM RESET-OUTPUTS
           PERFORM CALL-C
           MOVE RM-SUCCESS TO EXPECTED-STATUS
           IF F-ERR NOT = SPACES
               MOVE RM-INVALID-INPUT TO EXPECTED-STATUS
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
           MOVE 0 TO COUNT-VALUE (1) COUNT-VALUE (2)
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 600
               MOVE 97 TO RAT-NUM-LOW (I) RAT-DEN-LOW (I)
               MOVE 0 TO RAT-NUM-HIGH (I) RAT-DEN-HIGH (I)
           END-PERFORM
           .

       CALL-C.
           EVALUATE OP
               WHEN 1
                   CALL "rmc_inverse" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE SOL-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 2
                   CALL "rmc_rank_nullity" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE SOL-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 3
                   CALL "rmc_nullspace_integer" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE SOL-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 4
                   CALL "rmc_is_positive_definite_exact" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE SOL-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 5
                   CALL "rmc_least_squares_exact" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE SOL-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
           END-EVALUATE
           .

       CHECK-UNCHANGED.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 600
               IF RAT-NUM-LOW (I) NOT = 97 OR RAT-DEN-LOW (I) NOT = 97
                   OR RAT-NUM-HIGH (I) NOT = 0
                   DISPLAY "an error changed an output"
                   PERFORM FAIL
               END-IF
           END-PERFORM
           .

       CHECK-VALUE.
           MOVE SPACES TO ACTUAL
           MOVE 1 TO APTR
           EVALUATE OP
               WHEN 1 WHEN 3
                   PERFORM APPEND-ALL
               WHEN 2
                   MOVE COUNT-VALUE (1) TO COUNT-EDIT
                   STRING FUNCTION TRIM(COUNT-EDIT) "," DELIMITED BY SIZE
                       INTO ACTUAL WITH POINTER APTR
                   MOVE 1 TO I
                   PERFORM APPEND-NUMERATOR
               WHEN 4
                   IF COUNT-VALUE (1) = 1
                       STRING "true" DELIMITED BY SIZE
                           INTO ACTUAL WITH POINTER APTR
                   ELSE
                       STRING "false" DELIMITED BY SIZE
                           INTO ACTUAL WITH POINTER APTR
                   END-IF
               WHEN 5
                   PERFORM APPEND-ALL
                   MOVE OUT-RATS TO SOL-RATS
                   MOVE COUNT-VALUE (2) TO SOL-LEN
                   PERFORM RESIDUAL-CALL
                   STRING "," DELIMITED BY SIZE
                       INTO ACTUAL WITH POINTER APTR
                   PERFORM APPEND-ALL
           END-EVALUATE
           MOVE F-VAL TO EXPECTED
           INSPECT EXPECTED REPLACING ALL "|" BY ","
           IF FUNCTION TRIM(ACTUAL) NOT = FUNCTION TRIM(EXPECTED)
               DISPLAY "expected " FUNCTION TRIM(EXPECTED)
               DISPLAY "got      " FUNCTION TRIM(ACTUAL)
               PERFORM FAIL
           END-IF
           .

      *> The residual of the least squares answer, from the same matrix and right side.
       RESIDUAL-CALL.
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 600
               MOVE 97 TO RAT-NUM-LOW (I) RAT-DEN-LOW (I)
               MOVE 0 TO RAT-NUM-HIGH (I) RAT-DEN-HIGH (I)
           END-PERFORM
           CALL "rmc_residual_exact" USING
               BY REFERENCE ENTRIES
               BY VALUE RM-LEN RM-ROWS RM-COLUMNS
               BY REFERENCE RHS
               BY VALUE RM-B-LEN
               BY REFERENCE SOL-RATS
               BY VALUE SOL-LEN PARAM
               BY REFERENCE OUT-RATS
               BY VALUE RM-OUT-LEN
               BY REFERENCE COUNTS ERR-DETAIL
               RETURNING STATUS-CODE
           END-CALL
           IF STATUS-CODE NOT = RM-SUCCESS
               DISPLAY "residual status " STATUS-CODE
               PERFORM FAIL
           END-IF
           .

      *> Append the COUNT-VALUE (2) fractions of the output, separated by commas.
       APPEND-ALL.
           MOVE COUNT-VALUE (2) TO SHOWN
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > SHOWN
               CALL "rmc_rational_text" USING
                   BY REFERENCE RAT-NUM-LOW (I) TXT BY VALUE TXT-LEN
               END-CALL
               STRING FUNCTION TRIM(TXT) DELIMITED BY SIZE
                   INTO ACTUAL WITH POINTER APTR
               IF I < SHOWN
                   STRING "," DELIMITED BY SIZE
                       INTO ACTUAL WITH POINTER APTR
               END-IF
           END-PERFORM
           .

       APPEND-NUMERATOR.
           CALL "rmc_integer_text" USING
               BY REFERENCE RAT-NUM-LOW (I) TXT BY VALUE TXT-LEN
           END-CALL
           STRING FUNCTION TRIM(TXT) DELIMITED BY SIZE
               INTO ACTUAL WITH POINTER APTR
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
