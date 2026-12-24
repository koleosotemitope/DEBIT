/*
Description
 - This query applies the NDOO
 - It also applies two False Positive overrides:
  1) if a Gram stain is positive but timing result are negative, we treat these
     as False Specimens (most likely stain artifacts or bacteria that fail to grow)
  2) if a timing result is positive but the Gram stain was negative, we treat these
     as False Specimens (most likely contamination), unless bacteria are identified

Apparent Matrix
 - Prime = main used to derive positivity
 - Load = loading time
 - Gram = gram stain
 - Time = culture time

Prime | Load | Gram | Time  | Coverage
======|======|======|=======|=============
AER   | --   | GRAE |       | aerobic
ANB   | --   | GRAN |       | anaerobic
PAED  | --   | GRAP | TTDP* | paediatric
BBOS  | BBOL | BBOG | BBOS**| aerobic
BBAS  | BBAL | BBAG | BBAS**| anaerobic
BBPS  | BBPL | BBPG | BBPS**| paediatric

*/

--$DataFrame = Drop AUX_ALL_CULTURES
BEGIN EXECUTE IMMEDIATE 'DROP TABLE DEBIT_AUX_ALL_CULTURES'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$DataFrame = Create AUX_ALL_CULTURES
CREATE TABLE DEBIT_AUX_ALL_CULTURES AS


WITH   AllResults AS (
        SELECT      InitialResults.*
        FROM        AUX_ALL_CULTURES_INITIAL_DEBIT  InitialResults
        INNER JOIN  RESEARCH_PATIENTS               Patients        ON (Patients.PATIENT_NO = InitialResults.PATIENT_NO) -- apply NDOO
        WHERE   1=1
            AND CONVERSION_STATUS != 'DISCARD'
    )

    ,   Specimens AS (
        SELECT DISTINCT AllResults.PATIENT_NO
                    ,   AllResults.SPECIMEN_ID
                    ,   AllResults.SAMPLE_DATE
                    ,   AllResults.SPECIMEN_TYPE        AS SPECIMEN_TYPE
                    ,   DecSpecimens.DESCRIPTION        AS SPECIMEN_NAME
                    ,   MIN(AllResults.REPORT_DATE)     AS REPORT_DATE

        FROM        AllResults          AllResults
        LEFT JOIN   ERR_SPECIMEN_TYPE   DecSpecimens    ON (DecSpecimens.SPECIMEN_TYPE  = AllResults.SPECIMEN_TYPE)

        GROUP BY    AllResults.PATIENT_NO
                ,   AllResults.SPECIMEN_ID
                ,   AllResults.SAMPLE_DATE
                ,   AllResults.SPECIMEN_TYPE
                ,   DecSpecimens.DESCRIPTION
    )

    ,   Results AS (
        SELECT      -- Specimen Data
            Specimens.PATIENT_NO                AS PATIENT_NO
        ,   Specimens.SPECIMEN_ID               AS SPECIMEN_ID
        ,   Specimens.SAMPLE_DATE               AS SAMPLE_DATE
        ,   Specimens.SPECIMEN_TYPE             AS SPECIMEN_TYPE
        ,   Specimens.SPECIMEN_NAME             AS SPECIMEN_NAME
        ,   Specimens.REPORT_DATE               AS REPORT_DATE

            -- Gram Results Processed
        ,   COALESCE(GRAE.RESULT_PROCESSED, BBOG.RESULT_PROCESSED)  AS GRAM_AEROBIC             --aerobic
        ,   COALESCE(GRAN.RESULT_PROCESSED, BBAG.RESULT_PROCESSED)  AS GRAM_ANAEROBIC           --anaerobic
        ,   COALESCE(GRAP.RESULT_PROCESSED, BBPG.RESULT_PROCESSED)  AS GRAM_PAEDIATRIC          --paediatric

            -- Timing Results Processed
        ,   COALESCE(AER.RESULT_PROCESSED, BBOS.RESULT_PROCESSED)   AS TIMING_AEROBIC           --aerobic
        ,   COALESCE(ANB.RESULT_PROCESSED, BBAS.RESULT_PROCESSED)   AS TIMING_ANAEROBIC         --anaerobic
        ,   COALESCE(PAED.RESULT_PROCESSED, BBPS.RESULT_PROCESSED)  AS TIMING_PAEDIATRIC        --paediatric

             -- Gram Results
        ,   COALESCE(GRAE.RESULT_RAW, BBOG.RESULT_RAW)              AS GRAM_AEROBIC_RAW         --aerobic
        ,   COALESCE(GRAN.RESULT_RAW, BBAG.RESULT_RAW)              AS GRAM_ANAEROBIC_RAW       --anaerobic
        ,   COALESCE(GRAP.RESULT_RAW, BBPG.RESULT_RAW)              AS GRAM_PAEDIATRIC_RAW      --paediatric

            -- Timing Results
        ,   COALESCE(AER.RESULT_RAW, BBOS.RESULT_RAW)               AS TIMING_AEROBIC_RAW       --aerobic
        ,   COALESCE(ANB.RESULT_RAW, BBAS.RESULT_RAW)               AS TIMING_ANAEROBIC_RAW     --anaerobic
        ,   COALESCE(PAED.RESULT_RAW, BBPS.RESULT_RAW)              AS TIMING_PAEDIATRIC_RAW    --paediatric


            -- Load Times (where datetime standardised - insignificant number do not confirm)
        ,   CASE
              WHEN LENGTH(REPLACE(BBOL.RESULT_RAW, ' ','')) = 15
              THEN BBOL.RESULT_RAW
              ELSE NULL
            END                                 AS LOAD_AEROBIC

        ,   CASE
              WHEN LENGTH(REPLACE(BBAL.RESULT_RAW, ' ','')) = 15
              THEN BBAL.RESULT_RAW
              ELSE NULL
            END                                 AS LOAD_ANAEROBIC

        ,   CASE
              WHEN LENGTH(REPLACE(BBPL.RESULT_RAW, ' ','')) = 15
              THEN BBPL.RESULT_RAW
              ELSE NULL
            END                                 AS LOAD_PAEDIATRIC

            -- Culture Times
        ,   TTDP.RESULT_PROCESSED               AS TIME_PAED

        FROM        Specimens

        -- Actual Results (aerobic)
        LEFT JOIN   AllResults  AER     ON (AER.SPECIMEN_ID     = Specimens.SPECIMEN_ID
                                        AND AER.TEST_CODE       = 'AER')
        LEFT JOIN   AllResults  BBOS    ON (BBOS.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBOS.TEST_CODE      = 'BBOS')

        -- Actual Results (anaerobic)
        LEFT JOIN   AllResults  ANB     ON (ANB.SPECIMEN_ID     = Specimens.SPECIMEN_ID
                                        AND ANB.TEST_CODE       = 'ANB')
        LEFT JOIN   AllResults  BBAS    ON (BBAS.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBAS.TEST_CODE      = 'BBAS')



        -- Actual Results (paed)
        LEFT JOIN   AllResults  PAED    ON (PAED.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND PAED.TEST_CODE      = 'PAED')
        LEFT JOIN   AllResults  BBPS    ON (BBPS.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBPS.TEST_CODE      = 'BBPS')

        -- Gram Results (aerobic)
        LEFT JOIN   AllResults  GRAE    ON (GRAE.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND GRAE.TEST_CODE      = 'GRAE')
        LEFT JOIN   AllResults  BBOG    ON (BBOG.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBOG.TEST_CODE      = 'BBOG')

        -- Gram Results (anaerobic)
        LEFT JOIN   AllResults  GRAN    ON (GRAN.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND GRAN.TEST_CODE      = 'GRAN')
        LEFT JOIN   AllResults  BBAG    ON (BBAG.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBAG.TEST_CODE      = 'BBAG')

        -- Gram Results (paed)
        LEFT JOIN   AllResults  GRAP    ON (GRAP.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND GRAP.TEST_CODE      = 'GRAP')
        LEFT JOIN   AllResults  BBPG    ON (BBPG.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBPG.TEST_CODE      = 'BBPG')

        -- Load Times
        LEFT JOIN   AllResults  BBOL    ON (BBOL.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBOL.TEST_CODE      = 'BBOL')
        LEFT JOIN   AllResults  BBAL    ON (BBAL.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBAL.TEST_CODE      = 'BBAL')
        LEFT JOIN   AllResults  BBPL    ON (BBPL.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBPL.TEST_CODE      = 'BBPL')

        -- Culture Times
        LEFT JOIN   AllResults  TTDP    ON (TTDP.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND TTDP.TEST_CODE      = 'TTDP')

        -- ?
        LEFT JOIN   AllResults  BBOG    ON (BBOG.SPECIMEN_ID    = Specimens.SPECIMEN_ID
                                        AND BBOG.TEST_CODE      = 'BBOG')
    )

    ,   Organisms AS (
        SELECT      AllOrganisms.SPECIMEN_ID                AS SPECIMEN_ID
                ,   LISTAGG(AllOrganisms.TEST_CODE, ' | ')  AS ORGANISMS

        FROM        Results             Results
        INNER JOIN  RES_TEST_RESULT     AllOrganisms ON (AllOrganisms.SPECIMEN_ID    = Results.SPECIMEN_ID)

        WHERE   1=1
            AND AllOrganisms.TEST_CODE LIKE 'OI_%'

        GROUP BY AllOrganisms.SPECIMEN_ID
    )

    ,   Override AS (
        SELECT      Results.PATIENT_NO
                ,   Results.SPECIMEN_ID
                ,   Results.SAMPLE_DATE
                ,   Results.SPECIMEN_TYPE
                ,   Results.SPECIMEN_NAME
                ,   Results.REPORT_DATE

                  -- Override False Positive gram stains
                ,   CASE
                      WHEN Results.TIMING_AEROBIC    IS NULL OR Results.TIMING_AEROBIC    = 'Negative'
                      THEN NULL
                      ELSE Results.GRAM_AEROBIC
                    END                                         AS GRAM_AEROBIC

                ,   CASE
                      WHEN Results.TIMING_ANAEROBIC  IS NULL OR Results.TIMING_ANAEROBIC  = 'Negative'
                      THEN NULL
                      ELSE Results.GRAM_ANAEROBIC
                    END                                         AS GRAM_ANAEROBIC

                ,   CASE
                      WHEN Results.TIMING_PAEDIATRIC IS NULL OR Results.TIMING_PAEDIATRIC = 'Negative'
                      THEN NULL
                      ELSE Results.GRAM_PAEDIATRIC
                    END                                         AS GRAM_PAEDIATRIC

                -- Override False Positive timing
                ,   CASE WHEN (Results.GRAM_AEROBIC    IS NULL OR Results.GRAM_AEROBIC    = 'Negative') AND Organisms.ORGANISMS IS NULL
                      THEN NULL
                      ELSE Results.TIMING_AEROBIC
                    END                                         AS TIMING_AEROBIC

                ,   CASE WHEN (Results.GRAM_ANAEROBIC  IS NULL OR Results.GRAM_ANAEROBIC  = 'Negative') AND Organisms.ORGANISMS IS NULL
                      THEN NULL
                      ELSE Results.TIMING_ANAEROBIC
                    END                                         AS TIMING_ANAEROBIC

                ,   CASE WHEN (Results.GRAM_PAEDIATRIC IS NULL OR Results.GRAM_PAEDIATRIC = 'Negative') AND Organisms.ORGANISMS IS NULL
                      THEN NULL
                      ELSE Results.TIMING_PAEDIATRIC
                    END                                         AS TIMING_PAEDIATRIC

                ,   Results.GRAM_AEROBIC_RAW
                ,   Results.GRAM_ANAEROBIC_RAW
                ,   Results.GRAM_PAEDIATRIC_RAW
                ,   Results.TIMING_AEROBIC_RAW
                ,   Results.TIMING_ANAEROBIC_RAW
                ,   Results.TIMING_PAEDIATRIC_RAW
                ,   Results.LOAD_AEROBIC
                ,   Results.LOAD_ANAEROBIC
                ,   Results.LOAD_PAEDIATRIC
                ,   Results.TIME_PAED
                ,   Organisms.ORGANISMS

        FROM        Results     Results

        LEFT JOIN   Organisms   Organisms   ON (Organisms.SPECIMEN_ID = Results.SPECIMEN_ID)

        WHERE   1=1

        ORDER BY    Results.SAMPLE_DATE ASC
    )
    ,   Salts AS (
        SELECT  SALT
        FROM (
            SELECT  SALT
                ,   ROW_NUMBER() OVER (ORDER BY START_DATE DESC) AS ROW_NUM
            FROM    RDS.SALT_STORAGE
            WHERE   PROJECT = '&ProjectID'
        )
        WHERE   ROW_NUM = 1
    )
    ,   Final AS (
        SELECT  Override.PATIENT_NO                     AS PATIENT_NO
            ,   Override.SPECIMEN_ID                    AS SPECIMEN_ID
            ,   CAST(STANDARD_HASH(Override.SPECIMEN_ID||Salts.SALT,'SHA256') AS VARCHAR2(128))        AS SPECIMEN_HASH
            ,   Override.SAMPLE_DATE                    AS SAMPLE_DATE
            ,   Override.SPECIMEN_TYPE                  AS SPECIMEN_TYPE
            ,   Override.SPECIMEN_NAME                  AS SPECIMEN_NAME
            ,   Override.REPORT_DATE                    AS REPORT_DATE

            ,   CASE
                  WHEN  GRAM_AEROBIC      = 'Positive'
                     OR GRAM_ANAEROBIC    = 'Positive'
                     OR GRAM_PAEDIATRIC   = 'Positive'
                     OR TIMING_AEROBIC    = 'Positive'
                     OR TIMING_ANAEROBIC  = 'Positive'
                     OR TIMING_PAEDIATRIC = 'Positive'
                  THEN 'Positive'
                  ELSE 'Negative'
                END                                     AS RESULT

            ,   Override.GRAM_AEROBIC                   AS GRAM_AEROBIC
            ,   Override.GRAM_ANAEROBIC                 AS GRAM_ANAEROBIC
            ,   Override.GRAM_PAEDIATRIC                AS GRAM_PAEDIATRIC
            ,   Override.TIMING_AEROBIC                 AS TIMING_AEROBIC
            ,   Override.TIMING_ANAEROBIC               AS TIMING_ANAEROBIC
            ,   Override.TIMING_PAEDIATRIC              AS TIMING_PAEDIATRIC
            ,   Override.GRAM_AEROBIC_RAW               AS GRAM_AEROBIC_RAW
            ,   Override.GRAM_ANAEROBIC_RAW             AS GRAM_ANAEROBIC_RAW
            ,   Override.GRAM_PAEDIATRIC_RAW            AS GRAM_PAEDIATRIC_RAW
            ,   Override.TIMING_AEROBIC_RAW             AS TIMING_AEROBIC_RAW
            ,   Override.TIMING_ANAEROBIC_RAW           AS TIMING_ANAEROBIC_RAW
            ,   Override.TIMING_PAEDIATRIC_RAW          AS TIMING_PAEDIATRIC_RAW
            ,   Override.LOAD_AEROBIC                   AS LOAD_AEROBIC
            ,   Override.LOAD_ANAEROBIC                 AS LOAD_ANAEROBIC
            ,   Override.LOAD_PAEDIATRIC                AS LOAD_PAEDIATRIC
            ,   Override.TIME_PAED                      AS TIME_PAED
            ,   Override.ORGANISMS                      AS ORGANISMS
 
        FROM    Override
        CROSS JOIN Salts
    )
SELECT Final.*
FROM Final
WHERE EXISTS (
    SELECT 1
    FROM DEBIT_PROCE DURES_DIAG Diagnosis
    WHERE Diagnosis.PATIENT_NO = Final.PATIENT_NO
)
; 


