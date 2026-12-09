--$Database  = Research
use big_projects
;

--$Dataframe = Drop AUX_MV_MAP
DROP TABLE IF EXISTS big_projects.DEBIT.AUX_MV_MAP
;

--$Dataframe = Create AUX_MV_MAP
WITH    Wards  AS (
        SELECT      Wards.*
        FROM        big_projects.DEBIT.AUX_WARDS    Wards
        INNER JOIN  big_projects.DEBIT.AUX_COHORT   Cohort  ON (Cohort.PATIENT_ID = Wards.PATIENT_ID)
        WHERE   1=1
           -- AND Wards.HDU_OR_ICU  = 'N'
    )
,
MVSpells AS (
    SELECT      Wards.PATIENT_ID            AS PATIENT_ID
            ,   Wards.SPELL_ID              AS SPELL_ID
            ,   Wards.LOCAL_ENCOUNTER_NO    AS LOCAL_ENCOUNTER_NO
            ,   Wards.SEQUENCE              AS SEQUENCE
            ,   Wards.START_DATE            AS START_DATE
            ,   Wards.END_DATE              AS END_DATE
            ,   MVSpells.PatientId          AS MV_SPELL_ID
            ,   'Archive'                   AS MV_SOURCE
    FROM        Wards                                               Wards 
    INNER JOIN  [METAVISION].[Southampton_Archive].[dbo].[Patients] MVSpells   ON (MVSpells.SocialSecurity = Wards.LOCAL_ENCOUNTER_NO COLLATE DATABASE_DEFAULT)
    UNION ALL
    SELECT      Wards.PATIENT_ID            AS PATIENT_ID
            ,   Wards.SPELL_ID              AS SPELL_ID
            ,   Wards.LOCAL_ENCOUNTER_NO    AS LOCAL_ENCOUNTER_NO
            ,   Wards.SEQUENCE              AS SEQUENCE
            ,   Wards.START_DATE            AS START_DATE
            ,   Wards.END_DATE              AS END_DATE
            ,   MVSpells.PatientId          AS MV_SPELL_ID
            ,   'Prod'                      AS MV_SOURCE
    FROM        Wards                                               Wards 
    INNER JOIN  [METAVISION].[Southampton_Prod].[dbo].[Patients]    MVSpells   ON (MVSpells.SocialSecurity = Wards.LOCAL_ENCOUNTER_NO COLLATE DATABASE_DEFAULT)
   )
,   
Combined AS (
    SELECT  MVSpells.*
        ,   ROW_NUMBER ( ) OVER (
            PARTITION BY 	LOCAL_ENCOUNTER_NO
                        ,   MV_SPELL_ID
                        ,   SEQUENCE
            ORDER BY 		MV_SOURCE ASC) AS SOURCE_RANK
    FROM    MVSpells
    )
SELECT  PATIENT_ID
    ,   SPELL_ID
    ,   SEQUENCE
    ,   LOCAL_ENCOUNTER_NO
    ,   START_DATE
    ,   END_DATE
    ,   MV_SPELL_ID
    ,   MV_SOURCE

INTO    big_projects.DEBIT.AUX_MV_MAP
FROM    Combined
WHERE   1=1
    AND SOURCE_RANK = 1
;

