-- $Database    = LIVE_EPR
-- $Dataframe = Drop Diagnoses

BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_DIAGNOSES'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- $Dataframe = Create Diagnoses
CREATE TABLE DEBIT_DIAGNOSES AS

With    Diagnoses AS (
        SELECT DISTINCT Cohort.PATIENT_ID               AS PATIENT_ID
                    ,   Visits.VISIT_ID                 AS VISIT_ID
                    ,   Diagnoses.DIAGNOSIS_CODE        AS DIAGNOSIS_CODE
                    ,   CASE
                          WHEN    Diagnoses.RANK = 1
                          THEN    'Y'
                          ELSE    'N'
                        END                             AS  PRIMARY_DIAGNOSIS

        FROM        DEBIT_AUX_VISITS                    Visits
        INNER JOIN  DEBIT_AUX_COHORT                    Cohort              ON  (Cohort.NHS_NUMBER          =   Visits.NHS_NUMBER)
        LEFT JOIN   CM_ENCOUNTER_DIAGNOSIS              Diagnoses           ON  (Diagnoses.ENCOUNTER_NO     =   Visits.SPELL_ID)
        LEFT JOIN   CM_DIAGNOSIS                        DiagList            ON  (DiagList.DIAGNOSIS_CODE    =   Diagnoses.DIAGNOSIS_CODE
                                                                            AND  DiagList.CODING_METHOD     =   Diagnoses.CODING_METHOD)


        WHERE   1=1
            AND Visits.SPELL_ID IS NOT NULL
            AND Diagnoses.CODING_METHOD = '10'

        ORDER BY    Cohort.PATIENT_ID
                ,   Visits.VISIT_ID
    )

    ,   Ranked AS (
        SELECT  Diagnoses.PATIENT_ID            AS PATIENT_ID
            ,   Diagnoses.VISIT_ID              AS VISIT_ID
            ,   Diagnoses.DIAGNOSIS_CODE        AS DIAGNOSIS_CODE
            ,   Diagnoses.PRIMARY_DIAGNOSIS     AS PRIMARY_DIAGNOSIS

            ,   ROW_NUMBER() OVER(
                    PARTITION BY  Diagnoses.PATIENT_ID
                              ,   Diagnoses.VISIT_ID
                              ,   Diagnoses.DIAGNOSIS_CODE
                    ORDER BY     CASE
                                   WHEN Diagnoses.PRIMARY_DIAGNOSIS = 'Y'
                                   THEN 0
                                   ELSE 1
                                 END ASC)       AS RANK -- prefer primary where diagnoses are duplicated over episodes

        FROM    Diagnoses
    )

    ,   Deduplicated AS (
        SELECT  DISTINCT    PATIENT_ID
                        ,   VISIT_ID
                        ,   DIAGNOSIS_CODE
                        ,   PRIMARY_DIAGNOSIS

        FROM    Ranked      Ranked

        WHERE   1=1
            AND Ranked.RANK = 1

        ORDER BY            PATIENT_ID          ASC
                        ,   VISIT_ID            ASC
                        ,   DIAGNOSIS_CODE      DESC
                        ,   PRIMARY_DIAGNOSIS   ASC
    )

SELECT  *
FROM    Deduplicated
;



