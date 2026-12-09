/*
DESCRIPTION
Recreates big_projects.DEBIT.MED_ADMINS and loads medication administration data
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
--$DataFrame = Recreate MED_ADMINS
--$Isolation_level=AUTOCOMMIT

SET NOCOUNT ON;
SET XACT_ABORT ON;

USE big_projects
;

DROP TABLE IF EXISTS big_projects.DEBIT.MED_ADMINS
;

CREATE TABLE big_projects.DEBIT.MED_ADMINS
(         
        MED_ADMIN_ID  BIGINT IDENTITY(1,1) PRIMARY KEY
    ,   PATIENT_ID      BIGINT
    ,   SPELL_ID        BIGINT
    ,   ADMIN_DATETIME  DATETIME2
    ,   DRUG_ID         VARCHAR(7)
)
;

DECLARE @BatchNo        INT;
DECLARE @ThrowMessage   NVARCHAR(2048);

SET @BatchNo = 0;

WHILE @BatchNo <= 9
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO big_projects.DEBIT.MED_ADMINS
        (
              PATIENT_ID
            , SPELL_ID
            , ADMIN_DATETIME
            , DRUG_ID

        )
        SELECT
              Cohort.PATIENT_ID               AS PATIENT_ID
            , Spells.SPELL_ID                 AS SPELL_ID
            , Admins.ADMIN_DATETIME_UTC       AS ADMIN_DATETIME
            , Orders.PRESCRIBING_DRUG_ID      AS DRUG_ID
        FROM        big_projects.DEBIT.AUX_SPELLS                Spells
        INNER JOIN  big_projects.DEBIT.AUX_JAC_COHORT            Cohort
            ON      Cohort.PATIENT_HASH                          = Spells.PATIENT_HASH
        INNER JOIN  WAREHOUSE.JAC.X_MED_ADMINS                   Admins
            ON      Admins.lnkpid                                = Cohort.lnkpid
            AND     Admins.ADMIN_DATETIME_UTC                    BETWEEN Spells.ADMISSION_DATE
                                                                    AND Spells.DISCHARGE_DATE
        INNER JOIN  WAREHOUSE.JAC.X_MED_ORDERS                   Orders
            ON      Admins.lnkpid                                = Orders.lnkpid
            AND     Admins.lnkordid                              = Orders.lnkordid
        INNER JOIN  WAREHOUSE.JAC.DRUG                           Drug
            ON      Drug.DrugId                                  = Orders.prescribing_drug_id
        WHERE 1=1
            AND Orders.order_type = 'Inpatient'
            AND TRY_CONVERT(BIGINT, Cohort.PATIENT_ID) % 10 = @BatchNo
        ;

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
                      'Error loading MED_ADMINS batch '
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



