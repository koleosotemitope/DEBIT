
--$Database = Research
--$Dataframe = Set Database big_projects
use big_projects;

--$Dataframe = Drop DEMOGRAPHICS
DROP TABLE IF EXISTS DEBIT.DEMOGRAPHICS
;

--$Dataframe = Create DEMOGRAPHICS

WITH Cohort AS (
    SELECT *
    FROM OPENQUERY(LIVE_EPR, '
        SELECT
        Cohort.PATIENT_HASH                                     AS PATIENT_HASH
            , Cohort.PATIENT_ID                                 AS PATIENT_ID
            , Cohort.DATE_OF_BIRTH                              AS DATE_OF_BIRTH
            , EXTRACT(YEAR FROM Cohort.DATE_OF_BIRTH)           AS YEAR_OF_BIRTH
            , EXTRACT(MONTH FROM Cohort.DATE_OF_BIRTH)          AS MONTH_OF_BIRTH
            , Cohort.DATE_OF_DEATH                              AS DATE_OF_DEATH
            , Cohort.SEX                                        AS SEX
            , Cohort.ETHNIC_GROUP                               AS ETHNIC_GROUP
            , Cohort.POSTCODE                                   AS POSTCODE
            , Cohort.CCG_CODE                                   AS CCG_CODE
            , Decode.DESCRIPTION                                AS ETHNICITY
            , Dep.IMD_DECILE                                    AS IMD_DECILE
         FROM DEBIT_AUX_COHORT               Cohort
         LEFT JOIN CLINICAL_DECODE               Decode     ON (Decode.DOMAIN = ''ETHNIC_GROUP''
                                                            AND Decode.CODING_METHOD = ''MAT''
                                                            AND Decode.CODE = Cohort.ETHNIC_GROUP )
        LEFT JOIN POSTCODE_MAP               Pcm            ON (Pcm.POSTCODE = REPLACE(Cohort.POSTCODE, '' '', ''''))
        LEFT JOIN LSOA_DEPRIVATION           Dep            ON (Dep.LSOA_CODE = Pcm.LSOA_CODE)
        WHERE   Cohort.PATIENT_NO IS NOT NULL
    ')
)
,  Processing AS (
    SELECT
         PATIENT_ID
       , PATIENT_HASH
       , YEAR_OF_BIRTH
       , MONTH_OF_BIRTH
       , CASE 
            WHEN DATE_OF_DEATH IS NULL THEN 'N'
            ELSE 'Y'
        END AS DECEASED
       , CASE 
            WHEN SEX = 'M' THEN 'Male'
            WHEN SEX = 'F' THEN 'Female'
            ELSE 'Unknown'
         END AS SEX
       , CASE 
            WHEN ETHNIC_GROUP IN ('Z''X') THEN 'Unknown'
            WHEN ETHNIC_GROUP IS NULL THEN 'Unknown'
            WHEN ETHNIC_GROUP = '0' THEN 'White British'
            ELSE ETHNICITY
        END AS ETHNICITY
       , IMD_DECILE
    FROM Cohort
)
SELECT *
INTO DEBIT.DEMOGRAPHICS
FROM Processing;




