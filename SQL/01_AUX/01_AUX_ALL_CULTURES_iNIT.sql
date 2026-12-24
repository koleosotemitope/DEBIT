--$Database  = LIVE_EPR
DEFINE StartDate =  '01-JUN-2011'
DEFINE EndDate = '30-JUN-2026'
DEFINE CultureItems = "('BDB3', 'BCTX')"

/*
 - NDOO patients are not excluded in the initial staging table so as not to overload the query
 - The NDOO is applied in the next query
*/

--$DataFrame = Drop AUX_ALL_CULTURES_INITIAL_DEBIT
BEGIN EXECUTE IMMEDIATE 'DROP TABLE AUX_ALL_CULTURES_INITIAL_DEBIT'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

--$DataFrame = Create AUX_ALL_CULTURES_INITIAL_DEBIT
CREATE TABLE AUX_ALL_CULTURES_INITIAL_DEBIT AS

SELECT      Results.PATIENT_NO                   AS PATIENT_NO
        ,   Results.SPECIMEN_ID                  AS SPECIMEN_ID
        ,   Results.SAMPLE_DATE                  AS SAMPLE_DATE
        ,   Results.REPORT_DATE                  AS REPORT_DATE
        ,   Results.UPDATED_DATE                 AS UPDATED_DATE
        ,   Results.REQUEST_TYPE                 AS REQUEST_TYPE
        ,   Results.TEST_CODE                    AS TEST_CODE
        ,   Results.TEST_NAME                    AS TEST_NAME
        ,   Results.CLASS                        AS CLASS
        ,   Results.CONVERSION_STATUS            AS CONVERSION_STATUS
        ,   Results.RESULT_RAW                   AS RESULT_RAW

        ,   CASE
              WHEN Results.RESULT_PROCESSED IS NULL     THEN NULL
              WHEN Results.RESULT_NUMERIC   IS NOT NULL THEN Results.RESULT_PROCESSED

              WHEN Results.RESULT_PROCESSED = 'Scanty Growth'    THEN 'Positive'
              WHEN Results.RESULT_PROCESSED = 'Present'          THEN 'Positive'
              WHEN Results.RESULT_PROCESSED = 'Positive'         THEN 'Positive'
              WHEN Results.RESULT_PROCESSED = 'Moderate Growth'  THEN 'Positive'
              WHEN Results.RESULT_PROCESSED = 'Heavy Growth'     THEN 'Positive'
              WHEN Results.RESULT_PROCESSED = 'Growth'           THEN 'Positive'

              WHEN Results.RESULT_PROCESSED = 'Negative'         THEN 'Negative'
              WHEN Results.RESULT_PROCESSED = 'No Growth'        THEN 'Negative'
              WHEN Results.RESULT_PROCESSED = 'Absent'           THEN 'Negative'

              ELSE Results.RESULT_PROCESSED
            END                                 AS RESULT_PROCESSED -- simplify classifications for detection

        ,   Results.RESULT_NUMERIC              AS RESULT_NUMERIC
        ,   Results.RESULT_OPERATOR             AS RESULT_OPERATOR
        ,   Results.RANGE_FLAG                  AS RANGE_FLAG
        ,   Results.RANGE_RAW                   AS RANGE_RAW
        ,   Results.RANGE_LOW                   AS RANGE_LOW
        ,   Results.RANGE_HIGH                  AS RANGE_HIGH
        ,   Results.UNITS                       AS UNITS
        ,   Results.UCUM_UNIT_CODE              AS UCUM_UNIT_CODE
        ,   Results.UCUM_OMOP_CODE              AS UCUM_OMOP_CODE
        ,   Results.LOINC_CODE                  AS LOINC_CODE
        ,   Results.LOINC_OMOP_CODE             AS LOINC_OMOP_CODE
        ,   Results.COMMENT_EXISTS_FLAG         AS COMMENT_EXISTS_FLAG
        ,   Results.REPORT_EXISTS_FLAG          AS REPORT_EXISTS_FLAG
        ,   Results.SYSTEM_ID                   AS SYSTEM_ID
        ,   Results.REQUEST_ITEM_CODE           AS REQUEST_ITEM_CODE
        ,   Results.RESULT_SEQUENCE             AS RESULT_SEQUENCE
        ,   Results.REQUEST_ITEM_ID             AS REQUEST_ITEM_ID
        ,   Results.SPECIMEN_TYPE               AS SPECIMEN_TYPE

FROM        RESEARCH_PATHOLOGY_RESULTS  Results

WHERE   1=1
    AND REQUEST_ITEM_CODE IN &CultureItems
    AND SAMPLE_DATE >= '&StartDate'
    AND SAMPLE_DATE <= '&EndDate'



