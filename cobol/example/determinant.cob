      *> Determinant of the matrix 1 2 / 3 4. The output is -2.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. DETERMINANT-EXAMPLE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY RMSTATUS.
       COPY RMCALLS.
       01  ENTRIES.
           05  ENTRY-VALUE  BINARY-DOUBLE OCCURS 4.
       01  WORK-BYTES       PIC X(1024).
       01  RESULT.
           COPY RMINTEGER REPLACING ==:P:== BY ==RESULT==.
       01  ERR-DETAIL.
           COPY RMDETAIL REPLACING ==:P:== BY ==DETAIL==.
       01  STATUS-CODE      BINARY-LONG.
       01  RESULT-TEXT      PIC X(48).
       01  TEXT-LEN         BINARY-DOUBLE UNSIGNED VALUE 48.
       PROCEDURE DIVISION.
           MOVE 1 TO ENTRY-VALUE (1)
           MOVE 2 TO ENTRY-VALUE (2)
           MOVE 3 TO ENTRY-VALUE (3)
           MOVE 4 TO ENTRY-VALUE (4)
           MOVE 4 TO RM-LEN
           MOVE 2 TO RM-ROWS
           MOVE 2 TO RM-COLUMNS
           MOVE 1024 TO RM-WORK-LEN
           CALL "rmc_determinant" USING
               BY REFERENCE ENTRIES
               BY VALUE RM-LEN RM-ROWS RM-COLUMNS
               BY REFERENCE WORK-BYTES
               BY VALUE RM-WORK-LEN
               BY REFERENCE RESULT ERR-DETAIL
               RETURNING STATUS-CODE
           END-CALL
           IF STATUS-CODE = RM-SUCCESS
               CALL "rmc_integer_text" USING
                   BY REFERENCE RESULT RESULT-TEXT
                   BY VALUE TEXT-LEN
               END-CALL
               DISPLAY FUNCTION TRIM(RESULT-TEXT)
           ELSE
               DISPLAY "Status: " STATUS-CODE
               DISPLAY FUNCTION TRIM(DETAIL-ARGUMENT TRAILING)
               DISPLAY FUNCTION TRIM(DETAIL-REASON TRAILING)
           END-IF
           STOP RUN.
