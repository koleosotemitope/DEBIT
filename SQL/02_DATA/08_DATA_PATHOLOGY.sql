

/*
DESCRIPTION
Recreates big_projects.DEBIT.PATHOLOGY and loads pathology data from LIVE_EPR
in ten batches based on PATIENT_ID % 10.

We use --$Split = False to instruct Kraken to run the whole script as one, allowing the
use of DECLAREd variables in SQL Server. There is therefore a single DataFrame flag.

We use NOCOUNT to prevent SQL Server from repeatedly returning messages about the number
of rows after each batch which can prematurely terminate Python query connections.

We use XACT_ABORT to abort transactions on errors to avoid leaving transactions open.

We use PATIENT_ID % 10 = @BatchNo to create ten even batches based on the final digit of
PATIENT_ID. Using the first digit would not create even batches.

Errors are specifically thrown if encountered to break downstream Kraken pipelines.

The query:
 1) Drops the table
 2) Creates the table
 3) Establishes settings and parameters
 4) Loops over each batch, inserting data in batches of patients
 5) Throws a hard SQL Server error if any batch fails
*/

--$Database  = RESEARCH
--$Split = False
--$DataFrame = Create PATHOLOGY
--$Isolation_level=AUTOCOMMIT

SET NOCOUNT ON;
SET XACT_ABORT ON;

USE big_projects;

DROP TABLE IF EXISTS big_projects.DEBIT.PATHOLOGY
;

CREATE TABLE big_projects.DEBIT.PATHOLOGY
(
        PATHOLOGY_ID        BIGINT IDENTITY(1,1) PRIMARY KEY
    ,   PATIENT_ID          BIGINT
    ,   SPELL_ID            BIGINT
    ,   SAMPLE_DATE         DATETIME2
    ,   DATE_REPORTED       DATETIME2
    ,   SPECIMEN_TYPE       VARCHAR(500)
    ,   REQUEST_TYPE        VARCHAR(12)
    ,   TEST_CODE           VARCHAR(12)
    ,   OUTPUT_CLASS        VARCHAR(64)
    ,   CONVERSION_STATUS   VARCHAR(64)
    ,   RESULT_RAW          VARCHAR(100)
    ,   RESULT_PROCESSED    VARCHAR(100)
    ,   RANGE_HIGH          FLOAT
    ,   RANGE_LOW           FLOAT
)
;

DECLARE @BatchNo        INT;
DECLARE @ThrowMessage   NVARCHAR(2048);
DECLARE @SQL            NVARCHAR(MAX);

SET @BatchNo = 0;

WHILE @BatchNo <= 9
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        SET @SQL = N'
        WITH Results AS
        (
            SELECT *
            FROM OPENQUERY(LIVE_EPR, ''
                SELECT
                        Cohort.PATIENT_ID               AS PATIENT_ID
                    ,   AuxSpells.SPELL_ID              AS SPELL_ID
                    ,   ResPath.SAMPLE_DATE             AS SAMPLE_DATE
                    ,   NVL(
                              ResPath.REPORT_DATE
                            , ResPath.UPDATED_DATE
                        )                               AS DATE_REPORTED
                    ,   Specimens.SPECIMEN_TYPE         AS SPECIMEN_TYPE
                    ,   ResPath.REQUEST_TYPE            AS REQUEST_TYPE
                    ,   ResPath.TEST_CODE               AS TEST_CODE
                    ,   ResPath.Class                   AS OUTPUT_CLASS
                    ,   ResPath.CONVERSION_STATUS       AS CONVERSION_STATUS
                    ,   ResPath.RESULT_RAW              AS RESULT_RAW
                    ,   ResPath.RESULT_PROCESSED        AS RESULT_PROCESSED
                    ,   ResPath.RANGE_HIGH              AS RANGE_HIGH
                    ,   ResPath.RANGE_LOW               AS RANGE_LOW
                FROM            DEBIT_AUX_SPELLS                AuxSpells
                INNER JOIN      DEBIT_AUX_COHORT                Cohort
                    ON          Cohort.PATIENT_HASH             = AuxSpells.PATIENT_HASH
                INNER JOIN      PATIENT                         Patients
                    ON          Patients.NHS_NUMBER             = AuxSpells.NHS_NUMBER
                INNER JOIN      RESEARCH_PATHOLOGY_RESULTS      ResPath
                    ON          ResPath.PATIENT_NO              = Patients.PATIENT_NO
                    AND         ResPath.UPDATED_DATE            BETWEEN AuxSpells.ADMISSION_DATE
                                                                    AND AuxSpells.DISCHARGE_DATE
                INNER JOIN      DEBIT_MAN_TEST_LIST             TestList
                    ON          TestList.REQUEST_TYPE           = ResPath.REQUEST_TYPE
                    AND         TestList.TEST_CODE              = ResPath.TEST_CODE
                LEFT JOIN       RES_SPECIMEN                    Specimens
                    ON          Specimens.SPECIMEN_ID           = ResPath.SPECIMEN_ID
                WHERE           MOD(Cohort.PATIENT_ID, 10)      = ' + CONVERT(VARCHAR(1), @BatchNo) + N'
            '')
        )
        INSERT INTO big_projects.DEBIT.PATHOLOGY
        (
              PATIENT_ID
            , SPELL_ID
            , SAMPLE_DATE
            , DATE_REPORTED
            , SPECIMEN_TYPE
            , REQUEST_TYPE
            , TEST_CODE
            , OUTPUT_CLASS
            , CONVERSION_STATUS
            , RESULT_RAW
            , RESULT_PROCESSED
            , RANGE_HIGH
            , RANGE_LOW
        )
        SELECT
              PATIENT_ID
            , SPELL_ID
            , SAMPLE_DATE
            , DATE_REPORTED
            , SPECIMEN_TYPE
            , REQUEST_TYPE
            , TEST_CODE
            , OUTPUT_CLASS
            , CONVERSION_STATUS
            , RESULT_RAW
            , RESULT_PROCESSED
            , RANGE_HIGH
            , RANGE_LOW
        FROM Results
        ;';

        EXEC sp_executesql @SQL;

        COMMIT TRANSACTION;

        CHECKPOINT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END
        ;

        SET @ThrowMessage =
            LEFT(
                CONCAT(
                      'Error loading PATHOLOGY batch '
                    , @BatchNo
                    , ': '
                    , ERROR_MESSAGE()
                )
            , 2048
            )
        ;

        ;THROW 51000, @ThrowMessage, 1;
    END CATCH
    ;

    SET @BatchNo += 1;
END
;

