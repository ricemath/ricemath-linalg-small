      *> Given one invalid input for each of the 18 exact-matrix functions, when it
      *> is called, then the caller gets a status and the outputs stay unchanged.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ERRORS-SPACES.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY RMSTATUS.
       COPY RMCALLS.
       01  ENTRIES.
           05  ENTRY-VALUE   BINARY-DOUBLE OCCURS 3.
       01  RHS.
           05  RHS-VALUE     BINARY-DOUBLE OCCURS 3.
       01  X-RATS            PIC X(64).
       01  PARAM             BINARY-DOUBLE VALUE 2.
       01  COUNTS.
           05  COUNT-VALUE   BINARY-DOUBLE UNSIGNED OCCURS 2.
       01  OUT-RATS.
           05  OUT-RAT OCCURS 8.
           COPY RMRATIONAL REPLACING ==:P:== BY ==RAT==.
       01  NO-X-LEN          BINARY-DOUBLE UNSIGNED VALUE 0.
       01  ERR-DETAIL.
           COPY RMDETAIL REPLACING ==:P:== BY ==DETAIL==.
       01  STATUS-CODE       BINARY-LONG.
       01  OP                BINARY-LONG.
       01  K                 BINARY-LONG.
       PROCEDURE DIVISION.
       MAIN.
           MOVE 1 TO ENTRY-VALUE (1)
           MOVE 2 TO ENTRY-VALUE (2)
           MOVE 3 TO ENTRY-VALUE (3)
           PERFORM VARYING OP FROM 1 BY 1 UNTIL OP > 18
               PERFORM ONE-CALL
           END-PERFORM
           DISPLAY "COBOL space error tests OK: 18"
           STOP RUN.

      *> The length 3 does not match the 2 by 2 shape, so every function rejects it.
       ONE-CALL.
           MOVE 3 TO RM-LEN RM-B-LEN
           MOVE 2 TO RM-ROWS RM-COLUMNS
           MOVE 8 TO RM-OUT-LEN
           MOVE 2 TO PARAM
           IF OP = 7
               MOVE -1 TO PARAM
           END-IF
           MOVE 97 TO COUNT-VALUE (1) COUNT-VALUE (2)
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 8
               MOVE 97 TO RAT-NUM-LOW (K) RAT-DEN-LOW (K)
               MOVE 0 TO RAT-NUM-HIGH (K) RAT-DEN-HIGH (K)
           END-PERFORM
           MOVE -1 TO STATUS-CODE
           EVALUATE OP
               WHEN 1
                   CALL "rmc_inverse" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 2
                   CALL "rmc_inverse_with_determinant" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 3
                   CALL "rmc_matrix_power" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 4
                   CALL "rmc_trace" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 5
                   CALL "rmc_transpose" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 6
                   CALL "rmc_multiply" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 7
                   CALL "rmc_identity" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 8
                   CALL "rmc_is_symmetric" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 9
                   CALL "rmc_is_positive_definite_exact" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 10
                   CALL "rmc_nullspace" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 11
                   CALL "rmc_nullspace_integer" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 12
                   CALL "rmc_column_space" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 13
                   CALL "rmc_row_space" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 14
                   CALL "rmc_rank_nullity" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 15
                   CALL "rmc_solve_general" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 16
                   CALL "rmc_least_squares_exact" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 17
                   CALL "rmc_residual_exact" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
               WHEN 18
                   CALL "rmc_projection_matrix" USING
                       BY REFERENCE ENTRIES
                       BY VALUE RM-LEN RM-ROWS RM-COLUMNS
                       BY REFERENCE RHS
                       BY VALUE RM-B-LEN
                       BY REFERENCE X-RATS
                       BY VALUE NO-X-LEN PARAM
                       BY REFERENCE OUT-RATS
                       BY VALUE RM-OUT-LEN
                       BY REFERENCE COUNTS ERR-DETAIL
                       RETURNING STATUS-CODE
                   END-CALL
           END-EVALUATE
           IF STATUS-CODE NOT = RM-INVALID-INPUT AND STATUS-CODE NOT = RM-LENGTH
               DISPLAY "function " OP " gave status " STATUS-CODE
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           IF DETAIL-KIND NOT = STATUS-CODE
               DISPLAY "function " OP " detail differs from the status"
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 8
               IF RAT-NUM-LOW (K) NOT = 97 OR RAT-DEN-LOW (K) NOT = 97
                   DISPLAY "function " OP " changed an output"
                   MOVE 1 TO RETURN-CODE
                   STOP RUN
               END-IF
           END-PERFORM
           IF COUNT-VALUE (1) NOT = 97 OR COUNT-VALUE (2) NOT = 97
               DISPLAY "function " OP " changed the counts"
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           .
