      *> Given input that the C library rejects, when a function is called,
      *> then the caller gets a status and the program goes on.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ERRORS.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY RMSTATUS.
       COPY RMCALLS.
       01  ENTRIES.
           05  ENTRY-VALUE   BINARY-DOUBLE OCCURS 40.
       01  RHS.
           05  RHS-VALUE     BINARY-DOUBLE OCCURS 10.
       01  WORK-BYTES        PIC X(4096).
       01  SCALAR.
           COPY RMINTEGER REPLACING ==:P:== BY ==SCALAR==.
       01  OUT-INTS.
           05  OUT-INT OCCURS 10.
           COPY RMINTEGER REPLACING ==:P:== BY ==OUT==.
       01  PIVOTS            BINARY-DOUBLE UNSIGNED.
       01  ERR-DETAIL.
           COPY RMDETAIL REPLACING ==:P:== BY ==DETAIL==.
       01  STATUS-CODE       BINARY-LONG.
       01  WANT              BINARY-LONG.
       01  CHECKS            BINARY-LONG VALUE 0.
       01  TXT               PIC X(48).
       01  TXT-LEN           BINARY-DOUBLE UNSIGNED VALUE 48.
       01  BIG               BINARY-DOUBLE VALUE 4611686018427387904.
       01  K                 BINARY-LONG.
       01  NULL-PTR          USAGE POINTER VALUE NULL.
       PROCEDURE DIVISION.
       MAIN.
           MOVE 4096 TO RM-WORK-LEN
           PERFORM SINGULAR-SOLVE
           PERFORM SHORT-INPUT
           PERFORM SHORT-WORK
           PERFORM NULL-POINTER
           PERFORM NOT-SQUARE
           PERFORM OVERFLOW-DETERMINANT
           PERFORM EMPTY-MATRIX
           PERFORM NO-DETAIL
           PERFORM RANK-STILL-WORKS
           DISPLAY "COBOL error tests OK: " CHECKS
           STOP RUN.

      *> A singular matrix gives status 1 and the detail of the rule.
       SINGULAR-SOLVE.
           MOVE 1 TO ENTRY-VALUE (1)
           MOVE 2 TO ENTRY-VALUE (2)
           MOVE 2 TO ENTRY-VALUE (3)
           MOVE 4 TO ENTRY-VALUE (4)
           MOVE 1 TO RHS-VALUE (1)
           MOVE 1 TO RHS-VALUE (2)
           MOVE 4 TO RM-LEN
           MOVE 2 TO RM-ROWS RM-COLUMNS RM-B-LEN RM-OUT-LEN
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
           MOVE RM-INVALID-INPUT TO WANT
           PERFORM EXPECT
           IF DETAIL-ARGUMENT (1:2) NOT = "a" & X"00"
               DISPLAY "wrong detail argument"
               PERFORM FAIL
           END-IF
           IF DETAIL-REASON (1:23) NOT = "the matrix is singular" & X"00"
               DISPLAY "wrong detail reason"
               PERFORM FAIL
           END-IF
           ADD 1 TO CHECKS
           .

      *> The length of the matrix is not rows times columns.
       SHORT-INPUT.
           MOVE 3 TO RM-LEN
           MOVE 2 TO RM-ROWS RM-COLUMNS
           PERFORM CALL-DETERMINANT
           MOVE RM-LENGTH TO WANT
           PERFORM EXPECT
           .

      *> A work buffer of zero bytes is too short.
       SHORT-WORK.
           MOVE 4 TO RM-LEN
           MOVE 2 TO RM-ROWS RM-COLUMNS
           MOVE 0 TO RM-WORK-LEN
           PERFORM CALL-DETERMINANT
           MOVE 4096 TO RM-WORK-LEN
           MOVE RM-LENGTH TO WANT
           PERFORM EXPECT
           .

      *> A null pointer for the matrix data is an error, not a crash.
       NULL-POINTER.
           MOVE 4 TO RM-LEN
           MOVE 2 TO RM-ROWS RM-COLUMNS
           CALL "rmc_determinant" USING
               BY VALUE NULL-PTR
               BY VALUE RM-LEN RM-ROWS RM-COLUMNS
               BY REFERENCE WORK-BYTES
               BY VALUE RM-WORK-LEN
               BY REFERENCE SCALAR ERR-DETAIL
               RETURNING STATUS-CODE
           END-CALL
           MOVE RM-NULL-POINTER TO WANT
           PERFORM EXPECT
           .

      *> A matrix with 2 rows and 3 columns has no determinant.
       NOT-SQUARE.
           MOVE 6 TO RM-LEN
           MOVE 2 TO RM-ROWS
           MOVE 3 TO RM-COLUMNS
           PERFORM CALL-DETERMINANT
           IF STATUS-CODE = RM-SUCCESS
               DISPLAY "a rectangular matrix gave a determinant"
               PERFORM FAIL
           END-IF
           IF DETAIL-KIND NOT = STATUS-CODE
               DISPLAY "detail kind differs from the status"
               PERFORM FAIL
           END-IF
           ADD 1 TO CHECKS
           .

      *> Six rows of 2^62 on the diagonal need more than 128 bits.
       OVERFLOW-DETERMINANT.
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 36
               MOVE 1 TO ENTRY-VALUE (K)
           END-PERFORM
           PERFORM VARYING K FROM 1 BY 7 UNTIL K > 36
               MOVE BIG TO ENTRY-VALUE (K)
           END-PERFORM
           MOVE 36 TO RM-LEN
           MOVE 6 TO RM-ROWS RM-COLUMNS
           PERFORM CALL-DETERMINANT
           MOVE RM-OVERFLOW TO WANT
           PERFORM EXPECT
           .

      *> The empty matrix has determinant 1.
       EMPTY-MATRIX.
           MOVE 0 TO RM-LEN RM-ROWS RM-COLUMNS
           PERFORM CALL-DETERMINANT
           MOVE RM-SUCCESS TO WANT
           PERFORM EXPECT
           CALL "rmc_integer_text" USING
               BY REFERENCE SCALAR TXT BY VALUE TXT-LEN
           END-CALL
           IF FUNCTION TRIM(TXT) NOT = "1"
               DISPLAY "empty determinant is not 1"
               PERFORM FAIL
           END-IF
           .

      *> The detail pointer is optional.
       NO-DETAIL.
           MOVE 1 TO RM-LEN RM-ROWS RM-COLUMNS
           MOVE 7 TO ENTRY-VALUE (1)
           CALL "rmc_determinant" USING
               BY REFERENCE ENTRIES
               BY VALUE RM-LEN RM-ROWS RM-COLUMNS
               BY REFERENCE WORK-BYTES
               BY VALUE RM-WORK-LEN
               BY REFERENCE SCALAR
               BY VALUE NULL-PTR
               RETURNING STATUS-CODE
           END-CALL
           IF STATUS-CODE NOT = RM-SUCCESS OR SCALAR-LOW NOT = 7
               DISPLAY "call without detail failed"
               PERFORM FAIL
           END-IF
           ADD 1 TO CHECKS
           .

      *> After all the errors a good call still works.
       RANK-STILL-WORKS.
           MOVE 1 TO ENTRY-VALUE (1)
           MOVE 2 TO ENTRY-VALUE (2)
           MOVE 2 TO ENTRY-VALUE (3)
           MOVE 4 TO ENTRY-VALUE (4)
           MOVE 4 TO RM-LEN
           MOVE 2 TO RM-ROWS RM-COLUMNS
           CALL "rmc_rank" USING
               BY REFERENCE ENTRIES
               BY VALUE RM-LEN RM-ROWS RM-COLUMNS
               BY REFERENCE WORK-BYTES
               BY VALUE RM-WORK-LEN
               BY REFERENCE PIVOTS ERR-DETAIL
               RETURNING STATUS-CODE
           END-CALL
           IF STATUS-CODE NOT = RM-SUCCESS OR PIVOTS NOT = 1
               DISPLAY "rank after errors is wrong"
               PERFORM FAIL
           END-IF
           ADD 1 TO CHECKS
           .

       CALL-DETERMINANT.
           CALL "rmc_determinant" USING
               BY REFERENCE ENTRIES
               BY VALUE RM-LEN RM-ROWS RM-COLUMNS
               BY REFERENCE WORK-BYTES
               BY VALUE RM-WORK-LEN
               BY REFERENCE SCALAR ERR-DETAIL
               RETURNING STATUS-CODE
           END-CALL
           .

       EXPECT.
           IF STATUS-CODE NOT = WANT
               DISPLAY "status " STATUS-CODE " but wanted " WANT
               PERFORM FAIL
           END-IF
           IF DETAIL-KIND NOT = STATUS-CODE
               DISPLAY "detail kind differs from the status"
               PERFORM FAIL
           END-IF
           ADD 1 TO CHECKS
           .

       FAIL.
           MOVE 1 TO RETURN-CODE
           STOP RUN
           .
