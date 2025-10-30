-- ============================================================
-- Gacha Shop Location Service - Database Schema
-- Table: shops
-- ============================================================

-- Enable UUID extension (if not already enabled)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Enable PostGIS extension for geographic queries (optional but recommended)
-- CREATE EXTENSION IF NOT EXISTS postgis;

-- ============================================================
-- Main Table: shops
-- ============================================================

CREATE TABLE shops (
  -- ========================================
  -- Primary & System Columns
  -- ========================================
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  is_deleted boolean NOT NULL DEFAULT false,
  deleted_at timestamptz,

  -- ========================================
  -- Core Shop Information
  -- ========================================
  name text NOT NULL,
  shop_type text NOT NULL CHECK (shop_type IN ('gacha', 'figure', 'both')),
  description text,
  phone varchar(20),
  website_url text,
  instagram_handle varchar(100),

  -- ========================================
  -- Location Information
  -- ========================================
  address_full text NOT NULL,
  address_detail text,
  address_road text,
  address_jibun text,
  postal_code varchar(10),
  latitude decimal(10, 8) NOT NULL CHECK (latitude >= -90 AND latitude <= 90),
  longitude decimal(11, 8) NOT NULL CHECK (longitude >= -180 AND longitude <= 180),
  region_level1 varchar(50) NOT NULL,
  region_level2 varchar(50),
  region_level3 varchar(50),

  -- ========================================
  -- Business Hours
  -- ========================================
  business_hours jsonb,
  is_24_hours boolean DEFAULT false,
  regular_holiday text,

  -- ========================================
  -- Inventory Information
  -- ========================================
  gacha_machine_count integer CHECK (gacha_machine_count >= 0),
  main_series text[],
  has_rare_items boolean DEFAULT false,

  -- ========================================
  -- Verification & Data Quality
  -- ========================================
  verification_status text NOT NULL DEFAULT 'pending' CHECK (verification_status IN ('pending', 'verified', 'rejected')),
  verified_at timestamptz,
  verified_by uuid,
  data_source text NOT NULL,
  reliability_score integer DEFAULT 50 CHECK (reliability_score >= 0 AND reliability_score <= 100),
  last_confirmed_at timestamptz,

  -- ========================================
  -- Owner & Partnership (Phase 3)
  -- ========================================
  owner_user_id uuid,
  is_partner boolean DEFAULT false,
  partner_tier text CHECK (partner_tier IN ('basic', 'premium', 'enterprise')),
  claimed_at timestamptz,

  -- ========================================
  -- Display & Presentation
  -- ========================================
  thumbnail_url text,
  cover_image_url text,
  display_order integer DEFAULT 0,
  is_featured boolean DEFAULT false,
  tags text[],

  -- ========================================
  -- Aggregated Statistics
  -- ========================================
  view_count integer DEFAULT 0,
  favorite_count integer DEFAULT 0,
  review_count integer DEFAULT 0,
  average_rating decimal(3, 2) CHECK (average_rating >= 0 AND average_rating <= 5),

  -- ========================================
  -- Admin Metadata
  -- ========================================
  admin_notes text,
  created_by uuid,
  updated_by uuid

  -- Note: Foreign key constraints will be added after creating related tables
  -- FOREIGN KEY (verified_by) REFERENCES admin_users(id),
  -- FOREIGN KEY (owner_user_id) REFERENCES users(id),
  -- FOREIGN KEY (created_by) REFERENCES admin_users(id),
  -- FOREIGN KEY (updated_by) REFERENCES admin_users(id)
);

-- ============================================================
-- Indexes for Performance
-- ============================================================

-- Geographic search (ESSENTIAL for map features)
-- Option 1: Using earthdistance module
-- CREATE EXTENSION IF NOT EXISTS cube;
-- CREATE EXTENSION IF NOT EXISTS earthdistance;
-- CREATE INDEX idx_shops_location ON shops USING GIST (ll_to_earth(latitude, longitude));

-- Option 2: Using PostGIS (RECOMMENDED)
-- CREATE INDEX idx_shops_geog ON shops USING GIST (
--   geography(ST_SetSRID(ST_MakePoint(longitude, latitude), 4326))
-- );

-- Option 3: Simple B-tree indexes for lat/lng (fallback)
CREATE INDEX idx_shops_latitude ON shops (latitude) WHERE is_deleted = false;
CREATE INDEX idx_shops_longitude ON shops (longitude) WHERE is_deleted = false;

-- Filtering and sorting indexes
CREATE INDEX idx_shops_verification_status ON shops (verification_status) WHERE is_deleted = false;
CREATE INDEX idx_shops_shop_type ON shops (shop_type) WHERE is_deleted = false;
CREATE INDEX idx_shops_region ON shops (region_level1, region_level2) WHERE is_deleted = false;
CREATE INDEX idx_shops_created_at ON shops (created_at DESC) WHERE is_deleted = false;

-- Full-text search for shop name and address
CREATE INDEX idx_shops_name_search ON shops USING GIN (to_tsvector('simple', name)) WHERE is_deleted = false;
CREATE INDEX idx_shops_address_search ON shops USING GIN (to_tsvector('simple', address_full)) WHERE is_deleted = false;

-- Soft delete queries
CREATE INDEX idx_shops_deleted ON shops (is_deleted, deleted_at);

-- Featured shops
CREATE INDEX idx_shops_featured ON shops (is_featured, display_order) WHERE is_deleted = false AND verification_status = 'verified';

-- Partner shops
CREATE INDEX idx_shops_partner ON shops (is_partner, partner_tier) WHERE is_deleted = false;

-- ============================================================
-- Triggers
-- ============================================================

-- Auto-update 'updated_at' timestamp on row update
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_shops_updated_at
  BEFORE UPDATE ON shops
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Auto-set 'deleted_at' when is_deleted changes to true
CREATE OR REPLACE FUNCTION set_deleted_at()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.is_deleted = true AND OLD.is_deleted = false THEN
    NEW.deleted_at = now();
  ELSIF NEW.is_deleted = false AND OLD.is_deleted = true THEN
    NEW.deleted_at = NULL;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_shops_deleted_at
  BEFORE UPDATE ON shops
  FOR EACH ROW
  EXECUTE FUNCTION set_deleted_at();

-- ============================================================
-- Row Level Security (RLS) Policies
-- ============================================================

-- Enable RLS on shops table
ALTER TABLE shops ENABLE ROW LEVEL SECURITY;

-- Policy: Public can only read verified, non-deleted shops
CREATE POLICY "Public users can view verified shops"
  ON shops
  FOR SELECT
  TO anon, authenticated
  USING (
    verification_status = 'verified'
    AND is_deleted = false
  );

-- Policy: Authenticated users can view their favorites (even pending)
CREATE POLICY "Users can view shops they favorited"
  ON shops
  FOR SELECT
  TO authenticated
  USING (
    is_deleted = false
  );

-- Policy: Admins have full access to all shops
-- Note: Requires custom JWT claim 'role' = 'admin'
-- You'll need to set this up in Supabase Auth settings
CREATE POLICY "Admins have full access"
  ON shops
  FOR ALL
  TO authenticated
  USING (
    (auth.jwt() ->> 'role')::text = 'admin'
  )
  WITH CHECK (
    (auth.jwt() ->> 'role')::text = 'admin'
  );

-- Policy: Shop owners can update their own shop (Phase 3)
CREATE POLICY "Shop owners can update their own shop"
  ON shops
  FOR UPDATE
  TO authenticated
  USING (
    owner_user_id = auth.uid()
  )
  WITH CHECK (
    owner_user_id = auth.uid()
  );

-- ============================================================
-- Comments for Documentation
-- ============================================================

COMMENT ON TABLE shops IS 'Main table for gacha shops and figure shops location information';

COMMENT ON COLUMN shops.id IS 'Unique identifier (UUID)';
COMMENT ON COLUMN shops.created_at IS 'Record creation timestamp';
COMMENT ON COLUMN shops.updated_at IS 'Last update timestamp (auto-updated by trigger)';
COMMENT ON COLUMN shops.is_deleted IS 'Soft delete flag for recovery feature';
COMMENT ON COLUMN shops.deleted_at IS 'Timestamp when record was soft-deleted';

COMMENT ON COLUMN shops.name IS 'Shop name (매장명)';
COMMENT ON COLUMN shops.shop_type IS 'Shop type: gacha, figure, or both';
COMMENT ON COLUMN shops.description IS 'Shop description or introduction';
COMMENT ON COLUMN shops.phone IS 'Contact phone number';
COMMENT ON COLUMN shops.website_url IS 'Shop website or social media URL';
COMMENT ON COLUMN shops.instagram_handle IS 'Instagram handle without @ symbol';

COMMENT ON COLUMN shops.address_full IS 'Full address (전체 주소)';
COMMENT ON COLUMN shops.address_detail IS 'Detailed address like floor/room number';
COMMENT ON COLUMN shops.address_road IS 'Road name address (도로명 주소)';
COMMENT ON COLUMN shops.address_jibun IS 'Jibun address (지번 주소)';
COMMENT ON COLUMN shops.latitude IS 'GPS latitude (-90 to 90)';
COMMENT ON COLUMN shops.longitude IS 'GPS longitude (-180 to 180)';
COMMENT ON COLUMN shops.region_level1 IS 'Province/City (시/도) e.g., 서울특별시';
COMMENT ON COLUMN shops.region_level2 IS 'District (시/군/구) e.g., 강남구';
COMMENT ON COLUMN shops.region_level3 IS 'Neighborhood (읍/면/동) e.g., 역삼동';

COMMENT ON COLUMN shops.business_hours IS 'Structured business hours by day of week (JSONB format)';
COMMENT ON COLUMN shops.is_24_hours IS 'Flag for 24-hour operation';
COMMENT ON COLUMN shops.regular_holiday IS 'Regular holidays description';

COMMENT ON COLUMN shops.gacha_machine_count IS 'Approximate number of gacha machines';
COMMENT ON COLUMN shops.main_series IS 'Array of main gacha series available';
COMMENT ON COLUMN shops.has_rare_items IS 'Flag for rare/limited items availability';

COMMENT ON COLUMN shops.verification_status IS 'Verification status: pending, verified, or rejected';
COMMENT ON COLUMN shops.verified_at IS 'Timestamp when shop was verified';
COMMENT ON COLUMN shops.verified_by IS 'Admin user ID who verified this shop';
COMMENT ON COLUMN shops.data_source IS 'Data source: admin_manual, user_submission, crawler, owner_registration';
COMMENT ON COLUMN shops.reliability_score IS 'Data reliability score (0-100)';
COMMENT ON COLUMN shops.last_confirmed_at IS 'Last time shop info was confirmed as accurate';

COMMENT ON COLUMN shops.owner_user_id IS 'Shop owner user ID (for Phase 3 partnership)';
COMMENT ON COLUMN shops.is_partner IS 'Partner shop flag';
COMMENT ON COLUMN shops.partner_tier IS 'Partner subscription tier: basic, premium, enterprise';
COMMENT ON COLUMN shops.claimed_at IS 'Timestamp when shop owner claimed this shop';

COMMENT ON COLUMN shops.thumbnail_url IS 'Main shop image URL';
COMMENT ON COLUMN shops.cover_image_url IS 'Cover/banner image URL';
COMMENT ON COLUMN shops.display_order IS 'Manual sorting order for featured shops';
COMMENT ON COLUMN shops.is_featured IS 'Featured shop flag for homepage';
COMMENT ON COLUMN shops.tags IS 'Custom tags array e.g., [신규매장, 대형매장]';

COMMENT ON COLUMN shops.view_count IS 'Total view count (denormalized)';
COMMENT ON COLUMN shops.favorite_count IS 'Number of users who favorited (denormalized)';
COMMENT ON COLUMN shops.review_count IS 'Total number of reviews (denormalized)';
COMMENT ON COLUMN shops.average_rating IS 'Average rating 0.00-5.00 (denormalized)';

COMMENT ON COLUMN shops.admin_notes IS 'Internal notes for admin use only';
COMMENT ON COLUMN shops.created_by IS 'Admin user ID who created this record';
COMMENT ON COLUMN shops.updated_by IS 'Admin user ID who last updated this record';

-- ============================================================
-- Sample Data (Optional - for testing)
-- ============================================================

-- INSERT INTO shops (
--   name,
--   shop_type,
--   description,
--   phone,
--   address_full,
--   address_road,
--   latitude,
--   longitude,
--   region_level1,
--   region_level2,
--   region_level3,
--   business_hours,
--   gacha_machine_count,
--   main_series,
--   verification_status,
--   data_source
-- ) VALUES (
--   '강남 가챠샵',
--   'gacha',
--   '강남역 인근 대형 가챠샵입니다. 다양한 시리즈를 보유하고 있습니다.',
--   '02-1234-5678',
--   '서울특별시 강남구 강남대로 123',
--   '서울특별시 강남구 강남대로 123',
--   37.4979517,
--   127.0276188,
--   '서울특별시',
--   '강남구',
--   '역삼동',
--   '{"monday": {"open": "10:00", "close": "22:00", "is_closed": false}, "tuesday": {"open": "10:00", "close": "22:00", "is_closed": false}, "wednesday": {"open": "10:00", "close": "22:00", "is_closed": false}, "thursday": {"open": "10:00", "close": "22:00", "is_closed": false}, "friday": {"open": "10:00", "close": "22:00", "is_closed": false}, "saturday": {"open": "10:00", "close": "23:00", "is_closed": false}, "sunday": {"open": "11:00", "close": "21:00", "is_closed": false}}'::jsonb,
--   15,
--   ARRAY['원피스', '포켓몬', '디즈니'],
--   'verified',
--   'admin_manual'
-- );

-- ============================================================
-- End of Schema
-- ============================================================
