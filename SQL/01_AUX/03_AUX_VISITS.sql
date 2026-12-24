--$Database  = LIVE_EPR
DEFINE StartDate =  '01-JUN-2011'
DEFINE EndDate = '30-JUN-2026'
DEFINE SpellFlex = 365

--$DataFrame = Drop DEBIT_AUX_VISITS
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_AUX_VISITS'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$DataFrame = Create DEBIT_AUX_VISITS
CREATE TABLE DEBIT_AUX_VISITS AS

WITH    AllCultures AS ( -- take all positive cultures
        SELECT  Cultures.PATIENT_NO         AS PATIENT_NO
            ,   Cultures.SPECIMEN_HASH      AS SPECIMEN_HASH
            ,   Cultures.SPECIMEN_ID        AS SPECIMEN_ID
            ,   Cultures.SAMPLE_DATE        AS SAMPLE_DATE
            ,   Cultures.REPORT_DATE        AS REPORT_DATE

        FROM        DEBIT_AUX_ALL_CULTURES     Cultures

        WHERE   1=1
    )

    ,   Patients AS ( -- take distinct patients
        SELECT  DISTINCT PATIENT_NO
        FROM    AllCultures
    )

    ,   AllEDVisits AS ( -- take ALL ED visits for all patients
        SELECT      Patients.PATIENT_NO                                                     AS PATIENT_NO
                ,   EDVisits.ATTENDANCE_NUMBER                                              AS ED_ID
                ,   COALESCE(EDVisits.ARRIVAL_DATETIME
                         , TO_DATE((TO_CHAR(EDVisits.ARRIVAL_DATE,  'DDMONYYYY')
                                          ||EDVisits.ARRIVAL_TIME), 'DDMONYYYYHH24MI'))     AS ARRIVAL_DATETIME

                ,   EDVisits.LEFT_DEPARTMENT_DATETIME                                       AS LEFT_DEPARTMENT_DATETIME
                ,   EDVisits.DEPARTURE_DATETIME                                             AS DEPARTURE_DATETIME

                ,   GREATEST(COALESCE(EDVisits.LEFT_DEPARTMENT_DATETIME
                                    , TO_DATE('01-JAN-1900'))
                           , COALESCE(EDVisits.DEPARTURE_DATETIME
                                    , TO_DATE('01-JAN-1900')))                              AS LEFT_DATETIME


        FROM        Patients            Patients
        INNER JOIN  CM_AE_ATTENDANCE    EDVisits    ON (EDVisits.PATIENT_NUMBER = Patients.PATIENT_NO)

        WHERE   1=1
            AND EDVisits.ARRIVAL_DATE >= TO_DATE('&StartDate') -- allow some flex for long visits
            AND EDVisits.ARRIVAL_DATE <= TO_DATE('&EndDate') -- allow some flex for long visits
    )
    ,   AllSpells AS ( -- take ALL spells for all patients
        SELECT      Patients.PATIENT_NO             AS PATIENT_NO
                ,   Encounters.ENCOUNTER_NO         AS SPELL_ID
                ,   Encounters.ADMIT_DATETIME       AS ADMIT_DATETIME
                ,   Encounters.DISCHARGE_DATETIME   AS DISCHARGE_DATETIME
                ,   Encounters.PATIENT_TYPE         AS PATIENT_TYPE
                ,   Encounters.LOCAL_ENCOUNTER_NO   AS LOCAL_ENCOUNTER_NO

        FROM        Patients                Patients
        INNER JOIN  CM_PATIENT_ENCOUNTER    Encounters    ON (Encounters.PATIENT_NO = Patients.PATIENT_NO)

        WHERE   1=1
            AND Encounters.ADMIT_DATE >= TO_DATE('&StartDate')
            AND Encounters.ADMIT_DATE <= TO_DATE('&EndDate')
            AND Encounters.PATIENT_TYPE IN ('D','I','E')
    )

    ,   AllEncounters AS ( -- merge ALL ED visits and spells (outer join) appropriately
        SELECT      COALESCE(AllEDVisits.PATIENT_NO, AllSpells.PATIENT_NO)      AS PATIENT_NO
                ,   COALESCE(AllSpells.PATIENT_TYPE, 'ED')                      AS VISIT_TYPE
                ,   AllEDVisits.ED_ID                                           AS ED_ID
                ,   AllSpells.SPELL_ID                                          AS SPELL_ID
                ,   AllSpells.LOCAL_ENCOUNTER_NO                                AS LOCAL_ENCOUNTER_NO
                ,   AllEDVisits.ARRIVAL_DATETIME                                AS ED_ARRIVAL_DATETIME
                ,   AllEDVisits.LEFT_DATETIME                                   AS ED_LEFT_DATETIME
                ,   AllSpells.ADMIT_DATETIME                                    AS ADMIT_DATETIME
                ,   AllSpells.DISCHARGE_DATETIME                                AS DISCHARGE_DATETIME

                ,   ROW_NUMBER() OVER(
                        PARTITION BY COALESCE(AllSpells.SPELL_ID, AllEDVisits.ED_ID)
                        ORDER BY     AllEDVisits.ARRIVAL_DATETIME DESC)         AS ED_RANK -- latest ED visit per spell

                ,   ROW_NUMBER() OVER(
                        PARTITION BY COALESCE(AllEDVisits.ED_ID, AllSpells.SPELL_ID)
                        ORDER BY     AllSpells.ADMIT_DATETIME DESC)             AS SPELL_RANK -- earliest spell per ED visit

        FROM            AllEDVisits     AllEDVisits
        FULL OUTER JOIN AllSpells       AllSpells   ON (AllSpells.PATIENT_NO              = AllEDVisits.PATIENT_NO
                                                    AND AllSpells.ADMIT_DATETIME    BETWEEN AllEDVisits.ARRIVAL_DATETIME
                                                                                        AND AllEDVisits.LEFT_DATETIME + (4/24))
    )

    ,   Combined AS ( -- finalise merge, and remove duplicate ED visit-spell joins
        SELECT      PATIENT_NO                      AS PATIENT_NO
                ,   LOCAL_ENCOUNTER_NO              AS LOCAL_ENCOUNTER_NO
                ,   VISIT_TYPE                      AS VISIT_TYPE
                ,   ED_ID                           AS ED_ID
                ,   SPELL_ID                        AS SPELL_ID
                ,   ED_ARRIVAL_DATETIME             AS ED_ARRIVAL_DATETIME

                ,   CASE
                      WHEN ED_LEFT_DATETIME IS NULL THEN NULL
                      ELSE COALESCE(ADMIT_DATETIME
                        ,   ED_LEFT_DATETIME)

                    END                             AS ED_LEFT_DATETIME -- removes data errors in ED discharge causing long ED visits

                ,   ADMIT_DATETIME                  AS ADMIT_DATETIME
                ,   DISCHARGE_DATETIME              AS DISCHARGE_DATETIME

                ,   COALESCE(ED_ARRIVAL_DATETIME
                        , ADMIT_DATETIME)           AS START_DATETIME

                ,   COALESCE(DISCHARGE_DATETIME
                        , COALESCE(ADMIT_DATETIME
                        ,   ED_LEFT_DATETIME))      AS END_DATETIME

                ,   ED_RANK
                ,   SPELL_RANK

        FROM        AllEncounters
        WHERE   1=1
            AND ED_RANK = 1     -- removes duplicates where multiple ED visits connect to the same spell
            AND SPELL_RANK = 1  -- removes duplicates where multiple spells connect to the same ED visit
    )

    ,   Cultures AS ( -- join with cultures (find appropriate visit for each culture)
        SELECT      CAST(STANDARD_HASH(Patients.NHS_NUMBER||Salts.SALT,'SHA256')
                        AS VARCHAR2(128))                                           AS PATIENT_HASH

                ,   CAST(STANDARD_HASH(COALESCE(
                                    Combined.ED_ID
                                ,   Combined.SPELL_ID
                                    )||Salts.SALT,'SHA256')
                        AS VARCHAR2(128))                                           AS VISIT_HASH
                ,   Patients.NHS_NUMBER
                ,   AllCultures.PATIENT_NO
                ,   AllCultures.SPECIMEN_ID
                ,   Combined.VISIT_TYPE
                ,   Combined.ED_ID
                ,   Combined.SPELL_ID
                ,   Combined.LOCAL_ENCOUNTER_NO
                ,   Combined.ED_ARRIVAL_DATETIME
                ,   Combined.ED_LEFT_DATETIME
                ,   Combined.ADMIT_DATETIME
                ,   Combined.DISCHARGE_DATETIME
                ,   Combined.START_DATETIME
                ,   Combined.END_DATETIME
                ,   ROW_NUMBER() OVER(
                        PARTITION BY COALESCE(Combined.ED_ID, Combined.SPELL_ID) -- partition to ID the earliest culture per visit
                        ORDER BY     AllCultures.SAMPLE_DATE ASC, AllCultures.REPORT_DATE ASC) AS CULTURE_RANK

        FROM        AllCultures
        INNER JOIN  Combined        Combined    ON (Combined.PATIENT_NO                   = AllCultures.PATIENT_NO
                                                AND (TRUNC(AllCultures.SAMPLE_DATE) BETWEEN TRUNC(Combined.START_DATETIME)
                                                                                        AND TRUNC(Combined.END_DATETIME))
                                                )
        INNER JOIN  PATIENT     Patients        ON (Patients.PATIENT_NO                 = AllCultures.PATIENT_NO)

        CROSS JOIN  SALT_STORAGE_CURRENT    Salts

        WHERE   1=1
            AND Salts.PROJECT = 'OXAMR'
    )
    ,   Finals AS (
        SELECT      ROW_NUMBER() OVER(ORDER BY START_DATETIME ASC) AS VISIT_ID
                ,   Cultures.*
        FROM            Cultures                        Cultures
        WHERE   1=1
            AND CULTURE_RANK = 1 -- take the earliest specimen per visit
            AND (Cultures.SPELL_ID IS NULL
            OR Cultures.DISCHARGE_DATETIME IS NOT NULL) -- remove unfinished spells
    )

SELECT      VISIT_ID
        ,   PATIENT_HASH
        ,   VISIT_HASH
        ,   NHS_NUMBER
        ,   PATIENT_NO
        ,   SPECIMEN_ID
        ,   VISIT_TYPE
        ,   ED_ID
        ,   SPELL_ID
        ,   LOCAL_ENCOUNTER_NO
        ,   START_DATETIME
        ,   END_DATETIME
        ,   ED_ARRIVAL_DATETIME
        ,   ED_LEFT_DATETIME
        ,   ADMIT_DATETIME
        ,   DISCHARGE_DATETIME

FROM        Finals
ORDER BY    Finals.START_DATETIME ASC
;

