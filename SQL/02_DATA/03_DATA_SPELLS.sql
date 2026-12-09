--$Database = Research
--$Dataframe = Set Database big_projects
use big_projects;

--$Dataframe = Drop SPELLS
DROP TABLE IF EXISTS DEBIT.SPELLS
;

--$Dataframe = Create SPELLS
WITH    AuxSpells AS (
        SELECT          Cohort.PATIENT_ID                       AS PATIENT_ID
                    ,   AuxSpells.SPELL_ID                      AS SPELL_ID
                    ,   AuxSpells.ADMISSION_DATE                AS ADMISSION_DATE   
                    ,   AuxSpells.DISCHARGE_DATE                AS DISCHARGE_DATE
                    ,   AuxSpells.ORGANISATION_CODE             AS ORGANISATION_CODE
                    ,   AuxSpells.ADMISSION_METHOD_CODE         AS ADMISSION_METHOD_CODE
                    ,   AuxSpells.ADMISSION_METHOD              AS ADMISSION_METHOD
                    ,   AuxSpells.ADMISSION_SOURCE_CODE         AS ADMISSION_SOURCE_CODE
                    ,   AuxSpells.ADMISSION_SOURCE              AS ADMISSION_SOURCE
                    ,   AuxSpells.DISCHARGE_DESTINATION_CODE    AS DISCHARGE_DESTINATION_CODE
                    ,   AuxSpells.DISCHARGE_DESTINATION         AS DISCHARGE_DESTINATION                                     
        FROM        DEBIT.AUX_SPELLS   AuxSpells
        INNER JOIN  DEBIT.AUX_COHORT   Cohort         ON (Cohort.PATIENT_HASH     = AuxSpells.PATIENT_HASH)
    )
SELECT * 
INTO DEBIT.SPELLS
FROM AuxSpells
ORDER BY PATIENT_ID, ADMISSION_DATE ASC
;
--$Dataframe = Index SPELLS
-- Clustered index enforces this physical row order on every future read (heap tables don't retain ORDER BY from SELECT INTO)
CREATE CLUSTERED INDEX IX_SPELLS_PATIENT_ID_ADMISSION_DATE
ON DEBIT.SPELLS (PATIENT_ID ASC, ADMISSION_DATE ASC)
;

