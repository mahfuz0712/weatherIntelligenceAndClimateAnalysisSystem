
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
