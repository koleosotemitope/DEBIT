-- $Database = LIVE_EPR
-- $Dataframe = Drop DEBIT_PROCEDURES_PRIMARY
ALTER SESSION SET NLS_DATE_FORMAT = 'DD-MON-YYYY HH24:MI:SS'
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_PROCEDURES_PRIMARY'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
-- $Dataframe = Create DEBIT_PROCEDURES_PRIMARY
CREATE TABLE DEBIT_PROCEDURES_PRIMARY AS

WITH Cohort AS (
            SELECT *
            FROM DEBIT_PROCEDURES
            WHERE 1=1
),
Pry_Cohort AS (
    SELECT *
    FROM Cohort
    WHERE OPCS4_CODE IN (
                  -- PRIMARY REPLACEMENT PROCEDURES
                            'W39.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT NEC
                            'W42.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT NEC
                            'W40.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT USING CEMENT
                            'W38.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT NOT USING CEMENT
                            'W41.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT NOT USING CEMENT
                            'W37.1', -- PRIMARY TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT USING CEMENT
                            'W48.1', -- Primary prosthetic replacement of head of femur NEC
                            'W46.1', -- Primary prosthetic replacement of head of femur using cement
                            
                            -- CONVERSION PROCEDURES
                            'W46.0', -- Conversion from previous cemented prosthetic replacement of head of femur
                            'W46.2', -- Conversion to prosthetic replacement of head of femur using cement
                            'W48.0', -- Conversion from previous prosthetic replacement of head of femur NEC
                            'W48.2', -- Conversion to prosthetic replacement of head of femur NEC
                            
                            -- OTHER / ATTENTION / UNSPECIFIED PROCEDURES
                            'W39.9', -- OTHER TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT UNSPECIFIED
                            'W39.4', -- ATTENTION TO TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT NEC
                            'W42.4', -- ATTENTION TO TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT NEC
                            'W42.6', -- ARTHROLYSIS OF TOTAL PROSTHETIC REPLACEMENT OF KNEE JOINT
                            'W37.8', -- OTHER SPECIFIED TOTAL PROSTHETIC REPLACEMENT OF HIP JOINT USING CEMENT
                            'W46.8', -- Other specified prosthetic replacement of head of femur using cement
                            'W48.4', -- Attention to prosthetic replacement of head of femur NEC
                            'W48.9', -- Unspecified other prosthetic replacement of head of femur
                            'W48.5', -- Closed reduction of dislocated prosthetic replacement of head of femur
                            'W46.9', -- Unspecified prosthetic replacement of head of femur using cement
                            'W48.8'  -- Other specified other prosthetic replacement of head of femur
             )
        )
SELECT DISTINCT PATIENT_NO
FROM Pry_Cohort;


