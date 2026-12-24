--$Database  = LIVE_EPR


--$DataFrame = Drop Visits
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_VISITS'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$DataFrame = Create Visits
CREATE TABLE DEBIT_VISITS AS

WITH    AuxVisits AS (
        SELECT  *
        FROM    DEBIT_AUX_VISITS
    )

    ,   Visits AS (
        SELECT      AuxVisits.PATIENT_HASH
                ,   AuxVisits.VISIT_HASH
                ,   AuxVisits.VISIT_ID

                ,   CASE AuxVisits.VISIT_TYPE
                      WHEN 'E'  THEN 'Emergency Admission'
                      WHEN 'ED' THEN 'ED Attendance Only'
                      ELSE 'Elective Admission'
                    END                             AS VISIT_TYPE
                ,   AuxVisits.START_DATETIME
                ,   AuxVisits.END_DATETIME
                ,   AuxVisits.ED_ARRIVAL_DATETIME
                ,   AuxVisits.ED_LEFT_DATETIME
                ,   AuxVisits.ADMIT_DATETIME
                ,   AuxVisits.DISCHARGE_DATETIME

        FROM    AuxVisits
    )

SELECT  *
FROM    Visits


