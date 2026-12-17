-- ============================================================
-- Phase 4 Schema Updates: Geospatial Shop Location & Delivery Areas
-- Run this in Supabase Dashboard → SQL Editor
-- ============================================================

-- 1. Enable PostGIS for geographic queries & spatial indexing
CREATE EXTENSION IF NOT EXISTS postgis;

-- 2. Extend public.vendors with shop coordinates, radius, city & pincode
--    (Preserves existing route_area column for backwards compatibility)
ALTER TABLE public.vendors
  ADD COLUMN IF NOT EXISTS latitude DECIMAL(10, 8),
  ADD COLUMN IF NOT EXISTS longitude DECIMAL(11, 8),
  ADD COLUMN IF NOT EXISTS delivery_radius_km INTEGER DEFAULT 5,
  ADD COLUMN IF NOT EXISTS city VARCHAR(120),
  ADD COLUMN IF NOT EXISTS pincode VARCHAR(20),
  ADD COLUMN IF NOT EXISTS shop_location GEOGRAPHY(POINT, 4326);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'vendors_latitude_range'
  ) THEN
    ALTER TABLE public.vendors
      ADD CONSTRAINT vendors_latitude_range
      CHECK (latitude IS NULL OR (latitude >= -90 AND latitude <= 90));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'vendors_longitude_range'
  ) THEN
    ALTER TABLE public.vendors
      ADD CONSTRAINT vendors_longitude_range
      CHECK (longitude IS NULL OR (longitude >= -180 AND longitude <= 180));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'vendors_delivery_radius_range'
  ) THEN
    ALTER TABLE public.vendors
      ADD CONSTRAINT vendors_delivery_radius_range
      CHECK (delivery_radius_km IS NULL OR (delivery_radius_km >= 1 AND delivery_radius_km <= 5));
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_vendors_shop_location
  ON public.vendors USING GIST (shop_location);

-- Keep shop_location synced with latitude / longitude
CREATE OR REPLACE FUNCTION public.sync_vendor_shop_location()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.latitude IS NOT NULL AND NEW.longitude IS NOT NULL THEN
    NEW.shop_location := ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326)::geography;
  ELSE
    NEW.shop_location := NULL;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_vendors_sync_location ON public.vendors;
CREATE TRIGGER trg_vendors_sync_location
  BEFORE INSERT OR UPDATE OF latitude, longitude ON public.vendors
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_vendor_shop_location();

-- 3. Localities table with stable geographic identifiers & PostGIS point
CREATE TABLE IF NOT EXISTS public.localities (
  id TEXT PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  place_type VARCHAR(50) NOT NULL DEFAULT 'neighbourhood',
  city VARCHAR(120),
  state VARCHAR(120),
  pincode VARCHAR(20),
  latitude DECIMAL(10, 8) NOT NULL CHECK (latitude >= -90 AND latitude <= 90),
  longitude DECIMAL(11, 8) NOT NULL CHECK (longitude >= -180 AND longitude <= 180),
  location GEOGRAPHY(POINT, 4326),
  source VARCHAR(40) NOT NULL DEFAULT 'osm_overpass',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_localities_location
  ON public.localities USING GIST (location);

CREATE INDEX IF NOT EXISTS idx_localities_name
  ON public.localities (LOWER(name));

CREATE OR REPLACE FUNCTION public.sync_locality_geography()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.location := ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326)::geography;
  NEW.updated_at := NOW();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_localities_sync_geography ON public.localities;
CREATE TRIGGER trg_localities_sync_geography
  BEFORE INSERT OR UPDATE OF latitude, longitude ON public.localities
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_locality_geography();

-- 4. Vendor Delivery Areas junction table
CREATE TABLE IF NOT EXISTS public.vendor_delivery_areas (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  vendor_id UUID NOT NULL REFERENCES public.vendors(id) ON DELETE CASCADE,
  locality_id TEXT NOT NULL REFERENCES public.localities(id) ON DELETE CASCADE,
  locality_name VARCHAR(255) NOT NULL,
  distance_km DECIMAL(6, 3),
  is_primary BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  CONSTRAINT vendor_delivery_areas_unique UNIQUE (vendor_id, locality_id)
);

CREATE INDEX IF NOT EXISTS idx_vendor_delivery_areas_vendor
  ON public.vendor_delivery_areas (vendor_id);

-- Server-side trigger: compute/enforce straight-line distance & radius check
CREATE OR REPLACE FUNCTION public.validate_vendor_delivery_area()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_loc GEOGRAPHY;
  v_radius_km INTEGER;
  l_loc GEOGRAPHY;
  computed_km DOUBLE PRECISION;
BEGIN
  SELECT shop_location, COALESCE(delivery_radius_km, 5)
    INTO v_loc, v_radius_km
    FROM public.vendors
   WHERE id = NEW.vendor_id;

  SELECT location
    INTO l_loc
    FROM public.localities
   WHERE id = NEW.locality_id;

  IF v_loc IS NOT NULL AND l_loc IS NOT NULL THEN
    computed_km := ST_Distance(v_loc, l_loc) / 1000.0;
    IF computed_km > (v_radius_km + 0.05) THEN
      RAISE EXCEPTION 'Locality % is %.2f km away, outside % km delivery radius',
        NEW.locality_name, computed_km, v_radius_km;
    END IF;
    NEW.distance_km := ROUND(computed_km::numeric, 3);
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_vendor_delivery_area ON public.vendor_delivery_areas;
CREATE TRIGGER trg_validate_vendor_delivery_area
  BEFORE INSERT OR UPDATE ON public.vendor_delivery_areas
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_vendor_delivery_area();

-- 5. Row Level Security (RLS)
ALTER TABLE public.localities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vendor_delivery_areas ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can read localities" ON public.localities;
CREATE POLICY "Authenticated users can read localities"
  ON public.localities FOR SELECT
  USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can upsert discovered localities" ON public.localities;
CREATE POLICY "Authenticated users can upsert discovered localities"
  ON public.localities FOR INSERT
  WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can update discovered localities" ON public.localities;
CREATE POLICY "Authenticated users can update discovered localities"
  ON public.localities FOR UPDATE
  USING (auth.role() = 'authenticated')
  WITH CHECK (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Authenticated users can read vendor delivery areas" ON public.vendor_delivery_areas;
CREATE POLICY "Authenticated users can read vendor delivery areas"
  ON public.vendor_delivery_areas FOR SELECT
  USING (auth.role() = 'authenticated');

DROP POLICY IF EXISTS "Managers can manage own vendor delivery areas" ON public.vendor_delivery_areas;
CREATE POLICY "Managers can manage own vendor delivery areas"
  ON public.vendor_delivery_areas FOR ALL
  USING (vendor_id = get_vendor_id())
  WITH CHECK (vendor_id = get_vendor_id());

-- 6. PostGIS RPC for nearby locality discovery (supports future dataset migration)
CREATE OR REPLACE FUNCTION public.get_nearby_localities(
  p_lat DOUBLE PRECISION,
  p_lng DOUBLE PRECISION,
  p_radius_meters INTEGER DEFAULT 5000
)
RETURNS TABLE (
  id TEXT,
  name VARCHAR,
  place_type VARCHAR,
  city VARCHAR,
  state VARCHAR,
  pincode VARCHAR,
  latitude DECIMAL,
  longitude DECIMAL,
  distance_meters DOUBLE PRECISION
)
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT
    l.id,
    l.name,
    l.place_type,
    l.city,
    l.state,
    l.pincode,
    l.latitude,
    l.longitude,
    ST_Distance(
      l.location,
      ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography
    ) AS distance_meters
  FROM public.localities l
  WHERE l.location IS NOT NULL
    AND ST_DWithin(
      l.location,
      ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography,
      LEAST(GREATEST(p_radius_meters, 100), 5000)
    )
  ORDER BY distance_meters ASC;
$$;
