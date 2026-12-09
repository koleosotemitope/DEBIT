-- $Database = LIVE_EPR
DEFINE GlobalStartDate          = "01-JAN-2015"
DEFINE GlobalEndDate            = "31-DEC-2025"
DEFINE MinimumAge               = "18"
DEFINE ProjectID                = "DEBIT"

--$Dataframe = Drop DEBIT_PRE_SPELLS
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_PRE_SPELLS'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$Dataframe = Create DEBIT_PRE_SPELLS

CREATE TABLE DEBIT_PRE_SPELLS AS 

WITH    Patients AS ( -- Prepare patient CTE, accounting for duplicate PATIENT_NOs and mark research eligibility
        SELECT      UniquePatients.NHS_NUMBER
                ,   UniquePatients.MAIN_PATIENT_NO
                ,   UniquePatients.PATIENT_NO
                ,   Patients.DATE_OF_BIRTH      AS DATE_OF_BIRTH
                ,   CASE
                      WHEN  ResearchPatients.PATIENT_NO IS NULL
                      THEN 'N'
                      ELSE 'Y'
                    END                         AS RESEARCH_STATUS
                ,   patients.DATE_OF_DEATH      AS DATE_OF_DEATH
        FROM        PATIENT_DUPLICATE_MAP   UniquePatients
        LEFT JOIN   PATIENT                 Patients            ON (Patients.PATIENT_NO         = UniquePatients.PATIENT_NO)
        LEFT JOIN   RESEARCH_PATIENTS       ResearchPatients    ON (ResearchPatients.PATIENT_NO = UniquePatients.PATIENT_NO)

        WHERE   1=1
                 AND Patients.NHS_NUMBER IS NOT NULL
    )

    ,   Spells AS ( -- Link adult spells from EPR & Casemix greater than 1 day logged under RHM
        SELECT          CAST(STANDARD_HASH(Patients.NHS_NUMBER||Salts.SALT,'SHA256') AS VARCHAR2(128))      AS PATIENT_HASH
                    ,   CAST(STANDARD_HASH(Spells.ADMISSION_NO||Salts.SALT,'SHA256') AS VARCHAR2(128))      AS SPELL_HASH
                    ,   Patients.NHS_NUMBER                                                                 AS NHS_NUMBER
                    ,   Patients.MAIN_PATIENT_NO                                                            AS PATIENT_NO
                    ,   Patients.RESEARCH_STATUS                                                            AS RESEARCH_STATUS
                    ,   Spells.ADMISSION_NO                                                                 AS ADMISSION_NO
                    ,   CMSpells.ENCOUNTER_NO                                                               AS ENCOUNTER_NO
                    ,   CMSpells.LOCAL_ENCOUNTER_NO                                                         AS LOCAL_ENCOUNTER_NO
                    ,   Spells.EXTERNAL_ADMISSION_NO                                                        AS CAMIS_SPELL_NO

                    ,   CASE
                          WHEN TRIM(TRANSLATE(REPLACE(Spells.EXTERNAL_ADMISSION_NO,'IP','17'), '0123456789', ' ')) IS NULL
                          THEN CAST(TRIM(REPLACE(Spells.EXTERNAL_ADMISSION_NO,'IP','17')) AS NUMERIC)
                          ELSE NULL
                        END                                     AS CASEMIX_SPELL_NO -- Converts the CaMIS ID to Casemix (IP to 17), and saves the result if it is numeric
                    ,   Spells.ADMISSION_DATE                   AS ADMISSION_DATE   --- pull admission date time
                    ,   Spells.PAS_DISCHARGE_DATE               AS DISCHARGE_DATE
                    ,   Spells.ORGANISATION_CODE                AS ORGANISATION_CODE
                    ,   Spells.ADMISSION_METHOD                 AS ADMISSION_METHOD_CODE
                    ,   TRIM(DecAdMeth.NAME)                    AS ADMISSION_METHOD
                    ,   CMSpells.ADMIT_SOURCE                   AS ADMISSION_SOURCE_CODE
                    ,   TRIM(DecAdSorc.NAME)                    AS ADMISSION_SOURCE
                    ,   CMSpells.DISCHARGE_DESTINATION          AS DISCHARGE_DESTINATION_CODE
                    ,   TRIM(DecDisDest.NAME)                   AS DISCHARGE_DESTINATION
                    ,   CASE
                        WHEN Spells.ADMISSION_METHOD 
                            IN ('11','12','13','81')
                        THEN 'Elective'
                        WHEN Spells.ADMISSION_METHOD 
                            IN ('21','22','23','24','25','2A','2B','2D','28')
                        THEN 'Non-Elective'
                        WHEN Spells.ADMISSION_METHOD 
                            IN ('31','32','82','83', '2C')
                        THEN 'Maternity'
                        ELSE 'Unknown'
                        END                                     AS ADMISSION_TYPE
                    ,   TRUNC(MONTHS_BETWEEN(
                        Spells.ADMISSION_DATE
                    ,   Patients.DATE_OF_BIRTH)/12)             AS AGE_AT_ADMISSION
                    ,   Spells.SPECIALTY                        AS SPECIALTY
                    ,   CMSpells.LENGTH_OF_STAY                 AS LENGTH_OF_STAY
                    ,   Patients.DATE_OF_DEATH                  AS DATE_OF_DEATH
        FROM            PATIENT_ADT                 Spells
        INNER JOIN      Patients                    Patients    ON (Patients.PATIENT_NO             = Spells.PATIENT_NO)
        INNER JOIN      CM_PATIENT_ENCOUNTER        CMSpells    ON (CMSpells.ENCOUNTER_NO           = REPLACE(Spells.EXTERNAL_ADMISSION_NO,'IP','17'))
        LEFT JOIN       CAMIS_CRI_CRI_ADMIMETH      DecAdMeth   ON (TRIM(DecAdMeth.CODE)            = Spells.ADMISSION_METHOD)
        LEFT JOIN       CAMIS_CRI_CRI_DISDEST       DecDisDest  ON (TRIM(DecDisDest.CODE)           = CMSpells.DISCHARGE_DESTINATION)
        LEFT JOIN       CAMIS_CRI_CRI_ADMISORC      DecAdSorc   ON (TRIM(DecAdSorc.CODE)            = CMSpells.ADMIT_SOURCE)
        CROSS JOIN      SALT_STORAGE_CURRENT        Salts  
        
        WHERE   1=1
            AND Salts.PROJECT               ='&ProjectID'
            AND 
            Spells.ADMISSION_DATE       >= TO_DATE('&GlobalStartDate')
            AND Spells.ADMISSION_DATE   <  TO_DATE('&GlobalEndDate') + 1
            AND ABS(Spells.ADT_SEQUENCE)    =  1                                    -- Prevents duplication from PATIENT_ADT ward moves             
            AND Spells.CANCELLED_FLAG       <> 'Y'                                  -- Prevents Cancelled Spells
            AND Spells.ORGANISATION_CODE    =  'RHM'                                -- Limits to UHS spells
            AND TRUNC(MONTHS_BETWEEN(
                    Spells.ADMISSION_DATE
                ,   Patients.DATE_OF_BIRTH)/12) >= 18                   -- Removes patients under &MinimumAge at admission
            AND Spells.PAS_DISCHARGE_DATE       IS NOT NULL                         -- Removes ongoing spells
            )

        ,   ValidLocations AS ( -- Identify non-ICU SGH wards
        SELECT Spells.*
            ,  Location.Description
            ,  Location.CLINICAL_CARE_INTENSITY

        FROM         Spells                     Spells
        LEFT JOIN    CM_ENCOUNTER_WARDSTAY      Wards         ON (Wards.ENCOUNTER_NO    = Spells.ENCOUNTER_NO)
        INNER JOIN   CM_WARDS                   Location      ON (Location.WARD_CODE    = Wards.WARD_CODE)
        
        WHERE   1=1
            --AND Location.CLINICAL_CARE_INTENSITY  != 11
            AND Wards.HOSPITAL_CODE   ='SGH'
    )

    ,   ValidSpells AS ( -- Identify spells with at least one valid location
        SELECT  DISTINCT ENCOUNTER_NO
        FROM    ValidLocations
   
    )

    ,   Final AS ( -- Final spell selection, excluding maternity-related spells
        SELECT  Spells.*
        FROM        Spells          Spells
        INNER JOIN  ValidSpells     ValidSpells ON (ValidSpells.ENCOUNTER_NO    = Spells.ENCOUNTER_NO)
        WHERE   1=1
            AND     Spells.DISCHARGE_DATE IS NOT NULL
            AND     Spells.ADMISSION_TYPE <> 'Maternity'
            AND     Spells.ADMISSION_METHOD <> ('OTHER PROVIDER PT NOT ADMITTED')
    )
SELECT  *
FROM    Final

;