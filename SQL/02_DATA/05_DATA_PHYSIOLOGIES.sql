--$Database = Research
--$Dataframe = Set Database big_projects
use big_projects;

--$Dataframe = Drop PHYSIOLOGY
DROP TABLE IF EXISTS DEBIT.PHYSIOLOGY
;

--$Dataframe = Create PHYSIOLOGY
WITH    Results AS (
        SELECT          PATIENT_ID
                    ,   SPELL_ID
                    ,   ADMISSION_DATE
                    ,   MEASUREMENT_DATE
                    ,   MEASUREMENT_TYPE
                    ,   MEASUREMENT_RESULT
                    ,   UNITS
                    ,   RANK
        FROM    OPENQUERY(LIVE_EPR, '
                WITH    Cohort AS (
                        SELECT      Cohort.PATIENT_ID
                                ,   AuxSpells.SPELL_ID
                                ,   Cohort.NHS_NUMBER
                                ,   Cohort.PATIENT_NO
                                ,   Cohort.DATE_OF_BIRTH
                                ,   AuxSpells.ADMISSION_DATE
                                ,   AuxSpells.DISCHARGE_DATE
                        FROM        DEBIT_AUX_SPELLS      AuxSpells
                        INNER JOIN  DEBIT_AUX_COHORT      Cohort   ON( Cohort.PATIENT_HASH = AuxSpells.PATIENT_HASH)
                        WHERE   1=1
                )
                ,   WeightsRaw AS (
                        SELECT      Cohort.NHS_NUMBER                   AS NHS_NUMBER
                                ,   ''Weight''                          AS MEASUREMENT_TYPE             
                                ,   Weights.MEASURE_DATE                AS MEASUREMENT_DATE
                                ,   Weights.RESULT_NUMERIC              AS MEASUREMENT_RESULT
                                ,   Weights.UNIQUE_ID                   AS MEASUREMENT_ID
                                ,   ''kg''                              AS UNITS
                        FROM        Cohort              Cohort    
                        INNER JOIN  PHYSIOLOGY_RESULT   Weights     ON (Weights.PATIENT_NO      = Cohort.PATIENT_NO
                                                                    AND Weights.TEST_CODE       = ''WEIG''
                                                                    AND Weights.MEASURE_DATE BETWEEN Cohort.ADMISSION_DATE AND Cohort.DISCHARGE_DATE)
                        WHERE   1=1
                        AND Weights.RESULT_NUMERIC  IS NOT NULL
                )
                ,   HeightsRaw AS (
                        SELECT      Cohort.NHS_NUMBER               AS NHS_NUMBER
                                ,   ''Height''                     AS MEASUREMENT_TYPE
                                ,   Heights.MEASURE_DATE           AS MEASUREMENT_DATE
                                ,   Heights.RESULT_NUMERIC         AS MEASUREMENT_RESULT
                                ,   Heights.UNIQUE_ID              AS MEASUREMENT_ID
                                ,   ''cm''                         AS UNITS
                        FROM        Cohort              Cohort    
                        INNER JOIN  PHYSIOLOGY_RESULT   Heights     ON (Heights.PATIENT_NO      = Cohort.PATIENT_NO
                                                                    AND Heights.TEST_CODE       = ''HEIG''
                                                                    AND Heights.MEASURE_DATE BETWEEN Cohort.ADMISSION_DATE AND Cohort.DISCHARGE_DATE)
                        WHERE   1=1
                            AND Heights.RESULT_NUMERIC  IS NOT NULL
                            AND Heights.RESULT_NUMERIC  <> 0
                )
                ,   Combined AS (
                        SELECT * FROM HeightsRaw
                        UNION ALL
                        SELECT * FROM WeightsRaw
                )
                ,   Physiologies AS (
                        SELECT          Cohort.PATIENT_ID                         AS PATIENT_ID
                                    ,   Cohort.SPELL_ID                           AS SPELL_ID
                                    ,   Cohort.ADMISSION_DATE                     AS ADMISSION_DATE                    
                                    ,   Combined.MEASUREMENT_DATE                 AS MEASUREMENT_DATE
                                    ,   Combined.MEASUREMENT_TYPE
                                    ,   ROUND(Combined.MEASUREMENT_RESULT,2)    AS MEASUREMENT_RESULT
                                    ,   Combined.UNITS                          AS UNITS
                                    ,   ROW_NUMBER() OVER(
                                            PARTITION BY    Cohort.PATIENT_ID 
                                                        ,   Cohort.SPELL_ID
                                                        ,   Combined.MEASUREMENT_TYPE
                                            ORDER BY        ABS(Cohort.ADMISSION_DATE
                                                            -Combined.MEASUREMENT_DATE)) AS RANK
                        FROM            Cohort
                        INNER JOIN      Combined        Combined    ON (Combined.NHS_NUMBER = Cohort.NHS_NUMBER)
                        WHERE   1=1
                        AND Cohort.PATIENT_NO IS NOT NULL
                        ORDER BY    Cohort.NHS_NUMBER
                                ,   Combined.MEASUREMENT_DATE
                )
                SELECT          Physiologies.PATIENT_ID
                            ,   Physiologies.SPELL_ID
                            ,   Physiologies.ADMISSION_DATE
                            ,   Physiologies.MEASUREMENT_DATE
                            ,   Physiologies.MEASUREMENT_TYPE
                            ,   Physiologies.MEASUREMENT_RESULT
                            ,   Physiologies.UNITS
                            ,   Physiologies.RANK
                FROM    Physiologies
        ')
    )
SELECT *
INTO DEBIT.PHYSIOLOGY
FROM Results
;

