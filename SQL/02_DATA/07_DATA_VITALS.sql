/*
DESCRIPTION
This query executes by creating two combined loops - one for each MetaVision database,
and one for each batch of patients based on PATIENT_ID modulo 100.

It is optimised to reduce transaction log pressure by committing after each small batch.

We use --$Split = False to instruct Kraken to run the whole script as one, allowing the
use of DECLAREd variables in SQL Server. There is therefore a single DataFrame flag.

We use NOCOUNT to prevent SQL Server from repeatedly returning messages about the number
of rows after each batch which can prematurely terminate Python query connections.

We use XACT_ABORT to abort transactions on errors to avoid leaving transactions open.

We use PATIENT_ID % @BatchModulus = @BatchNo to split patients into evenly distributed
batches. Here @BatchModulus = 100.

Errors are specifically thrown if encountered to break downstream Kraken pipelines.

The query:
 1) Drops the table
 2) Creates the table
 3) Creates a unique index with IGNORE_DUP_KEY to prevent duplicate entry
 4) Establishes settings and parameters
 5) Loops through each database and batch, inserting data in smaller committed batches
 6) Throws a hard SQL Server error if any batch fails
*/

--$Database  = RESEARCH
--$Split  = False
--$DataFrame = Create Vitals
--$Isolation_level=AUTOCOMMIT

SET NOCOUNT ON;
SET XACT_ABORT ON;
SET IMPLICIT_TRANSACTIONS OFF;

-- Drop Vitals Table --
DROP TABLE IF EXISTS big_projects.DEBIT.VITALS
;

-- Create Vitals Table --
CREATE TABLE big_projects.DEBIT.VITALS
(       PATIENT_ID              INTEGER         NOT NULL
    ,   SPELL_ID                INTEGER         NOT NULL
    ,   PARAMETER_ID            INTEGER         NOT NULL
    ,   [TIME]                  DATETIME2       NOT NULL
    ,   VALUE                   FLOAT           NULL
)
;

-- Create Vitals Unique Index --
CREATE UNIQUE INDEX UX_VITALS_patient_spell_param_time
    ON big_projects.DEBIT.VITALS
    (
          PATIENT_ID
        , SPELL_ID
        , PARAMETER_ID
        , [TIME]
    )
    WITH (IGNORE_DUP_KEY = ON)
;

-- Declare Sources --
DECLARE @Sources TABLE
(
      SourceNo      INT IDENTITY(1,1)
    , MV_SOURCE     VARCHAR(20)
    , SignalsDb     SYSNAME
)
;

-- Set Databases --
INSERT INTO @Sources
(
      MV_SOURCE
    , SignalsDb
)
VALUES
      ('Archive', 'Southampton_Archive')
    , ('Prod',    'Southampton_Prod')
;

-- Declare Loop Variables --
DECLARE @SourceNo       INT;
DECLARE @MaxSourceNo    INT;
DECLARE @MV_SOURCE      VARCHAR(20);
DECLARE @SignalsDb      SYSNAME;
DECLARE @BatchNo        INT;
DECLARE @BatchModulus   INT = 100;
DECLARE @SQL            NVARCHAR(MAX);
DECLARE @ThrowMessage   NVARCHAR(2048);

SET @SourceNo = 1;

SELECT @MaxSourceNo = MAX(SourceNo)
FROM @Sources
;

IF @MaxSourceNo IS NULL
BEGIN
    ;THROW 51001, 'No MetaVision sources were configured.', 1;
END
;

-- Begin Batch Insertion --
WHILE @SourceNo <= @MaxSourceNo
BEGIN
    SELECT
          @MV_SOURCE = MV_SOURCE
        , @SignalsDb = SignalsDb
    FROM @Sources
    WHERE SourceNo = @SourceNo
    ;

    SET @BatchNo = 0;

    WHILE @BatchNo < @BatchModulus
    BEGIN
        SET @SQL = N'
            ;WITH Spells AS
            (
                SELECT
                      PATIENT_ID
                    , SPELL_ID
                    , MV_SPELL_ID
                    , START_DATE
                    , END_DATE
                FROM big_projects.DEBIT.AUX_MV_MAP
                WHERE MV_SOURCE = @MV_SOURCE
                  AND PATIENT_ID % @BatchModulus = @BatchNo
            )

            , VitalList AS
            (
                SELECT
                      PARAMETER_ID
                    , Addition
                    , Multiplier
                FROM big_projects.DEBIT.AUX_VITAL_LIST
            )

            , AllSignals AS
            (
                SELECT
                      Spells.PATIENT_ID                       AS PATIENT_ID
                    , Spells.SPELL_ID                         AS SPELL_ID
                    , Signals.ParameterId                     AS PARAMETER_ID
                    , Signals.[Time]                          AS [TIME]
                    , (Signals.VALUE - VitalList.Addition)
                        / VitalList.Multiplier                AS VALUE

                FROM Spells

                INNER JOIN [METAVISION].' + QUOTENAME(@SignalsDb) + N'.[dbo].[Signals] Signals
                    ON  Signals.PatientId = Spells.MV_SPELL_ID
                    AND Signals.[Time]   >= Spells.START_DATE
                    AND Signals.[Time]   <  Spells.END_DATE

                INNER JOIN VitalList
                    ON VitalList.PARAMETER_ID = Signals.ParameterId

                WHERE 1=1
                    AND Signals.Error = 0
                    AND Signals.ParameterID IN
                    (
                        SELECT PARAMETER_ID
                        FROM VitalList
                    )
            )

            INSERT INTO big_projects.DEBIT.VITALS
            (
                  PATIENT_ID
                , SPELL_ID
                , PARAMETER_ID
                , [TIME]
                , VALUE
            )
            SELECT
                  PATIENT_ID
                , SPELL_ID
                , PARAMETER_ID
                , [TIME]
                , MIN(VALUE) AS VALUE
            FROM AllSignals
            GROUP BY
                  PATIENT_ID
                , SPELL_ID
                , PARAMETER_ID
                , [TIME]
            OPTION (RECOMPILE)
            ;
        ';

        BEGIN TRY
            BEGIN TRANSACTION;

            EXEC sys.sp_executesql
                  @SQL
                , N'@MV_SOURCE VARCHAR(20), @BatchNo INT, @BatchModulus INT'
                , @MV_SOURCE     = @MV_SOURCE
                , @BatchNo       = @BatchNo
                , @BatchModulus  = @BatchModulus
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
                          'Error loading '
                        , @SignalsDb
                        , ' batch '
                        , @BatchNo
                        , ' of '
                        , @BatchModulus
                        , ': '
                        , ERROR_MESSAGE()
                    )
                , 2048
                )
            ;

            THROW 51000, @ThrowMessage, 1;
        END CATCH
        ;

        SET @BatchNo += 1;
    END
    ;

    SET @SourceNo += 1;
END
;
