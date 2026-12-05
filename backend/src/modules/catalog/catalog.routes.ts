import { Router } from 'express';
import { z } from 'zod';
import type { Database } from '../../db/database.js';
import { validateQuery } from '../../middleware/validate.js';
import { AppError, asyncHandler } from '../../utils/errors.js';

const productQuerySchema = z.object({
  q: z.string().trim().max(120).optional(),
  categoryId: z.string().trim().max(64).optional(),
  minPrice: z.coerce.number().int().min(0).optional(),
  maxPrice: z.coerce.number().int().min(0).optional(),
  sort: z.enum(['popular', 'price_asc', 'price_desc', 'rating']).optional(),
  bestSeller: z.enum(['true', 'false']).optional(),
  newArrival: z.enum(['true', 'false']).optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(50).default(20),
});

export function createCatalogRouter(db: Database): Router {
  const router = Router();

  router.get(
    '/categories',
    asyncHandler(async (_req, res) => {
      const catsRes = await db.query<{
        id: string;
        name_id: string;
        name_en: string;
        group_id: string;
        group_en: string;
        image_url: string;
        sort_order: number;
      }>(
        `SELECT id, name_id, name_en, group_id, group_en, image_url, sort_order
         FROM product_categories
         WHERE is_active = TRUE
         ORDER BY sort_order ASC`,
      );

      const countsRes = await db.query<{ category_id: string; cnt: string }>(
        `SELECT category_id, COUNT(*) AS cnt
         FROM products
         WHERE is_active = TRUE
         GROUP BY category_id`,
      );
      const countMap = new Map(
        countsRes.rows.map((r) => [r.category_id, Number(r.cnt)]),
      );

      res.json({
        categories: catsRes.rows.map((c) => ({
          id: c.id,
          nameId: c.name_id,
          nameEn: c.name_en,
          groupId: c.group_id,
          groupEn: c.group_en,
          imageUrl: c.image_url,
          productCount: countMap.get(c.id) ?? 0,
        })),
      });
    }),
  );

  router.get(
    '/products',
    validateQuery(productQuerySchema),
    asyncHandler(async (req, res) => {
      const q = req.query as unknown as z.infer<typeof productQuerySchema>;
      const conditions: string[] = ['is_active = TRUE'];
      const params: unknown[] = [];

      if (q.categoryId && q.categoryId !== 'all') {
        params.push(q.categoryId);
        conditions.push(`category_id = $${params.length}`);
      }
      if (q.q && q.q.length > 0) {
        params.push(`%${q.q.toLowerCase()}%`);
        const pIdx = params.length;
        conditions.push(
          `(LOWER(name_id) LIKE $${pIdx} OR LOWER(name_en) LIKE $${pIdx} OR LOWER(subtitle_id) LIKE $${pIdx} OR LOWER(subtitle_en) LIKE $${pIdx})`,
        );
      }
      if (q.minPrice !== undefined) {
        params.push(q.minPrice);
        conditions.push(`price >= $${params.length}`);
      }
      if (q.maxPrice !== undefined) {
        params.push(q.maxPrice);
        conditions.push(`price <= $${params.length}`);
      }
      if (q.bestSeller === 'true') {
        conditions.push('is_best_seller = TRUE');
      }
      if (q.newArrival === 'true') {
        conditions.push('is_new_arrival = TRUE');
      }

      const whereClause = conditions.join(' AND ');
      let orderBy = 'is_popular DESC, review_count DESC';
      switch (q.sort) {
        case 'price_asc':
          orderBy = 'price ASC';
          break;
        case 'price_desc':
          orderBy = 'price DESC';
          break;
        case 'rating':
          orderBy = 'rating DESC, review_count DESC';
          break;
      }

      const countRes = await db.query<{ cnt: string }>(
        `SELECT COUNT(*) AS cnt FROM products WHERE ${whereClause}`,
        params,
      );
      const total = Number(countRes.rows[0]?.cnt ?? 0);

      const offset = (q.page - 1) * q.limit;
      const listParams = [...params, q.limit, offset];
      const productsRes = await db.query<{
        id: string;
        category_id: string;
        name_id: string;
        name_en: string;
        subtitle_id: string;
        subtitle_en: string;
        description_id: string;
        description_en: string;
        price: number;
        original_price: number | null;
        rating: number;
        review_count: number;
        is_best_seller: boolean;
        is_new_arrival: boolean;
        is_popular: boolean;
        is_recommended: boolean;
        reward_points: number;
      }>(
        `SELECT * FROM products
         WHERE ${whereClause}
         ORDER BY ${orderBy}
         LIMIT $${listParams.length - 1} OFFSET $${listParams.length}`,
        listParams,
      );

      const hydrated = await hydrateProducts(db, productsRes.rows);
      res.json({
        page: q.page,
        limit: q.limit,
        total,
        totalPages: Math.max(1, Math.ceil(total / q.limit)),
        products: hydrated,
      });
    }),
  );

  router.get(
    '/products/:id',
    asyncHandler(async (req, res) => {
      const prodRes = await db.query<{
        id: string;
        category_id: string;
        name_id: string;
        name_en: string;
        subtitle_id: string;
        subtitle_en: string;
        description_id: string;
        description_en: string;
        price: number;
        original_price: number | null;
        rating: number;
        review_count: number;
        is_best_seller: boolean;
        is_new_arrival: boolean;
        is_popular: boolean;
        is_recommended: boolean;
        reward_points: number;
      }>('SELECT * FROM products WHERE id = $1 AND is_active = TRUE', [
        req.params.id,
      ]);

      if (prodRes.rows.length === 0) {
        throw new AppError(404, 'PRODUCT_NOT_FOUND', 'Product not found');
      }

      const [product] = await hydrateProducts(db, prodRes.rows);
      const relatedRes = await db.query<{
        id: string;
        category_id: string;
        name_id: string;
        name_en: string;
        subtitle_id: string;
        subtitle_en: string;
        description_id: string;
        description_en: string;
        price: number;
        original_price: number | null;
        rating: number;
        review_count: number;
        is_best_seller: boolean;
        is_new_arrival: boolean;
        is_popular: boolean;
        is_recommended: boolean;
        reward_points: number;
      }>(
        `SELECT * FROM products
         WHERE is_active = TRUE AND id <> $1
         ORDER BY is_popular DESC, rating DESC
         LIMIT 4`,
        [req.params.id],
      );
      const relatedProducts = await hydrateProducts(db, relatedRes.rows);

      res.json({ product, relatedProducts });
    }),
  );

  router.get(
    '/promotions',
    asyncHandler(async (_req, res) => {
      const promos = await db.query(
        `SELECT id, title_id, title_en, subtitle_id, subtitle_en, badge_text,
                image_url, target_category_id, target_voucher_code, member_only
         FROM promotions
         WHERE is_active = TRUE
         ORDER BY sort_order ASC`,
      );
      const vouchers = await db.query(
        `SELECT code, title_id, title_en, discount_type, discount_value, max_discount, min_subtotal, min_tier_code
         FROM vouchers
         WHERE is_active = TRUE`,
      );
      res.json({
        promotions: promos.rows,
        vouchers: vouchers.rows,
      });
    }),
  );

  return router;
}

async function hydrateProducts(
  db: Database,
  rows: Array<{
    id: string;
    category_id: string;
    name_id: string;
    name_en: string;
    subtitle_id: string;
    subtitle_en: string;
    description_id: string;
    description_en: string;
    price: number;
    original_price: number | null;
    rating: number;
    review_count: number;
    is_best_seller: boolean;
    is_new_arrival: boolean;
    is_popular: boolean;
    is_recommended: boolean;
    reward_points: number;
  }>,
) {
  if (rows.length === 0) return [];
  const ids = rows.map((r) => r.id);
  const placeholders = ids.map((_, idx) => `$${idx + 1}`).join(', ');

  const imagesRes = await db.query<{ product_id: string; image_url: string }>(
    `SELECT product_id, image_url FROM product_images
     WHERE product_id IN (${placeholders})
     ORDER BY sort_order ASC`,
    ids,
  );

  const variantsRes = await db.query<{
    id: string;
    product_id: string;
    sku: string;
    label: string;
    price: number;
    original_price: number | null;
    stock: number;
  }>(
    `SELECT id, product_id, sku, label, price, original_price, stock
     FROM product_variants
     WHERE product_id IN (${placeholders}) AND is_active = TRUE
     ORDER BY price ASC`,
    ids,
  );

  return rows.map((p) => {
    const imgs = imagesRes.rows
      .filter((i) => i.product_id === p.id)
      .map((i) => i.image_url);
    const vars = variantsRes.rows
      .filter((v) => v.product_id === p.id)
      .map((v) => ({
        id: v.id,
        sku: v.sku,
        label: v.label,
        price: v.price,
        originalPrice: v.original_price,
        stock: v.stock,
      }));
    const totalStock = vars.reduce((s, v) => s + v.stock, 0);

    return {
      id: p.id,
      categoryId: p.category_id,
      nameId: p.name_id,
      nameEn: p.name_en,
      subtitleId: p.subtitle_id,
      subtitleEn: p.subtitle_en,
      descriptionId: p.description_id,
      descriptionEn: p.description_en,
      price: p.price,
      originalPrice: p.original_price,
      rating: p.rating,
      reviewCount: p.review_count,
      stock: totalStock,
      isBestSeller: p.is_best_seller,
      isNewArrival: p.is_new_arrival,
      isPopular: p.is_popular,
      isRecommended: p.is_recommended,
      rewardPoints: p.reward_points,
      images: imgs,
      variants: vars,
    };
  });
}
