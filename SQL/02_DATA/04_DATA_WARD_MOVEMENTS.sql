-- $Database = LIVE_EPR

--$Dataframe = Drop Ward Movements
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_WARD_MOVEMENTS'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$Dataframe = Create Ward Movements
CREATE TABLE DEBIT_WARD_MOVEMENTS AS

WITH    Spells AS (
        SELECT      Visits.VISIT_ID
                ,   Cohort.PATIENT_ID
                ,   Visits.SPELL_ID

        FROM        DEBIT_AUX_VISITS   Visits
        INNER JOIN  DEBIT_AUX_COHORT   Cohort       ON (Cohort.NHS_NUMBER   = Visits.NHS_NUMBER)

        WHERE   1=1
            AND Visits.SPELL_ID IS NOT NULL
    )

    ,   ValidLocations AS (
        SELECT      Spells.PATIENT_ID                       AS PATIENT_ID
                ,   Spells.VISIT_ID                         AS VISIT_ID
                ,   ROW_NUMBER() OVER (PARTITION BY PATIENT_ID
                                                ,   VISIT_ID
                                       ORDER BY     WARD_STAY_START_DATE
                                )                           AS SEQUENCE
                ,   Wards.WARD_STAY_START_DATE              AS WARD_STAY_START_DATE
                ,   Wards.WARD_STAY_END_DATE                AS WARD_STAY_END_DATE



                ,   Location.Description                    AS WARD_NAME
                ,   Location.CLINICAL_CARE_INTENSITY        AS CLINICAL_CARE_INTENSITY
                ,   WardDec.NAME                            AS WARD_CLASSIFIER

        FROM        Spells                     Spells
        INNER  JOIN CM_ENCOUNTER_WARDSTAY      Wards         ON (Wards.ENCOUNTER_NO    = Spells.SPELL_ID)
        INNER JOIN  CM_WARDS                   Location      ON (Location.WARD_CODE    = Wards.WARD_CODE)
        INNER JOIN  camis_cri_cri_careintens   WardDec       ON (WardDec.CODE          = Location.CLINICAL_CARE_INTENSITY)

        WHERE   1=1
        -- AND Wards.HOSPITAL_CODE   ='SGH'
    )

SELECT  *
FROM    ValidLocations
;
