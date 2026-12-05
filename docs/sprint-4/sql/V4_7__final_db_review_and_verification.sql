-- ==============================================================================
-- Migration: V4_7__final_db_review_and_verification.sql
-- Sprint 4 Task: [S4-DBA-07] Final DB review: rebuild from migrations, backup, docs
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Final Sprint 4 database health, object inventory, and optimizer statistics
--   verification script across all Sprints 1-4 HOPE ERP tables and views.
-- ==============================================================================

-- 1. Final DB Health & Object Inventory View
CREATE OR REPLACE VIEW public.v_final_db_review_summary AS
SELECT
  (SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE') AS base_table_count,
  (SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'VIEW') AS view_count,
  (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public') AS function_count,
  (SELECT count(*) FROM pg_indexes WHERE schemaname = 'public') AS index_count,
  (SELECT COALESCE(SUM(orphan_count), 0) FROM public.v_database_integrity_summary) AS total_orphan_records,
  CURRENT_TIMESTAMP AS verified_at;

-- 2. Refresh optimizer statistics across all core HOPE ERP tables
ANALYZE public.app_user;
ANALYZE public.user_permission;
ANALYZE public.password_reset_token;
ANALYZE public.password_reset_request;
ANALYZE public.audit_log;
ANALYZE public.customer;
ANALYZE public.product;
ANALYZE public.pricehist;
ANALYZE public.department;
ANALYZE public.job;
ANALYZE public.employee;
ANALYZE public.jobhistory;
ANALYZE public.sales;
ANALYZE public.salesdetail;
ANALYZE public.payment;
