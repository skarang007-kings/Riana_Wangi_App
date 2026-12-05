export interface ReportSummary {
  totalSales: number;
  totalTransactions: number;
  totalCustomers: number;
  pointsRedeemed: number;
  topProducts: Array<{
    productId: string;
    nameId: string;
    unitsSold: number;
    revenue: number;
  }>;
  membershipBreakdown: Array<{
    tier: string;
    count: number;
  }>;
}

export interface AdminCategory {
  id: string;
  nameId: string;
  nameEn: string;
  groupId: string;
  groupEn: string;
  productCount: number;
}

export interface AdminProduct {
  id: string;
  categoryId: string;
  nameId: string;
  nameEn: string;
  price: number;
  stock: number;
  isBestSeller: boolean;
  isNewArrival: boolean;
  variants: Array<{
    id: string;
    sku: string;
    label: string;
    price: number;
    stock: number;
  }>;
}

export interface AdminOrder {
  id: string;
  order_number: string;
  customer_name: string;
  customer_email: string;
  status: string;
  total_amount: number;
  courier_code: string;
  created_at: string;
}

export interface AdminDelivery {
  id: string;
  order_id: string;
  order_number: string;
  order_status: string;
  provider: string;
  service_name: string;
  tracking_number: string | null;
  status: string;
  is_mock: boolean;
}

export interface AdminCustomer {
  id: string;
  name: string;
  email: string;
  phone: string | null;
  membership_code: string | null;
  membership_tier: string | null;
  lifetime_points: number | null;
  lifetime_spend: number | null;
  current_points: number | null;
}

export interface MembershipTierRow {
  id: string;
  code: string;
  name_id: string;
  name_en: string;
  min_lifetime_points: number;
  min_lifetime_spend: number;
  discount_percent: number;
  point_multiplier: number;
  free_shipping: boolean;
}

export interface PointRules {
  idrPerPointEarned: number;
  pointRedeemValueIdr: number;
  maxRedeemPercentOfSubtotal: number;
  pointExpiryDays: number;
  allowPointRedemption: boolean;
}

export interface VoucherRow {
  id: string;
  code: string;
  title_id: string;
  title_en: string;
  discount_type: 'PERCENT' | 'FIXED';
  discount_value: number;
  min_subtotal: number;
  used_count: number;
  is_active: boolean;
}

export interface AuditLogRow {
  id: string;
  action: string;
  entity_type: string;
  entity_id: string | null;
  metadata_json: string;
  created_at: string;
}

export interface AdminReviewMedia {
  type: 'image' | 'video';
  url: string;
  durationSeconds?: number;
  mimeType?: string;
}

export interface AdminReviewRow {
  id: string;
  productId: string;
  productNameId: string;
  productNameEn: string;
  userId: string;
  authorName: string;
  authorEmail: string;
  verifiedPurchase: boolean;
  rating: number;
  comment: string;
  media: AdminReviewMedia[];
  createdAt: string;
}
