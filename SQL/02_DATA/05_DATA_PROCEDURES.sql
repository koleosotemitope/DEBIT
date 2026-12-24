-- $Database    = LIVE_EPR
-- $Dataframe = Drop Procedures
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_ALL_PROCEDURES'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- $Dataframe = Create Procedures
CREATE TABLE DEBIT_ALL_PROCEDURES AS

WITH    Visits AS (
        SELECT      Cohort.PATIENT_ID
                ,   AuxVisits.SPELL_ID
                ,   AuxVisits.VISIT_ID
                ,   Cohort.NHS_NUMBER
                ,   Cohort.PATIENT_NO
                ,   Cohort.DATE_OF_BIRTH
                ,   AuxVisits.ADMIT_DATETIME
                ,   AuxVisits.DISCHARGE_DATETIME

        FROM        DEBIT_AUX_Visits      AuxVisits
        INNER JOIN  DEBIT_AUX_COHORT      Cohort        ON (Cohort.PATIENT_NO = AuxVisits.PATIENT_NO)

        WHERE   1=1
            AND SPELL_ID IS NOT NULL -- to get only inpatient Data
    )


    ,   Procedures AS (

            
        SELECT DISTINCT Visits.PATIENT_ID                                               AS PATIENT_ID
                    ,   Visits.VISIT_ID                                                 AS VISIT_ID
                    ,   Procedures.PROCEDURE_DATE                                       AS PROCEDURE_DATE
                    ,   Procedures.MATCH_RANK                                           AS RANK
                    ,   Procedures.OPCS4_CODE                                           AS OPCS4_CODE 
        FROM            Visits                      Visits
        INNER JOIN      DEBIT_PROCEDURES            Procedures  ON (Procedures.NHS_NUMBER = Visits.NHS_NUMBER)
        ORDER BY VISIT_ID, RANK
    )

SELECT  *
FROM    Procedures
;

