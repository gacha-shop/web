# Database Schema Design - Gacha Shop Table

## Table: `shops`

### Table Overview
This is the main table for storing gacha shop and figure shop information. It supports both Phase 1 (basic location service) and future phases (user reviews, inventory management, partnerships).

---

## Column Specifications

### Primary & System Columns

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `id` | `uuid` | PRIMARY KEY, DEFAULT `uuid_generate_v4()` | **ESSENTIAL** | Unique identifier for each shop |
| `created_at` | `timestamptz` | NOT NULL, DEFAULT `now()` | **ESSENTIAL** | Record creation timestamp |
| `updated_at` | `timestamptz` | NOT NULL, DEFAULT `now()` | **ESSENTIAL** | Last update timestamp (auto-update with trigger) |
| `is_deleted` | `boolean` | NOT NULL, DEFAULT `false` | **ESSENTIAL** | Soft delete flag (for admin recovery feature) |
| `deleted_at` | `timestamptz` | NULL | **RECOMMENDED** | Timestamp when shop was soft-deleted |

---

### Core Shop Information

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `name` | `text` | NOT NULL | **ESSENTIAL** | Shop name (매장명) |
| `shop_type` | `text` | NOT NULL, CHECK IN ('gacha', 'figure', 'both') | **ESSENTIAL** | Shop type: gacha shop, figure shop, or both |
| `description` | `text` | NULL | **RECOMMENDED** | Shop description or introduction (매장 소개) |
| `phone` | `varchar(20)` | NULL | **RECOMMENDED** | Contact phone number (연락처) |
| `website_url` | `text` | NULL | OPTIONAL | Shop website or social media URL |
| `instagram_handle` | `varchar(100)` | NULL | OPTIONAL | Instagram handle (without @) |

---

### Location Information

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `address_full` | `text` | NOT NULL | **ESSENTIAL** | Full address (전체 주소) |
| `address_detail` | `text` | NULL | **RECOMMENDED** | Detailed address like floor/room number (상세 주소) |
| `address_road` | `text` | NULL | **RECOMMENDED** | Road name address (도로명 주소) |
| `address_jibun` | `text` | NULL | OPTIONAL | Jibun address (지번 주소) |
| `postal_code` | `varchar(10)` | NULL | OPTIONAL | Postal code (우편번호) |
| `latitude` | `decimal(10, 8)` | NOT NULL | **ESSENTIAL** | GPS latitude (위도) - Range: -90 to 90 |
| `longitude` | `decimal(11, 8)` | NOT NULL | **ESSENTIAL** | GPS longitude (경도) - Range: -180 to 180 |
| `region_level1` | `varchar(50)` | NOT NULL | **ESSENTIAL** | Province/City (시/도) e.g., "서울특별시" |
| `region_level2` | `varchar(50)` | NULL | **RECOMMENDED** | District (시/군/구) e.g., "강남구" |
| `region_level3` | `varchar(50)` | NULL | OPTIONAL | Neighborhood (읍/면/동) e.g., "역삼동" |

**Note on Location**: `latitude` and `longitude` are essential for map display. Region fields enable efficient filtering in admin panel and user app.

---

### Business Hours

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `business_hours` | `jsonb` | NULL | **RECOMMENDED** | Structured business hours by day of week |
| `is_24_hours` | `boolean` | DEFAULT `false` | OPTIONAL | Flag for 24-hour operation |
| `regular_holiday` | `text` | NULL | OPTIONAL | Regular holidays (정기 휴무) e.g., "매주 월요일" |

**Business Hours JSON Structure**:
```json
{
  "monday": { "open": "10:00", "close": "22:00", "is_closed": false },
  "tuesday": { "open": "10:00", "close": "22:00", "is_closed": false },
  "wednesday": { "open": "10:00", "close": "22:00", "is_closed": false },
  "thursday": { "open": "10:00", "close": "22:00", "is_closed": false },
  "friday": { "open": "10:00", "close": "22:00", "is_closed": false },
  "saturday": { "open": "10:00", "close": "23:00", "is_closed": false },
  "sunday": { "open": "11:00", "close": "21:00", "is_closed": false }
}
```

---

### Inventory Information

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `gacha_machine_count` | `integer` | NULL, CHECK >= 0 | **RECOMMENDED** | Approximate number of gacha machines (가챠 머신 수) |
| `main_series` | `text[]` | NULL | **RECOMMENDED** | Array of main gacha series available (주요 시리즈) |
| `has_rare_items` | `boolean` | DEFAULT `false` | OPTIONAL | Flag for rare/limited items availability |

**Example**: `main_series` = `['원피스', '포켓몬', '디즈니', '스파이패밀리']`

---

### Verification & Data Quality

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `verification_status` | `text` | NOT NULL, CHECK IN ('pending', 'verified', 'rejected'), DEFAULT 'pending' | **ESSENTIAL** | Verification status for admin approval (검증 상태) |
| `verified_at` | `timestamptz` | NULL | **RECOMMENDED** | Timestamp when shop was verified |
| `verified_by` | `uuid` | NULL, FOREIGN KEY → `admin_users.id` | **RECOMMENDED** | Admin user who verified this shop |
| `data_source` | `text` | NULL | **ESSENTIAL** | Data source: 'admin_manual', 'user_submission', 'crawler', 'owner_registration' |
| `reliability_score` | `integer` | CHECK 0-100, DEFAULT 50 | OPTIONAL | Data reliability score (0-100) |
| `last_confirmed_at` | `timestamptz` | NULL | OPTIONAL | Last time shop info was confirmed as accurate |

**Priority Note**: Verification fields are essential for Phase 1 admin data quality management workflow.

---

### Owner & Partnership (Phase 3 Preparation)

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `owner_user_id` | `uuid` | NULL, FOREIGN KEY → `users.id` | OPTIONAL | Shop owner's user account (Phase 3 partnership feature) |
| `is_partner` | `boolean` | DEFAULT `false` | OPTIONAL | Partner shop flag (for premium features) |
| `partner_tier` | `text` | NULL, CHECK IN ('basic', 'premium', 'enterprise') | OPTIONAL | Partner subscription tier |
| `claimed_at` | `timestamptz` | NULL | OPTIONAL | When shop owner claimed this shop |

---

### Display & Presentation

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `thumbnail_url` | `text` | NULL | **RECOMMENDED** | Main shop image URL (Phase 2: image upload) |
| `cover_image_url` | `text` | NULL | OPTIONAL | Cover/banner image URL |
| `display_order` | `integer` | DEFAULT 0 | OPTIONAL | Manual sorting order for featured shops |
| `is_featured` | `boolean` | DEFAULT `false` | OPTIONAL | Featured shop flag (for homepage highlight) |
| `tags` | `text[]` | NULL | OPTIONAL | Custom tags array e.g., ['신규매장', '대형매장', '희귀템보유'] |

---

### Aggregated Statistics (Denormalized for Performance)

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `view_count` | `integer` | DEFAULT 0 | OPTIONAL | Total view count |
| `favorite_count` | `integer` | DEFAULT 0 | OPTIONAL | Number of users who favorited this shop |
| `review_count` | `integer` | DEFAULT 0 | OPTIONAL | Total number of reviews |
| `average_rating` | `decimal(3,2)` | NULL, CHECK 0-5 | OPTIONAL | Average rating (0.00 - 5.00) |

**Note**: These are cached/denormalized values updated by triggers or batch jobs for performance.

---

### Admin Metadata

| Column Name | Type | Constraints | Priority | Description |
|-------------|------|-------------|----------|-------------|
| `admin_notes` | `text` | NULL | **RECOMMENDED** | Internal notes for admin use only (not shown to public) |
| `created_by` | `uuid` | NULL, FOREIGN KEY → `admin_users.id` | **RECOMMENDED** | Admin user who created this record |
| `updated_by` | `uuid` | NULL, FOREIGN KEY → `admin_users.id` | **RECOMMENDED** | Admin user who last updated this record |

---

## Indexes

Essential indexes for performance:

```sql
-- Geographic search (most important for map features)
CREATE INDEX idx_shops_location ON shops USING GIST (ll_to_earth(latitude, longitude));

-- Or use PostGIS if available:
-- CREATE INDEX idx_shops_geog ON shops USING GIST (geography(ST_SetSRID(ST_MakePoint(longitude, latitude), 4326)));

-- Filtering and sorting
CREATE INDEX idx_shops_verification_status ON shops (verification_status) WHERE is_deleted = false;
CREATE INDEX idx_shops_shop_type ON shops (shop_type) WHERE is_deleted = false;
CREATE INDEX idx_shops_region ON shops (region_level1, region_level2) WHERE is_deleted = false;
CREATE INDEX idx_shops_created_at ON shops (created_at DESC) WHERE is_deleted = false;

-- Full-text search for shop name
CREATE INDEX idx_shops_name_search ON shops USING GIN (to_tsvector('korean', name)) WHERE is_deleted = false;

-- Soft delete queries
CREATE INDEX idx_shops_deleted ON shops (is_deleted, deleted_at);
```

---

## Row Level Security (RLS) Policies

```sql
-- Enable RLS
ALTER TABLE shops ENABLE ROW LEVEL SECURITY;

-- Public can only view verified, non-deleted shops
CREATE POLICY "Public read verified shops"
  ON shops FOR SELECT
  TO public
  USING (verification_status = 'verified' AND is_deleted = false);

-- Admins can do everything
CREATE POLICY "Admins full access"
  ON shops FOR ALL
  TO authenticated
  USING (auth.jwt() ->> 'role' = 'admin')
  WITH CHECK (auth.jwt() ->> 'role' = 'admin');

-- Shop owners can update their own shop (Phase 3)
CREATE POLICY "Owners update own shop"
  ON shops FOR UPDATE
  TO authenticated
  USING (owner_user_id = auth.uid())
  WITH CHECK (owner_user_id = auth.uid());
```

---

## Triggers

### Auto-update `updated_at` timestamp

```sql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_shops_updated_at
  BEFORE UPDATE ON shops
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();
```

---

## Priority Summary

### Phase 1 MVP (Must Have - ESSENTIAL)
- `id`, `created_at`, `updated_at`, `is_deleted`
- `name`, `shop_type`
- `address_full`, `latitude`, `longitude`, `region_level1`
- `verification_status`, `data_source`

### Phase 1 Enhanced (Strongly Recommended)
- `deleted_at`, `description`, `phone`
- `address_detail`, `address_road`, `region_level2`
- `business_hours`, `gacha_machine_count`, `main_series`
- `verified_at`, `verified_by`, `created_by`, `updated_by`
- `thumbnail_url`, `admin_notes`

### Phase 2 Preparation (Optional but Useful)
- `website_url`, `instagram_handle`
- `region_level3`, `postal_code`, `address_jibun`
- `is_24_hours`, `regular_holiday`
- `has_rare_items`, `reliability_score`, `last_confirmed_at`
- `cover_image_url`, `display_order`, `is_featured`, `tags`

### Phase 3 Preparation (Future Features)
- `owner_user_id`, `is_partner`, `partner_tier`, `claimed_at`
- `view_count`, `favorite_count`, `review_count`, `average_rating`

---

## Related Tables (for Future Phases)

These tables will reference the `shops` table:

### `shop_images` (Phase 2)
- `id`, `shop_id`, `image_url`, `caption`, `display_order`, `uploaded_by`, `created_at`

### `shop_reviews` (Phase 2)
- `id`, `shop_id`, `user_id`, `rating`, `content`, `images`, `created_at`

### `shop_products` (Phase 3)
- `id`, `shop_id`, `product_name`, `series_name`, `price`, `stock_status`, `updated_at`

### `shop_reports` (Phase 2)
- `id`, `shop_id`, `reporter_user_id`, `report_type`, `content`, `status`, `created_at`

### `user_favorites` (Phase 2)
- `user_id`, `shop_id`, `created_at`

---

## Validation Rules

### Client & Server-Side Validation

- **name**: Required, max 100 characters
- **shop_type**: Must be one of: 'gacha', 'figure', 'both'
- **latitude**: Required, range -90 to 90, precision 8 decimals
- **longitude**: Required, range -180 to 180, precision 8 decimals
- **phone**: Optional, format validation (Korean phone numbers)
- **verification_status**: Must be 'pending', 'verified', or 'rejected'
- **gacha_machine_count**: Optional, must be >= 0
- **average_rating**: Optional, range 0.00 to 5.00

---

## Migration Notes

When creating the table in Supabase:

1. **Start with ESSENTIAL columns** for Phase 1 MVP
2. **Add RECOMMENDED columns** for better admin UX
3. **Add OPTIONAL columns** as needed during development
4. Use Supabase migrations to track schema changes
5. Always test on staging environment before production

## Example SQL Create Statement (Essential + Recommended Columns)

```sql
CREATE TABLE shops (
  -- Primary & System
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  is_deleted boolean NOT NULL DEFAULT false,
  deleted_at timestamptz,

  -- Core Information
  name text NOT NULL,
  shop_type text NOT NULL CHECK (shop_type IN ('gacha', 'figure', 'both')),
  description text,
  phone varchar(20),

  -- Location
  address_full text NOT NULL,
  address_detail text,
  address_road text,
  latitude decimal(10, 8) NOT NULL,
  longitude decimal(11, 8) NOT NULL,
  region_level1 varchar(50) NOT NULL,
  region_level2 varchar(50),

  -- Business Hours
  business_hours jsonb,

  -- Inventory
  gacha_machine_count integer CHECK (gacha_machine_count >= 0),
  main_series text[],

  -- Verification
  verification_status text NOT NULL DEFAULT 'pending' CHECK (verification_status IN ('pending', 'verified', 'rejected')),
  verified_at timestamptz,
  verified_by uuid REFERENCES admin_users(id),
  data_source text NOT NULL,

  -- Display
  thumbnail_url text,

  -- Admin Metadata
  admin_notes text,
  created_by uuid REFERENCES admin_users(id),
  updated_by uuid REFERENCES admin_users(id)
);
```
