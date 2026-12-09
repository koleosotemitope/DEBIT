-- $Database = LIVE_EPR

DEFINE ProjectID       = "DEBIT"
DEFINE GlobalStartDate          = "01-JAN-2015"
DEFINE GlobalEndDate            = "31-DEC-2025"

--$Dataframe = Drop DEBIT_AUX_ED_VISITS
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_AUX_ED_VISITS'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$Dataframe = Create DEBIT_AUX_ED_VISITS
CREATE TABLE DEBIT_AUX_ED_VISITS AS
WITH    ProjectSalt AS (
        SELECT  SALT
        FROM    SALT_STORAGE_CURRENT
        WHERE   PROJECT = '&ProjectID'
    )
,  CohortPatientNumbers AS (
        SELECT *
        FROM        DEBIT_AUX_COHORT 
    )
, EDVisitsWithTimes AS (
        SELECT      CohortPatients.PATIENT_ID
                ,   CohortPatients.PATIENT_HASH
                ,   EDVisits.ATTENDANCE_NUMBER       AS ED_ID
                ,   EDVisits.LOCAL_ATTENDANCE_NUMBER     AS LOCAL_ATTENDANCE_NUMBER
                ,   COALESCE(
                        EDVisits.ARRIVAL_DATETIME
                    ,   TO_DATE(
                            TO_CHAR(EDVisits.ARRIVAL_DATE, 'DDMONYYYY')
                            || LPAD(EDVisits.ARRIVAL_TIME, 4, '0')
                        ,   'DDMONYYYYHH24MI'
                        )
                    ) AS ED_ARRIVAL_DATETIME
                ,   CASE
                      WHEN EDVisits.LEFT_DEPARTMENT_DATETIME IS NULL
                       AND EDVisits.DEPARTURE_DATETIME IS NULL
                      THEN NULL
                      ELSE GREATEST(
                               COALESCE(EDVisits.LEFT_DEPARTMENT_DATETIME, TO_DATE('01-JAN-1900', 'DD-MON-YYYY'))
                           ,   COALESCE(EDVisits.DEPARTURE_DATETIME, TO_DATE('01-JAN-1900', 'DD-MON-YYYY'))
                           )
                    END AS ED_LEFT_DATETIME
        FROM        CohortPatientNumbers CohortPatients
        INNER JOIN CM_AE_ATTENDANCE  EDVisits ON (EDVisits.PATIENT_NUMBER = CohortPatients.PATIENT_NO)
    )

    ,   DistinctEDVisits AS (
        SELECT DISTINCT
                    EDVisits.PATIENT_ID
                ,   EDVisits.PATIENT_HASH
                ,   CAST(
                        STANDARD_HASH(
                            EDVisits.PATIENT_HASH || '|' || TO_CHAR(EDVisits.ED_ID) || ProjectSalt.SALT
                        ,   'SHA256'
                        ) AS VARCHAR2(128)
                    ) AS ED_VISIT_HASH
                ,   EDVisits.ED_ID
                ,   EDVisits.LOCAL_ATTENDANCE_NUMBER
                ,   EDVisits.ED_ARRIVAL_DATETIME
                ,   EDVisits.ED_LEFT_DATETIME
        FROM        EDVisitsWithTimes EDVisits
        CROSS JOIN  ProjectSalt
        WHERE   1=1
            AND EDVisits.ED_ID IS NOT NULL
            AND EDVisits.ED_ARRIVAL_DATETIME >= TO_DATE('&GlobalStartDate', 'DD-MON-YYYY')
            AND EDVisits.ED_ARRIVAL_DATETIME <= TO_DATE('&GlobalEndDate', 'DD-MON-YYYY') + 1
    )
      -- Retain the salted hash and create a compact ID only for successfully linked visits.
    ,   CandidateSpellLinks AS (
        SELECT      EDVisits.ED_VISIT_HASH
                ,   Spells.SPELL_ID
               
                ,   Spells.ADMISSION_DATE
                ,   ROW_NUMBER() OVER (
                        PARTITION BY EDVisits.ED_VISIT_HASH
                        ORDER BY Spells.ADMISSION_DATE ASC, Spells.SPELL_ID ASC
                    ) AS SPELL_RANK
                ,   ROW_NUMBER() OVER (
                        PARTITION BY Spells.SPELL_ID
                        ORDER BY EDVisits.ED_ARRIVAL_DATETIME DESC, EDVisits.ED_VISIT_HASH ASC
                    ) AS ED_RANK
        FROM        DistinctEDVisits EDVisits
        INNER JOIN  DEBIT_AUX_SPELLS Spells    ON (Spells.PATIENT_HASH = EDVisits.PATIENT_HASH
                                               AND EDVisits.ED_LEFT_DATETIME IS NOT NULL
                                               AND Spells.ADMISSION_DATE BETWEEN EDVisits.ED_ARRIVAL_DATETIME
                                               AND EDVisits.ED_LEFT_DATETIME + (4/24))
    )
    ,   SelectedSpellLinks AS (
        SELECT      ED_VISIT_HASH
                ,   SPELL_ID
        FROM        CandidateSpellLinks
        WHERE       SPELL_RANK = 1
        AND         ED_RANK = 1
    )
    ,   LinkedEDVisits AS (
        SELECT      EDVisits.PATIENT_ID
                ,   EDVisits.PATIENT_HASH
                ,   EDVisits.ED_VISIT_HASH
                ,   EDVisits.ED_ID
                ,   EDVisits.LOCAL_ATTENDANCE_NUMBER
                ,   SpellLinks.SPELL_ID
                ,   EDVisits.ED_ARRIVAL_DATETIME
                ,   EDVisits.ED_LEFT_DATETIME
        FROM        DistinctEDVisits EDVisits
        INNER JOIN  SelectedSpellLinks SpellLinks
                    ON (SpellLinks.ED_VISIT_HASH = EDVisits.ED_VISIT_HASH)
    )
    ,   EDVisits AS (
        SELECT      EDVisits.PATIENT_ID
                ,   EDVisits.PATIENT_HASH
                ,   EDVisits.ED_VISIT_HASH
                ,   ROW_NUMBER() OVER (
                        ORDER BY EDVisits.ED_VISIT_HASH
                               , EDVisits.PATIENT_ID
                               , EDVisits.PATIENT_HASH
                               , EDVisits.ED_ID
                               , EDVisits.ED_ARRIVAL_DATETIME
                               , EDVisits.ED_LEFT_DATETIME
                    ) AS ED_VISIT_ID
                ,   EDVisits.ED_ID
                ,   EDVisits.SPELL_ID
                ,   EDVisits.ED_ARRIVAL_DATETIME
                ,   EDVisits.ED_LEFT_DATETIME
                ,   EDVisits.LOCAL_ATTENDANCE_NUMBER
        FROM        LinkedEDVisits EDVisits
    )
SELECT      EDVisits.PATIENT_ID
        ,   EDVisits.PATIENT_HASH
        ,   EDVisits.ED_VISIT_HASH
        ,   EDVisits.ED_VISIT_ID
        ,   EDVisits.ED_ID
        ,   EDVisits.LOCAL_ATTENDANCE_NUMBER
        ,   EDVisits.SPELL_ID
        ,   EDVisits.ED_ARRIVAL_DATETIME
        ,   EDVisits.ED_LEFT_DATETIME
FROM        EDVisits
;

