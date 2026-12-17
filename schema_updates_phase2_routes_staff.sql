-- ============================================================
-- Phase 2 Schema Updates: Routes, Staff Stop Assignment & RBAC
-- Run this in Supabase Dashboard → SQL Editor
-- ============================================================

-- 1. Named Routes table (managed by Dairy Manager)
CREATE TABLE IF NOT EXISTS public.routes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vendor_id UUID NOT NULL REFERENCES public.vendors(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    area TEXT,
    assigned_staff_id UUID REFERENCES public.staff(id) ON DELETE SET NULL,
    session VARCHAR(20) DEFAULT 'All' CHECK (session IN ('All', 'Morning', 'Evening')),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_routes_vendor_id ON public.routes(vendor_id);
CREATE INDEX IF NOT EXISTS idx_routes_staff_id ON public.routes(assigned_staff_id);

DROP TRIGGER IF EXISTS update_routes_updated_at ON public.routes;
CREATE TRIGGER update_routes_updated_at
  BEFORE UPDATE ON public.routes
  FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();

-- 2. Extend customers with route & staff assignment
ALTER TABLE public.customers
  ADD COLUMN IF NOT EXISTS route_id UUID REFERENCES public.routes(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS staff_id UUID REFERENCES public.staff(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS route_sequence INTEGER DEFAULT 1;

CREATE INDEX IF NOT EXISTS idx_customers_staff_id ON public.customers(staff_id);

-- 3. Extend deliveries with route, staff assignment & fulfillment details
ALTER TABLE public.deliveries
  ADD COLUMN IF NOT EXISTS route_id UUID REFERENCES public.routes(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS route_name VARCHAR(255),
  ADD COLUMN IF NOT EXISTS staff_id UUID REFERENCES public.staff(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS route_sequence INTEGER DEFAULT 1,
  ADD COLUMN IF NOT EXISTS delivered_quantity DECIMAL(5, 2),
  ADD COLUMN IF NOT EXISTS extra_milk_qty DECIMAL(5, 2) DEFAULT 0,
  ADD COLUMN IF NOT EXISTS skip_reason TEXT,
  ADD COLUMN IF NOT EXISTS delivery_note TEXT;

CREATE INDEX IF NOT EXISTS idx_deliveries_staff_date
  ON public.deliveries(staff_id, delivery_date);

-- 4. Helper: get current active staff id for auth.uid()
CREATE OR REPLACE FUNCTION get_staff_id()
RETURNS UUID AS $$
  SELECT id FROM public.staff
  WHERE user_id = auth.uid() AND is_active = TRUE
  LIMIT 1;
$$ LANGUAGE sql SECURITY DEFINER;

-- 5. RPC: Claim/link staff account after OTP verification
CREATE OR REPLACE FUNCTION claim_staff_account(p_phone TEXT, p_passcode TEXT DEFAULT NULL)
RETURNS UUID AS $$
DECLARE
  v_staff_id UUID;
BEGIN
  SELECT id INTO v_staff_id
  FROM public.staff
  WHERE is_active = TRUE
    AND regexp_replace(phone, '\D', '', 'g') LIKE '%' || right(regexp_replace(p_phone, '\D', '', 'g'), 10)
    AND (passcode IS NULL OR passcode = '' OR passcode = p_passcode)
  LIMIT 1;

  IF v_staff_id IS NULL THEN
    RAISE EXCEPTION 'No active staff record matches these credentials';
  END IF;

  UPDATE public.staff
  SET user_id = auth.uid(), updated_at = NOW()
  WHERE id = v_staff_id;

  RETURN v_staff_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 6. RLS Policies for routes & staff-scoped deliveries
ALTER TABLE public.routes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Vendors can manage own routes" ON public.routes;
CREATE POLICY "Vendors can manage own routes" ON public.routes
  FOR ALL USING (vendor_id = get_vendor_id());

DROP POLICY IF EXISTS "Staff can view assigned routes" ON public.routes;
CREATE POLICY "Staff can view assigned routes" ON public.routes
  FOR SELECT USING (vendor_id = get_staff_vendor_id());

DROP POLICY IF EXISTS "Staff can manage assigned deliveries" ON public.deliveries;
CREATE POLICY "Staff can manage assigned deliveries" ON public.deliveries
  FOR ALL USING (
    vendor_id = get_staff_vendor_id()
    AND (staff_id IS NULL OR staff_id = get_staff_id())
  );
