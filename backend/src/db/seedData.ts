import crypto from 'node:crypto';
import bcrypt from 'bcryptjs';
import type { Queryable } from './database.js';

export async function seedDatabase(db: Queryable): Promise<void> {
  // 1. Membership Tiers (Admin-configurable, never hardcoded in frontend)
  const tiers = [
    {
      id: 'tier-regular',
      code: 'REGULAR',
      nameId: 'Regular Member',
      nameEn: 'Regular Member',
      minPoints: 0,
      minSpend: 0,
      discountPercent: 0,
      multiplier: 1.0,
      freeShipping: false,
      benefitsId: JSON.stringify(['1x Poin Reward setiap transaksi', 'Akses katalog eksklusif']),
      benefitsEn: JSON.stringify(['1x Reward Points per order', 'Exclusive catalog access']),
      sortOrder: 1,
    },
    {
      id: 'tier-silver',
      code: 'SILVER',
      nameId: 'Silver Member',
      nameEn: 'Silver Member',
      minPoints: 1000,
      minSpend: 1000000,
      discountPercent: 5,
      multiplier: 1.25,
      freeShipping: false,
      benefitsId: JSON.stringify(['Diskon member 5%', '1.25x Poin Reward', 'Voucher khusus member']),
      benefitsEn: JSON.stringify(['5% member discount', '1.25x Reward Points', 'Member-only vouchers']),
      sortOrder: 2,
    },
    {
      id: 'tier-gold',
      code: 'GOLD',
      nameId: 'Gold Member',
      nameEn: 'Gold Member',
      minPoints: 3000,
      minSpend: 3500000,
      discountPercent: 10,
      multiplier: 1.5,
      freeShipping: true,
      benefitsId: JSON.stringify(['Diskon member 10%', '1.5x Poin Reward', 'Gratis ongkir GoSend/GrabExpress']),
      benefitsEn: JSON.stringify(['10% member discount', '1.5x Reward Points', 'Free GoSend/GrabExpress delivery']),
      sortOrder: 3,
    },
    {
      id: 'tier-platinum',
      code: 'PLATINUM',
      nameId: 'Platinum Member',
      nameEn: 'Platinum Member',
      minPoints: 6000,
      minSpend: 7500000,
      discountPercent: 15,
      multiplier: 2.0,
      freeShipping: true,
      benefitsId: JSON.stringify(['Diskon member 15%', '2x Poin Reward', 'Gratis ongkir prioritas & akses VIP']),
      benefitsEn: JSON.stringify(['15% member discount', '2x Reward Points', 'Priority free delivery & VIP access']),
      sortOrder: 4,
    },
  ];

  for (const t of tiers) {
    await db.query(
      `INSERT INTO membership_tiers (
        id, code, name_id, name_en, min_lifetime_points, min_lifetime_spend,
        discount_percent, point_multiplier, free_shipping, benefits_id, benefits_en, sort_order
      ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)
      ON CONFLICT (id) DO NOTHING`,
      [
        t.id,
        t.code,
        t.nameId,
        t.nameEn,
        t.minPoints,
        t.minSpend,
        t.discountPercent,
        t.multiplier,
        t.freeShipping,
        t.benefitsId,
        t.benefitsEn,
        t.sortOrder,
      ],
    );
  }

  // 2. App Settings (Point & Shipping Rules)
  const settings = [
    {
      key: 'point_rules',
      value: JSON.stringify({
        idrPerPointEarned: 10000,
        pointRedeemValueIdr: 100,
        maxRedeemPercentOfSubtotal: 30,
        pointExpiryDays: 365,
        allowPointRedemption: true,
      }),
      description: 'Loyalty point earning, redemption value, max cap, and expiry rules',
    },
    {
      key: 'shipping_rules',
      value: JSON.stringify({
        freeShippingMinSubtotal: 250000,
        gosendBaseFee: 18000,
        grabExpressBaseFee: 20000,
      }),
      description: 'Delivery fee calculation rules for GoSend and GrabExpress',
    },
    {
      key: 'payment_config',
      value: JSON.stringify({
        qrisExpiryMinutes: 15,
      }),
      description: 'Dynamic QRIS payment expiration window',
    },
  ];

  for (const s of settings) {
    await db.query(
      `INSERT INTO app_settings (key, value_json, description)
       VALUES ($1, $2, $3)
       ON CONFLICT (key) DO NOTHING`,
      [s.key, s.value, s.description],
    );
  }

  // 3. Categories
  const categories = [
    ['perfume', 'Parfum Signature', 'Signature Perfume', 'Wewangian', 'Fragrance', 'assets/images/perfume_emerald.png', 1],
    ['home_scent', 'Reed Diffuser', 'Reed Diffuser', 'Ruangan', 'Home Scent', 'assets/images/reed_diffuser.png', 2],
    ['body_care', 'Body Mist & Care', 'Body Mist & Care', 'Perawatan', 'Body Care', 'assets/images/body_mist.png', 3],
    ['candles', 'Lilin Aromaterapi', 'Scented Candles', 'Ruangan', 'Home Scent', 'assets/images/scented_candle.png', 4],
    ['essential_oil', 'Essential Oil', 'Essential Oils', 'Aromaterapi', 'Aromatherapy', 'assets/images/essential_oil.jpg', 5],
    ['gift_set', 'Paket Hadiah', 'Gift Sets', 'Eksklusif', 'Exclusive', 'assets/images/gift_set.jpg', 6],
  ] as const;

  for (const c of categories) {
    await db.query(
      `INSERT INTO product_categories (id, name_id, name_en, group_id, group_en, image_url, sort_order)
       VALUES ($1,$2,$3,$4,$5,$6,$7)
       ON CONFLICT (id) DO NOTHING`,
      [...c],
    );
  }

  // 4. Products, Images, Variants (matching mobile/lib/data/repositories/catalog_repository.dart)
  const products = [
    {
      id: 'rw-edp-01',
      categoryId: 'perfume',
      nameId: 'Riana Wangi Rimba Melati EDP',
      nameEn: 'Riana Wangi Rimba Melati EDP',
      subtitleId: 'Eau de Parfum • Tahan 8–10 jam',
      subtitleEn: 'Eau de Parfum • 8–10h longevity',
      descriptionId:
        'Perpaduan elegan melati keraton, daun teh hijau segar, dan sentuhan kayu cendana hangat.',
      descriptionEn:
        'An elegant blend of Javanese jasmine, crisp green tea leaves, and warm sandalwood base notes.',
      price: 249000,
      originalPrice: 320000,
      rating: 4.9,
      reviewCount: 428,
      isBestSeller: true,
      isNewArrival: false,
      isPopular: true,
      isRecommended: true,
      rewardPoints: 25,
      images: ['assets/images/perfume_emerald.png', 'assets/images/gift_set.jpg'],
      variants: [
        { id: 'edp01-30', sku: 'RW-EDP01-30', label: '30 ml', price: 179000, originalPrice: 220000, stock: 15 },
        { id: 'edp01-50', sku: 'RW-EDP01-50', label: '50 ml', price: 249000, originalPrice: 320000, stock: 24 },
        { id: 'edp01-100', sku: 'RW-EDP01-100', label: '100 ml', price: 389000, originalPrice: 460000, stock: 8 },
      ],
    },
    {
      id: 'rw-dif-01',
      categoryId: 'home_scent',
      nameId: 'Serambi Teh Hijau Reed Diffuser',
      nameEn: 'Green Tea Sanctuary Reed Diffuser',
      subtitleId: 'Pengharum Ruangan Botanikal • 120 ml',
      subtitleEn: 'Botanical Home Fragrance • 120 ml',
      descriptionId:
        'Menghadirkan suasana ruang tamu yang tenang dengan aroma teh hijau pegunungan dan bergamot.',
      descriptionEn:
        'Creates a calm sanctuary indoors with highland green tea and bergamot zest.',
      price: 165000,
      originalPrice: 215000,
      rating: 4.8,
      reviewCount: 312,
      isBestSeller: true,
      isNewArrival: false,
      isPopular: true,
      isRecommended: false,
      rewardPoints: 17,
      images: ['assets/images/reed_diffuser.png', 'assets/images/scented_candle.png'],
      variants: [
        { id: 'dif01-120', sku: 'RW-DIF01-120', label: '120 ml (White Tea)', price: 165000, originalPrice: 215000, stock: 19 },
        { id: 'dif01-200', sku: 'RW-DIF01-200', label: '200 ml (Signature)', price: 245000, originalPrice: 295000, stock: 11 },
      ],
    },
    {
      id: 'rw-mist-01',
      categoryId: 'body_care',
      nameId: 'Embun Pagi Botanical Body Mist',
      nameEn: 'Morning Dew Botanical Body Mist',
      subtitleId: 'Segar Alami & Bebas Paraben • 100 ml',
      subtitleEn: 'Fresh & Paraben-Free • 100 ml',
      descriptionId:
        'Body mist ringan dengan ekstrak aloe vera dan aroma embun daun pandan serta musk putih.',
      descriptionEn:
        'Lightweight botanical mist enriched with aloe vera, pandan leaf, and soft white musk.',
      price: 119000,
      originalPrice: 149000,
      rating: 4.7,
      reviewCount: 254,
      isBestSeller: false,
      isNewArrival: true,
      isPopular: true,
      isRecommended: true,
      rewardPoints: 12,
      images: ['assets/images/body_mist.png', 'assets/images/hand_cream.jpg'],
      variants: [
        { id: 'mist01-100', sku: 'RW-MIST01-100', label: '100 ml (Morning Dew)', price: 119000, originalPrice: 149000, stock: 32 },
        { id: 'mist01-rose', sku: 'RW-MIST01-ROSE', label: '100 ml (Wild Rose)', price: 125000, originalPrice: 155000, stock: 18 },
      ],
    },
    {
      id: 'rw-cnd-01',
      categoryId: 'candles',
      nameId: 'Senja Kayu Manis Soy Candle',
      nameEn: 'Cinnamon Dusk Soy Candle',
      subtitleId: '100% Lilin Kedelai Alami • 200 g',
      subtitleEn: '100% Natural Soy Wax • 200 g',
      descriptionId:
        'Lilin aromaterapi soy wax alami dengan sumbu katun bebas timbal, membakar bersih hingga 45 jam.',
      descriptionEn:
        'Hand-poured natural soy wax candle with lead-free cotton wick burning cleanly up to 45 hours.',
      price: 189000,
      originalPrice: 230000,
      rating: 4.9,
      reviewCount: 189,
      isBestSeller: true,
      isNewArrival: true,
      isPopular: false,
      isRecommended: false,
      rewardPoints: 19,
      images: ['assets/images/scented_candle.png', 'assets/images/reed_diffuser.png'],
      variants: [
        { id: 'cnd01-200', sku: 'RW-CND01-200', label: '200 g (Ceramic Jar)', price: 189000, originalPrice: 230000, stock: 14 },
        { id: 'cnd01-travel', sku: 'RW-CND01-90', label: '90 g (Travel Tin)', price: 99000, originalPrice: null, stock: 20 },
      ],
    },
    {
      id: 'rw-oil-01',
      categoryId: 'essential_oil',
      nameId: 'Pure Eucalyptus & Lavender Oil',
      nameEn: 'Pure Eucalyptus & Lavender Oil',
      subtitleId: '100% Pure Essential Oil • 15 ml',
      subtitleEn: '100% Pure Essential Oil • 15 ml',
      descriptionId:
        'Minyak esensial murni hasil distilasi uap untuk diffuser maupun relaksasi.',
      descriptionEn:
        'Steam-distilled pure essential oil blend for ultrasonic diffusers and mindful relaxation.',
      price: 135000,
      originalPrice: null,
      rating: 4.8,
      reviewCount: 164,
      isBestSeller: false,
      isNewArrival: false,
      isPopular: true,
      isRecommended: false,
      rewardPoints: 14,
      images: ['assets/images/essential_oil.jpg'],
      variants: [
        { id: 'oil01-15', sku: 'RW-OIL01-15', label: '15 ml (Relax)', price: 135000, originalPrice: null, stock: 28 },
        { id: 'oil01-30', sku: 'RW-OIL01-30', label: '30 ml (Relax)', price: 229000, originalPrice: 260000, stock: 12 },
      ],
    },
    {
      id: 'rw-crm-01',
      categoryId: 'body_care',
      nameId: 'Sari Vetiver Nourishing Hand & Body Cream',
      nameEn: 'Vetiver Botanical Hand & Body Cream',
      subtitleId: 'Shea Butter & Vitamin E • 250 ml',
      subtitleEn: 'Shea Butter & Vitamin E • 250 ml',
      descriptionId:
        'Krim pelembap cepat meresap dengan shea butter, minyak jojoba, dan aroma akar wangi lembut.',
      descriptionEn:
        'Fast-absorbing nourishing cream with shea butter, jojoba oil, and calming Indonesian vetiver scent.',
      price: 145000,
      originalPrice: 175000,
      rating: 4.7,
      reviewCount: 141,
      isBestSeller: false,
      isNewArrival: true,
      isPopular: false,
      isRecommended: true,
      rewardPoints: 15,
      images: ['assets/images/hand_cream.jpg'],
      variants: [
        { id: 'crm01-250', sku: 'RW-CRM01-250', label: '250 ml (Pump)', price: 145000, originalPrice: 175000, stock: 22 },
        { id: 'crm01-75', sku: 'RW-CRM01-75', label: '75 ml (Hand Tube)', price: 75000, originalPrice: null, stock: 35 },
      ],
    },
    {
      id: 'rw-set-01',
      categoryId: 'gift_set',
      nameId: 'Riana Wangi Signature Hampers Set',
      nameEn: 'Riana Wangi Signature Gift Set',
      subtitleId: 'Parfum 50ml + Mini Candle + Kartu Ucapan',
      subtitleEn: '50ml EDP + Mini Candle + Gift Card',
      descriptionId:
        'Paket hadiah eksklusif Riana Wangi dalam kotak keras bertekstur linen hijau zamrud.',
      descriptionEn:
        'Curated luxury gift box featuring our 50ml Signature EDP and mini botanical soy candle.',
      price: 349000,
      originalPrice: 480000,
      rating: 5.0,
      reviewCount: 98,
      isBestSeller: true,
      isNewArrival: false,
      isPopular: false,
      isRecommended: true,
      rewardPoints: 35,
      images: ['assets/images/gift_set.jpg', 'assets/images/perfume_emerald.png'],
      variants: [
        { id: 'set01-melati', sku: 'RW-SET01-MELATI', label: 'Set Rimba Melati', price: 349000, originalPrice: 480000, stock: 9 },
        { id: 'set01-vetiver', sku: 'RW-SET01-VETIVER', label: 'Set Sari Vetiver', price: 359000, originalPrice: 480000, stock: 6 },
      ],
    },
    {
      id: 'rw-edp-02',
      categoryId: 'perfume',
      nameId: 'Cendana Nusa Extrait de Parfum',
      nameEn: 'Nusa Sandalwood Extrait de Parfum',
      subtitleId: 'Extrait Concentration • Tahan 12 jam',
      subtitleEn: 'Extrait Concentration • 12h longevity',
      descriptionId:
        'Komposisi woody-floral intens dari cendana NTT, kapulaga, iris, dan amber lembut.',
      descriptionEn:
        'Intense woody-floral composition blending Timor sandalwood, cardamom, iris, and smooth amber.',
      price: 325000,
      originalPrice: 390000,
      rating: 4.9,
      reviewCount: 215,
      isBestSeller: true,
      isNewArrival: false,
      isPopular: false,
      isRecommended: true,
      rewardPoints: 33,
      images: ['assets/images/perfume_emerald.png'],
      variants: [
        { id: 'edp02-50', sku: 'RW-EDP02-50', label: '50 ml', price: 325000, originalPrice: 390000, stock: 11 },
      ],
    },
  ];

  for (const p of products) {
    await db.query(
      `INSERT INTO products (
        id, category_id, name_id, name_en, subtitle_id, subtitle_en,
        description_id, description_en, price, original_price, rating, review_count,
        is_best_seller, is_new_arrival, is_popular, is_recommended, reward_points
      ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17)
      ON CONFLICT (id) DO NOTHING`,
      [
        p.id,
        p.categoryId,
        p.nameId,
        p.nameEn,
        p.subtitleId,
        p.subtitleEn,
        p.descriptionId,
        p.descriptionEn,
        p.price,
        p.originalPrice,
        p.rating,
        p.reviewCount,
        p.isBestSeller,
        p.isNewArrival,
        p.isPopular,
        p.isRecommended,
        p.rewardPoints,
      ],
    );

    for (let i = 0; i < p.images.length; i++) {
      await db.query(
        `INSERT INTO product_images (id, product_id, image_url, sort_order)
         VALUES ($1, $2, $3, $4)
         ON CONFLICT (id) DO NOTHING`,
        [`${p.id}-img-${i + 1}`, p.id, p.images[i], i + 1],
      );
    }

    for (const v of p.variants) {
      await db.query(
        `INSERT INTO product_variants (id, product_id, sku, label, price, original_price, stock)
         VALUES ($1,$2,$3,$4,$5,$6,$7)
         ON CONFLICT (id) DO NOTHING`,
        [v.id, p.id, v.sku, v.label, v.price, v.originalPrice, v.stock],
      );
    }
  }

  // 5. Vouchers & Promotions
  await db.query(
    `INSERT INTO vouchers (
      id, code, title_id, title_en, discount_type, discount_value, max_discount, min_subtotal
    ) VALUES
      ('vch-wangi15', 'WANGI15', 'Diskon 15% Koleksi Botanikal', '15% Off Botanical Collection', 'PERCENT', 15, 100000, 100000),
      ('vch-member20k', 'MEMBER20K', 'Potongan Rp 20.000 Member', 'Rp 20.000 Member Off', 'FIXED', 20000, NULL, 150000)
    ON CONFLICT (id) DO NOTHING`,
  );

  await db.query(
    `INSERT INTO promotions (
      id, title_id, title_en, subtitle_id, subtitle_en, badge_text, target_category_id, target_voucher_code, member_only, sort_order
    ) VALUES
      ('promo-hero', 'Hemat Hingga 30% Paket Aroma Botanikal', 'Save Up to 30% Botanical Scent Sets', 'Gunakan kode WANGI15 untuk ekstra diskon 15%', 'Use code WANGI15 for extra 15% off', 'KOLEKSI TERBARU', 'gift_set', 'WANGI15', FALSE, 1),
      ('promo-freeship', 'Gratis Ongkir Instan > Rp 250 rb', 'Free Instant Delivery > Rp 250K', 'Berlaku untuk GoSend & GrabExpress area Jabodetabek', 'Applies to GoSend & GrabExpress instant courier', 'PROMO ONGKIR', NULL, NULL, FALSE, 2)
    ON CONFLICT (id) DO NOTHING`,
  );

  // 6. Development-only Demo Customer & Admin Users
  const demoUserId = 'user-demo-nadia';
  const adminUserId = 'user-admin-01';
  const demoPassHash = await bcrypt.hash(
    process.env.SEED_DEMO_PASSWORD ?? 'RianaDemo123!',
    10,
  );
  const adminPassHash = await bcrypt.hash(
    process.env.SEED_ADMIN_PASSWORD ?? 'RianaAdmin123!',
    10,
  );

  await db.query(
    `INSERT INTO users (id, name, email, phone, password_hash, role, language)
     VALUES ($1, $2, $3, $4, $5, 'customer', 'id')
     ON CONFLICT (id) DO NOTHING`,
    [demoUserId, 'Nadia Putri', 'nadia.putri@rianawangi.id', '+62 812-8490-3210', demoPassHash],
  );

  await db.query(
    `INSERT INTO memberships (id, user_id, membership_code, tier_id, lifetime_points, lifetime_spend)
     VALUES ($1, $2, 'RW-2026-0418', 'tier-silver', 1250, 1450000)
     ON CONFLICT (id) DO NOTHING`,
    ['mem-demo-nadia', demoUserId],
  );

  await db.query(
    `INSERT INTO loyalty_points (id, user_id, balance, total_earned, total_redeemed)
     VALUES ($1, $2, 1250, 1250, 0)
     ON CONFLICT (id) DO NOTHING`,
    ['lp-demo-nadia', demoUserId],
  );

  await db.query(
    `INSERT INTO point_transactions (id, user_id, type, amount, balance_after, description, idempotency_key)
     VALUES ($1, $2, 'EARN', 1250, 1250, 'Saldo poin awal development', 'seed-initial-nadia')
     ON CONFLICT (id) DO NOTHING`,
    [crypto.randomUUID(), demoUserId],
  );

  await db.query(
    `INSERT INTO user_addresses (
      id, user_id, recipient_name, phone, province, city, district, subdistrict,
      postal_code, address_detail, landmark, latitude, longitude, is_primary
    ) VALUES (
      'addr-demo-1', $1, 'Nadia Putri', '+62 812-8490-3210', 'DKI Jakarta', 'Jakarta Selatan',
      'Mampang Prapatan', 'Bangka', '12730', 'Jl. Kemang Raya No. 28', 'Dekat Taman Kemang',
      -6.2615, 106.8133, TRUE
    )
    ON CONFLICT (id) DO NOTHING`,
    [demoUserId],
  );

  await db.query(
    `INSERT INTO carts (id, user_id) VALUES ('cart-demo-nadia', $1) ON CONFLICT (id) DO NOTHING`,
    [demoUserId],
  );

  await db.query(
    `INSERT INTO notifications (id, user_id, title_id, title_en, body_id, body_en)
     VALUES ('notif-demo-1', $1, 'Voucher WANGI15 Aktif!', 'Voucher WANGI15 Active!', 'Gunakan kode WANGI15 di keranjang untuk diskon 15%.', 'Apply code WANGI15 in your cart for 15% off.')
     ON CONFLICT (id) DO NOTHING`,
    [demoUserId],
  );

  await db.query(
    `INSERT INTO users (id, name, email, phone, password_hash, role, language)
     VALUES ($1, $2, $3, $4, $5, 'admin', 'id')
     ON CONFLICT (id) DO NOTHING`,
    [adminUserId, 'Riana Admin', 'admin@rianawangi.id', '+62 811-0000-0001', adminPassHash],
  );

  await db.query(
    `INSERT INTO admin_users (id, user_id, admin_role, permissions_json)
     VALUES ('adm-01', $1, 'super_admin', '["*"]')
     ON CONFLICT (id) DO NOTHING`,
    [adminUserId],
  );
}
