-- ============================================================
-- Phase 3 Schema Updates: Per-Manager Isolated Vendor Profile
-- Run this in Supabase Dashboard → SQL Editor
-- ============================================================

-- 1. Ensure each authenticated manager has at most one vendor row
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'vendors_user_id_unique'
  ) THEN
    ALTER TABLE public.vendors
      ADD CONSTRAINT vendors_user_id_unique UNIQUE (user_id);
  END IF;
END $$;

-- 2. Extend public.vendors with all 3-step Milk Booth Setup fields
ALTER TABLE public.vendors
  ADD COLUMN IF NOT EXISTS email VARCHAR(255),
  ADD COLUMN IF NOT EXISTS age INTEGER,
  ADD COLUMN IF NOT EXISTS gender VARCHAR(20) DEFAULT 'male',
  ADD COLUMN IF NOT EXISTS preferred_language VARCHAR(30) DEFAULT 'Tamil',
  ADD COLUMN IF NOT EXISTS business_type VARCHAR(30) DEFAULT 'soleProprietor',
  ADD COLUMN IF NOT EXISTS route_area TEXT,
  ADD COLUMN IF NOT EXISTS working_hours_from VARCHAR(20) DEFAULT '05:00 AM',
  ADD COLUMN IF NOT EXISTS working_hours_to VARCHAR(20) DEFAULT '09:00 AM',
  ADD COLUMN IF NOT EXISTS evening_hours_from VARCHAR(20) DEFAULT '04:30 PM',
  ADD COLUMN IF NOT EXISTS evening_hours_to VARCHAR(20) DEFAULT '07:30 PM',
  ADD COLUMN IF NOT EXISTS delivery_days INTEGER[] DEFAULT ARRAY[0,1,2,3,4,5,6],
  ADD COLUMN IF NOT EXISTS operating_mode VARCHAR(20) DEFAULT 'solo',
  ADD COLUMN IF NOT EXISTS fssai_license VARCHAR(50),
  ADD COLUMN IF NOT EXISTS cow_milk_rate DECIMAL(10, 2) DEFAULT 54.0,
  ADD COLUMN IF NOT EXISTS buffalo_milk_rate DECIMAL(10, 2) DEFAULT 64.0,
  ADD COLUMN IF NOT EXISTS extra_milk_types JSONB DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS pack_sizes TEXT[] DEFAULT ARRAY['500ml','1L'],
  ADD COLUMN IF NOT EXISTS min_order_liters DECIMAL(5, 2) DEFAULT 0.5,
  ADD COLUMN IF NOT EXISTS payment_cycle VARCHAR(20) DEFAULT 'monthly',
  ADD COLUMN IF NOT EXISTS late_payment_reminder BOOLEAN DEFAULT TRUE;

-- 3. Unique constraints on vendor_settings & milk_types for clean upserts
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'vendor_settings_vendor_id_unique'
  ) THEN
    ALTER TABLE public.vendor_settings
      ADD CONSTRAINT vendor_settings_vendor_id_unique UNIQUE (vendor_id);
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'milk_types_vendor_name_unique'
  ) THEN
    ALTER TABLE public.milk_types
      ADD CONSTRAINT milk_types_vendor_name_unique UNIQUE (vendor_id, name);
  END IF;
END $$;

-- 4. Ensure strict per-manager RLS on vendors, vendor_settings, and milk_types
ALTER TABLE public.vendors ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Vendors can view own profile" ON public.vendors;
CREATE POLICY "Vendors can view own profile" ON public.vendors
  FOR SELECT USING (user_id = auth.uid());

DROP POLICY IF EXISTS "Vendors can insert own profile" ON public.vendors;
CREATE POLICY "Vendors can insert own profile" ON public.vendors
  FOR INSERT WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS "Vendors can update own profile" ON public.vendors;
CREATE POLICY "Vendors can update own profile" ON public.vendors
  FOR UPDATE USING (user_id = auth.uid());
