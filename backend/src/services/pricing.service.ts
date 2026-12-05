import type { Queryable } from '../db/database.js';
import { AppError } from '../utils/errors.js';
import { getPointRules, getShippingRules } from './settings.service.js';

export interface PricedLineItem {
  cartItemId?: string;
  productId: string;
  variantId: string;
  productNameId: string;
  productNameEn: string;
  variantLabel: string;
  unitPrice: number;
  quantity: number;
  lineTotal: number;
  rewardPointsEach: number;
  availableStock: number;
}

export interface VoucherEvaluation {
  code: string;
  discountAmount: number;
  titleId: string;
  titleEn: string;
}

export interface OrderPricingSummary {
  items: PricedLineItem[];
  subtotal: number;
  memberDiscount: number;
  voucherCode: string | null;
  voucherDiscount: number;
  pointsRedeemed: number;
  pointsDiscount: number;
  shippingCost: number;
  totalAmount: number;
  estimatedPointsEarned: number;
  tierCode: string;
  tierMultiplier: number;
}

export async function evaluateVoucher(
  db: Queryable,
  rawCode: string,
  subtotal: number,
  userTierSortOrder: number,
): Promise<VoucherEvaluation> {
  const code = rawCode.trim().toUpperCase();
  const res = await db.query<{
    id: string;
    code: string;
    title_id: string;
    title_en: string;
    discount_type: 'PERCENT' | 'FIXED';
    discount_value: number;
    max_discount: number | null;
    min_subtotal: number;
    min_tier_code: string | null;
    usage_limit: number | null;
    used_count: number;
    starts_at: string | null;
    expires_at: string | null;
    is_active: boolean;
  }>('SELECT * FROM vouchers WHERE UPPER(code) = $1', [code]);

  if (res.rows.length === 0 || !res.rows[0].is_active) {
    throw new AppError(400, 'INVALID_VOUCHER', 'Voucher code is invalid or inactive');
  }

  const v = res.rows[0];
  const now = Date.now();
  if (v.starts_at && new Date(v.starts_at).getTime() > now) {
    throw new AppError(400, 'VOUCHER_NOT_STARTED', 'Voucher is not active yet');
  }
  if (v.expires_at && new Date(v.expires_at).getTime() < now) {
    throw new AppError(400, 'VOUCHER_EXPIRED', 'Voucher has expired');
  }
  if (v.usage_limit !== null && v.used_count >= v.usage_limit) {
    throw new AppError(400, 'VOUCHER_LIMIT_REACHED', 'Voucher usage limit reached');
  }
  if (subtotal < v.min_subtotal) {
    throw new AppError(
      400,
      'VOUCHER_MIN_SUBTOTAL',
      `Minimum subtotal of Rp ${v.min_subtotal} is required for this voucher`,
    );
  }

  if (v.min_tier_code) {
    const tierRes = await db.query<{ sort_order: number }>(
      'SELECT sort_order FROM membership_tiers WHERE code = $1',
      [v.min_tier_code],
    );
    const requiredSort = tierRes.rows[0]?.sort_order ?? 1;
    if (userTierSortOrder < requiredSort) {
      throw new AppError(
        403,
        'VOUCHER_TIER_REQUIRED',
        `Voucher requires ${v.min_tier_code} membership or higher`,
      );
    }
  }

  let discount =
    v.discount_type === 'PERCENT'
      ? Math.round((subtotal * v.discount_value) / 100)
      : v.discount_value;

  if (v.max_discount !== null) {
    discount = Math.min(discount, v.max_discount);
  }
  discount = Math.min(discount, subtotal);

  return {
    code: v.code,
    discountAmount: discount,
    titleId: v.title_id,
    titleEn: v.title_en,
  };
}

export async function calculateServerPricing(
  db: Queryable,
  params: {
    userId: string;
    items: PricedLineItem[];
    voucherCode?: string | null;
    useRewardPoints: boolean;
    courierCode: 'gosend' | 'grabexpress';
    strictVoucher?: boolean;
  },
): Promise<OrderPricingSummary> {
  const { userId, items, useRewardPoints, courierCode } = params;
  const subtotal = items.reduce((sum, item) => sum + item.lineTotal, 0);

  if (subtotal <= 0) {
    return {
      items,
      subtotal: 0,
      memberDiscount: 0,
      voucherCode: null,
      voucherDiscount: 0,
      pointsRedeemed: 0,
      pointsDiscount: 0,
      shippingCost: 0,
      totalAmount: 0,
      estimatedPointsEarned: 0,
      tierCode: 'REGULAR',
      tierMultiplier: 1,
    };
  }

  // Load membership tier dynamically from DB
  const memRes = await db.query<{
    code: string;
    discount_percent: number;
    point_multiplier: number;
    free_shipping: boolean;
    sort_order: number;
  }>(
    `SELECT mt.code, mt.discount_percent, mt.point_multiplier, mt.free_shipping, mt.sort_order
     FROM memberships m
     JOIN membership_tiers mt ON mt.id = m.tier_id
     WHERE m.user_id = $1`,
    [userId],
  );

  const tier = memRes.rows[0] ?? {
    code: 'REGULAR',
    discount_percent: 0,
    point_multiplier: 1.0,
    free_shipping: false,
    sort_order: 1,
  };

  const memberDiscount = Math.round((subtotal * tier.discount_percent) / 100);

  // Voucher evaluation
  let appliedVoucherCode: string | null = null;
  let voucherDiscount = 0;
  if (params.voucherCode && params.voucherCode.trim() !== '') {
    try {
      const evaluated = await evaluateVoucher(
        db,
        params.voucherCode,
        subtotal,
        tier.sort_order,
      );
      appliedVoucherCode = evaluated.code;
      voucherDiscount = evaluated.discountAmount;
    } catch (err) {
      if (params.strictVoucher) throw err;
    }
  }

  const afterDiscounts = Math.max(0, subtotal - memberDiscount - voucherDiscount);

  // Loyalty point redemption (strictly server-calculated)
  const pointRules = await getPointRules(db);
  let pointsRedeemed = 0;
  let pointsDiscount = 0;

  if (useRewardPoints && pointRules.allowPointRedemption && afterDiscounts > 0) {
    const lpRes = await db.query<{ balance: number }>(
      'SELECT balance FROM loyalty_points WHERE user_id = $1',
      [userId],
    );
    const availableBalance = lpRes.rows[0]?.balance ?? 0;
    const maxDiscountByPercent = Math.floor(
      (subtotal * pointRules.maxRedeemPercentOfSubtotal) / 100,
    );
    const maxRedeemableIdr = Math.min(afterDiscounts, maxDiscountByPercent);
    const maxPointsByIdr = Math.floor(
      maxRedeemableIdr / pointRules.pointRedeemValueIdr,
    );
    pointsRedeemed = Math.min(availableBalance, maxPointsByIdr);
    pointsDiscount = pointsRedeemed * pointRules.pointRedeemValueIdr;
  }

  // Shipping fee
  const shippingRules = await getShippingRules(db);
  const baseShipping =
    courierCode === 'grabexpress'
      ? shippingRules.grabExpressBaseFee
      : shippingRules.gosendBaseFee;
  const qualifiesFreeShipping =
    tier.free_shipping || subtotal >= shippingRules.freeShippingMinSubtotal;
  const shippingCost = qualifiesFreeShipping ? 0 : baseShipping;

  const totalAmount = Math.max(0, afterDiscounts - pointsDiscount + shippingCost);

  // Points earned estimate based on product reward points + tier multiplier
  const baseProductPoints = items.reduce(
    (sum, item) => sum + item.rewardPointsEach * item.quantity,
    0,
  );
  const spendBonusPoints = Math.floor(
    (afterDiscounts - pointsDiscount) / pointRules.idrPerPointEarned,
  );
  const rawEarned = Math.max(baseProductPoints, spendBonusPoints);
  const estimatedPointsEarned = Math.round(rawEarned * tier.point_multiplier);

  return {
    items,
    subtotal,
    memberDiscount,
    voucherCode: appliedVoucherCode,
    voucherDiscount,
    pointsRedeemed,
    pointsDiscount,
    shippingCost,
    totalAmount,
    estimatedPointsEarned,
    tierCode: tier.code,
    tierMultiplier: tier.point_multiplier,
  };
}
