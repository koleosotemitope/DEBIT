-- $Database = LIVE_EPR

-- $Dataframe = Drop DEBIT_AUX_COHORT



BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_AUX_COHORT'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- $Dataframe = Create DEBIT_AUX_COHORT
CREATE TABLE DEBIT_AUX_COHORT AS

WITH Spells AS (
SELECT DISTINCT Spells.PATIENT_HASH                  AS PATIENT_HASH
            ,   Spells.NHS_NUMBER                    AS NHS_NUMBER
            ,   Spells.PATIENT_NO                    AS PATIENT_NO
            ,   Spells.ENCOUNTER_NO                  AS ENCOUNTER_NO
            ,   Spells.ADMISSION_DATE                AS ADMISSION_DATE
            ,   Spells.DISCHARGE_DATE                AS DISCHARGE_DATE
            ,   Spells.DATE_OF_DEATH                 AS DATE_OF_DEATH
            ,   Spells.LENGTH_OF_STAY                AS LENGTH_OF_STAY
            ,   Spells.DISCHARGE_DESTINATION         AS DISCHARGE_DESTINATION
            ,   Spells.ADMISSION_TYPE                AS ADMISSION_TYPE
FROM           DEBIT_AUX_SPELLS   Spells
    ),

Cohort AS (
    SELECT  ROW_NUMBER() OVER 
                      ( PARTITION BY Spells.PATIENT_NO    ORDER BY Spells.ADMISSION_DATE DESC NULLS LAST
                                                                          ,Spells.DISCHARGE_DATE DESC NULLS LAST
                                                                          ,Spells.ENCOUNTER_NO DESC
                       )                                    AS  PATIENT_RN
            ,   Spells.PATIENT_HASH                         AS  PATIENT_HASH
            ,   Spells.NHS_NUMBER                           AS  NHS_NUMBER
            ,   Spells.PATIENT_NO                           AS  PATIENT_NO
            ,   Spells.ENCOUNTER_NO                         AS  ENCOUNTER_NO
            ,   Spells.ADMISSION_DATE                       AS  ADMISSION_DATE
            ,   Spells.DISCHARGE_DATE                       AS  DISCHARGE_DATE
            ,   Patients.DATE_UPDATED                       AS  DATE_UPDATED
            ,   Patients.DATE_OF_BIRTH                      AS  DATE_OF_BIRTH
            ,   Patients.DATE_OF_DEATH                      AS  DATE_OF_DEATH
            ,   Patients.POSTCODE                           AS  POSTCODE
            ,   Patients.SEX                                AS  SEX
            ,   Patients.ETHNIC_GROUP                       AS  ETHNIC_GROUP
            ,   Patients.GP_PCG_CODE                        AS  CCG_CODE
            ,   Spells.LENGTH_OF_STAY                       AS  LENGTH_OF_STAY
            ,   Spells.DISCHARGE_DESTINATION                AS  DISCHARGE_DESTINATION
            ,   Spells.ADMISSION_TYPE                       AS  ADMISSION_TYPE
    FROM        Spells      Spells
    INNER JOIN  PATIENT     Patients    ON (Patients.PATIENT_NO = Spells.PATIENT_NO)
),

Unique_Cohort AS (
SELECT    PATIENT_HASH
      ,   NHS_NUMBER
      ,   PATIENT_NO
      ,   ENCOUNTER_NO
      ,   ADMISSION_DATE
      ,   DISCHARGE_DATE
      ,   DATE_UPDATED
      ,   DATE_OF_BIRTH
      ,   DATE_OF_DEATH
      ,   POSTCODE
      ,   SEX
      ,   ETHNIC_GROUP
      ,   CCG_CODE
      ,   LENGTH_OF_STAY
      ,   DISCHARGE_DESTINATION
      ,   ADMISSION_TYPE
FROM Cohort
WHERE PATIENT_RN = 1
    )

SELECT    CAST(ROWNUM AS INTEGER) AS PATIENT_ID
       ,  Unique_Cohort.*
FROM Unique_Cohort
;

