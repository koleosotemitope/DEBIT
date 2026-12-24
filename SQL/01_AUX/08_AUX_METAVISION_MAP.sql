--$Database  = Research
use big_projects
;

--$Dataframe = Drop AUX_MV_MAP
DROP TABLE IF EXISTS big_projects.DEBIT.AUX_MV_MAP
;

--$Dataframe = Create AUX_MV_MAP
WITH    Visits AS (
        SELECT      Cohort.PATIENT_ID
                ,   Visits.*
        FROM        big_projects.DEBIT.AUX_VISITS   Visits
        INNER JOIN  big_projects.DEBIT.AUX_COHORT   Cohort  ON (Cohort.NHS_NUMBER = Visits.NHS_NUMBER)
    )

    ,   MVSpells AS (
        SELECT      Visits.PATIENT_ID           AS PATIENT_ID
                ,   Visits.VISIT_ID             AS VISIT_ID
                ,   Visits.LOCAL_ENCOUNTER_NO   AS LOCAL_ENCOUNTER_NO
                ,   Visits.START_DATETIME       AS START_DATETIME
                ,   Visits.END_DATETIME         AS END_DATETIME
                ,   MVSpells.PatientId          AS MV_SPELL_ID
                ,   'Archive'                   AS MV_SOURCE

        FROM        Visits                                              Visits
        INNER JOIN  [METAVISION].[Southampton_Archive].[dbo].[Patients] MVSpells   ON (MVSpells.SocialSecurity = Visits.LOCAL_ENCOUNTER_NO COLLATE DATABASE_DEFAULT)

        UNION

        SELECT      Visits.PATIENT_ID           AS PATIENT_ID
                ,   Visits.VISIT_ID             AS VISIT_ID
                ,   Visits.LOCAL_ENCOUNTER_NO   AS LOCAL_ENCOUNTER_NO
                ,   Visits.START_DATETIME       AS START_DATETIME
                ,   Visits.END_DATETIME         AS END_DATETIME
                ,   MVSpells.PatientId          AS MV_SPELL_ID
                ,   'Prod'                      AS MV_SOURCE

        FROM        Visits                                              Visits
        INNER JOIN  [METAVISION].[Southampton_Prod].[dbo].[Patients]    MVSpells   ON (MVSpells.SocialSecurity = Visits.LOCAL_ENCOUNTER_NO COLLATE DATABASE_DEFAULT)
    )

    ,   Combined AS (
        SELECT  MVSpells.*
            ,   ROW_NUMBER ( ) OVER (
                PARTITION BY 	LOCAL_ENCOUNTER_NO
                            ,   MV_SPELL_ID
                ORDER BY 		MV_SOURCE ASC) AS SOURCE_RANK
        FROM    MVSpells
    )

SELECT  PATIENT_ID
    ,   VISIT_ID
    ,   LOCAL_ENCOUNTER_NO
    ,   START_DATETIME
    ,   END_DATETIME
    ,   MV_SPELL_ID
    ,   MV_SOURCE

INTO    big_projects.DEBIT.AUX_MV_MAP

FROM    Combined
WHERE   1=1
    AND SOURCE_RANK = 1
;
