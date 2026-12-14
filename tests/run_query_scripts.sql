/* =====================================================================
   File   : run_query_scripts.sql
   Purpose: Execute the 45 query scripts (05-07) and the view/procedure/trigger/
            index scripts in one go and stop at the first error. If this script
            finishes without an error, every statement in those files compiled
            and ran on the current database.
   Needs  : SQLCMD mode. In SSMS: Query menu -> SQLCMD Mode. Open this file from
            the tests folder, or edit the :setvar line below to the full path of
            the database folder.
   Status : written but NOT yet executed against SQL Server.
   ===================================================================== */
:on error exit
:setvar DbPath "..\database"

:r $(DbPath)\05_basic_queries.sql
:r $(DbPath)\06_intermediate_queries.sql
:r $(DbPath)\07_advanced_queries.sql
:r $(DbPath)\08_views.sql
:r $(DbPath)\09_stored_procedures.sql
:r $(DbPath)\10_triggers.sql
:r $(DbPath)\11_indexes.sql

PRINT N'All query, view, procedure, trigger and index scripts ran without error.';
GO
