import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { after, before, describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';
import { newDb } from 'pg-mem';
import request from 'supertest';
import { createApp } from '../src/app.js';
import { env } from '../src/config/env.js';
import { Database } from '../src/db/database.js';
import { seedDatabase } from '../src/db/seedData.js';

function signWebhook(body: unknown, secret: string): string {
  return crypto
    .createHmac('sha256', secret)
    .update(JSON.stringify(body))
    .digest('hex');
}

describe('RIANA WANGI Backend Phase 4 Integration Suite', () => {
  let db: Database;
  let app: ReturnType<typeof createApp>;
  let customerToken = '';
  let adminToken = '';
  let freshUserToken = '';

  before(async () => {
    const mem = newDb({ autoCreateForeignKeyIndices: true });
    const { Pool } = mem.adapters.createPg();
    const pool = new Pool();

    const __dirname = path.dirname(fileURLToPath(import.meta.url));
    const schemaPath = path.resolve(
      __dirname,
      '../migrations/001_initial_schema.sql',
    );
    const schemaSql = fs.readFileSync(schemaPath, 'utf8');
    await pool.query(schemaSql);

    db = new Database(pool);
    await db.withTransaction(async (tx) => {
      await seedDatabase(tx);
    });
    app = createApp(db);
  });

  after(async () => {
    await db.close();
  });

  it('GET /health returns ok', async () => {
    const res = await request(app).get('/health');
    assert.equal(res.status, 200);
    assert.equal(res.body.status, 'ok');
  });

  it('registers new customer, prevents duplicate email, and logs in demo & admin users', async () => {
    const reg = await request(app).post('/api/v1/auth/register').send({
      name: 'Siti Rahma',
      email: 'siti.rahma@rianawangi.id',
      phone: '+62 813-1111-2222',
      password: 'Password123!',
      language: 'id',
    });
    assert.equal(reg.status, 201);
    assert.equal(reg.body.user.membershipTier, 'REGULAR');
    assert.equal(reg.body.user.rewardPoints, 0);
    assert.ok(reg.body.accessToken);
    freshUserToken = reg.body.accessToken;

    const dup = await request(app).post('/api/v1/auth/register').send({
      name: 'Duplicate',
      email: 'siti.rahma@rianawangi.id',
      password: 'Password123!',
    });
    assert.equal(dup.status, 409);

    const demoLogin = await request(app).post('/api/v1/auth/login').send({
      email: 'nadia.putri@rianawangi.id',
      password: process.env.SEED_DEMO_PASSWORD ?? 'RianaDemo123!',
    });
    assert.equal(demoLogin.status, 200);
    assert.equal(demoLogin.body.user.membershipTier, 'SILVER');
    assert.equal(demoLogin.body.user.rewardPoints, 1250);
    customerToken = demoLogin.body.accessToken;

    const adminLogin = await request(app).post('/api/v1/auth/login').send({
      email: 'admin@rianawangi.id',
      password: process.env.SEED_ADMIN_PASSWORD ?? 'RianaAdmin123!',
    });
    assert.equal(adminLogin.status, 200);
    assert.equal(adminLogin.body.user.role, 'admin');
    adminToken = adminLogin.body.accessToken;
  });

  it('lists categories, filters/sorts products, and fetches product detail', async () => {
    const cats = await request(app).get('/api/v1/categories');
    assert.equal(cats.status, 200);
    assert.equal(cats.body.categories.length, 6);

    const search = await request(app)
      .get('/api/v1/products')
      .query({ q: 'Melati', sort: 'price_asc' });
    assert.equal(search.status, 200);
    assert.equal(search.body.products.length, 1);
    assert.equal(search.body.products[0].id, 'rw-edp-01');
    assert.equal(search.body.products[0].variants.length, 3);

    const detail = await request(app).get('/api/v1/products/rw-edp-01');
    assert.equal(detail.status, 200);
    assert.equal(detail.body.product.id, 'rw-edp-01');
    assert.ok(detail.body.relatedProducts.length > 0);
  });

  it('manages user addresses and primary selection', async () => {
    const list1 = await request(app)
      .get('/api/v1/addresses')
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(list1.status, 200);
    assert.equal(list1.body.addresses.length, 1);

    const created = await request(app)
      .post('/api/v1/addresses')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        recipientName: 'Nadia Kantor',
        phone: '+62 812-0000-9999',
        province: 'DKI Jakarta',
        city: 'Jakarta Pusat',
        district: 'Menteng',
        subdistrict: 'Menteng',
        postalCode: '10310',
        addressDetail: 'Jl. HOS Cokroaminoto No. 12',
        isPrimary: false,
      });
    assert.equal(created.status, 201);
    const addrId = created.body.address.id;

    const del = await request(app)
      .delete(`/api/v1/addresses/${addrId}`)
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(del.status, 200);
  });

  it('computes cart pricing server-side, blocks overselling, and validates vouchers', async () => {
    const overStock = await request(app)
      .post('/api/v1/cart/items')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ productId: 'rw-edp-01', variantId: 'edp01-50', quantity: 99 });
    assert.equal(overStock.status, 400);

    const add = await request(app)
      .post('/api/v1/cart/items')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ productId: 'rw-edp-01', variantId: 'edp01-50', quantity: 1 });
    assert.equal(add.status, 201);
    assert.equal(add.body.summary.subtotal, 249000);
    // Silver member gets 5% member discount = 12450
    assert.equal(add.body.summary.memberDiscount, 12450);

    const applyVoucher = await request(app)
      .patch('/api/v1/cart')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ voucherCode: 'WANGI15', useRewardPoints: true });
    assert.equal(applyVoucher.status, 200);
    assert.equal(applyVoucher.body.voucherCode, 'WANGI15');
    assert.ok(applyVoucher.body.summary.voucherDiscount > 0);
    assert.ok(applyVoucher.body.summary.pointsRedeemed > 0);
  });

  it('creates order idempotently, deducts stock & points, verifies QRIS webhook & awards points', async () => {
    const missingIdem = await request(app)
      .post('/api/v1/orders')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ addressId: 'addr-demo-1', courierCode: 'gosend' });
    assert.equal(missingIdem.status, 400);

    const idemKey = `order-test-${Date.now()}`;
    const orderRes = await request(app)
      .post('/api/v1/orders')
      .set('Authorization', `Bearer ${customerToken}`)
      .set('Idempotency-Key', idemKey)
      .send({
        addressId: 'addr-demo-1',
        courierCode: 'gosend',
        voucherCode: 'WANGI15',
        useRewardPoints: true,
      });
    assert.equal(orderRes.status, 201);
    const orderId = orderRes.body.order.id;
    const totalAmount = orderRes.body.order.total_amount;
    assert.equal(orderRes.body.order.status, 'WAITING_PAYMENT');

    // Duplicate order request with same Idempotency-Key returns same order
    const dupOrder = await request(app)
      .post('/api/v1/orders')
      .set('Authorization', `Bearer ${customerToken}`)
      .set('Idempotency-Key', idemKey)
      .send({
        addressId: 'addr-demo-1',
        courierCode: 'gosend',
        voucherCode: 'WANGI15',
        useRewardPoints: true,
      });
    assert.equal(dupOrder.status, 200);
    assert.equal(dupOrder.body.deduplicated, true);
    assert.equal(dupOrder.body.order.id, orderId);

    // Check variant stock decreased from 24 to 23
    const prodAfterOrder = await request(app).get('/api/v1/products/rw-edp-01');
    const v50 = prodAfterOrder.body.product.variants.find(
      (v: { id: string }) => v.id === 'edp01-50',
    );
    assert.equal(v50.stock, 23);

    // Create dynamic QRIS payment (mock dev mode)
    const qrisRes = await request(app)
      .post('/api/v1/payments/qris')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ orderId });
    assert.equal(qrisRes.status, 201);
    assert.equal(qrisRes.body.payment.is_mock, true);
    assert.equal(qrisRes.body.payment.status, 'PENDING');

    // Reject webhook with invalid signature
    const webhookBody = {
      eventId: `evt-paid-${orderId}`,
      orderId,
      status: 'PAID',
      paidAmount: totalAmount,
    };
    const badSig = await request(app)
      .post('/api/v1/payments/webhook/qris')
      .set('X-Webhook-Signature', 'invalid-signature')
      .send(webhookBody);
    assert.equal(badSig.status, 401);

    // Accept webhook with valid HMAC signature
    const sig = signWebhook(webhookBody, env.qrisWebhookSecret);
    const goodWebhook = await request(app)
      .post('/api/v1/payments/webhook/qris')
      .set('X-Webhook-Signature', sig)
      .send(webhookBody);
    assert.equal(
      goodWebhook.status,
      200,
      `Expected 200, got ${goodWebhook.status}: ${JSON.stringify(goodWebhook.body)}`,
    );
    assert.equal(goodWebhook.body.status, 'PAID');
    assert.equal(goodWebhook.body.deduplicated, false);

    // Replay same webhook event -> deduplicated, points not double-credited
    const replayWebhook = await request(app)
      .post('/api/v1/payments/webhook/qris')
      .set('X-Webhook-Signature', sig)
      .send(webhookBody);
    assert.equal(replayWebhook.status, 200);
    assert.equal(replayWebhook.body.deduplicated, true);

    const pointsRes = await request(app)
      .get('/api/v1/points')
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(pointsRes.status, 200);
    assert.ok(
      pointsRes.body.transactions.some((t: { type: string }) => t.type === 'REDEEM'),
    );
    assert.ok(
      pointsRes.body.transactions.some((t: { type: string }) => t.type === 'EARN'),
    );

    // Delivery quote & admin dispatch + delivery webhook
    const quoteRes = await request(app)
      .post('/api/v1/deliveries/quote')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        provider: 'grabexpress',
        addressId: 'addr-demo-1',
        subtotal: 150000,
      });
    assert.equal(quoteRes.status, 200);
    assert.equal(quoteRes.body.quote.isMock, true);
    assert.equal(quoteRes.body.quote.integrationStatus, 'DEVELOPMENT_MOCK');

    const forbiddenDispatch = await request(app)
      .post('/api/v1/deliveries/dispatch')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ orderId });
    assert.equal(forbiddenDispatch.status, 403);

    const dispatchRes = await request(app)
      .post('/api/v1/deliveries/dispatch')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ orderId });
    assert.equal(dispatchRes.status, 200);
    assert.equal(dispatchRes.body.delivery.status, 'BOOKED');
    const trackingNumber = dispatchRes.body.delivery.tracking_number;

    const delivHookBody = {
      trackingNumber,
      status: 'DELIVERED',
      note: 'Paket diterima Nadia',
    };
    const delivSig = signWebhook(delivHookBody, env.gosendWebhookSecret);
    const delivHook = await request(app)
      .post('/api/v1/deliveries/webhook/gosend')
      .set('X-Webhook-Signature', delivSig)
      .send(delivHookBody);
    assert.equal(delivHook.status, 200);

    const finalOrder = await request(app)
      .get(`/api/v1/orders/${orderId}`)
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(finalOrder.status, 200);
    assert.equal(finalOrder.body.order.status, 'COMPLETED');
  });

  it('restores stock on order cancellation and enforces Admin RBAC', async () => {
    // Fresh user adds address + item, creates order, then cancels it
    const addr = await request(app)
      .post('/api/v1/addresses')
      .set('Authorization', `Bearer ${freshUserToken}`)
      .send({
        recipientName: 'Siti',
        phone: '+62 813-1111-2222',
        province: 'Jawa Barat',
        city: 'Bandung',
        district: 'Coblong',
        subdistrict: 'Dago',
        postalCode: '40135',
        addressDetail: 'Jl. Ir. H. Juanda No. 88',
      });
    assert.equal(addr.status, 201);

    await request(app)
      .post('/api/v1/cart/items')
      .set('Authorization', `Bearer ${freshUserToken}`)
      .send({ productId: 'rw-dif-01', variantId: 'dif01-120', quantity: 2 });

    const ord = await request(app)
      .post('/api/v1/orders')
      .set('Authorization', `Bearer ${freshUserToken}`)
      .set('Idempotency-Key', `cancel-test-${Date.now()}`)
      .send({ addressId: addr.body.address.id, courierCode: 'grabexpress' });
    assert.equal(ord.status, 201);

    const prodMid = await request(app).get('/api/v1/products/rw-dif-01');
    const vMid = prodMid.body.product.variants.find(
      (v: { id: string }) => v.id === 'dif01-120',
    );
    assert.equal(vMid.stock, 17);

    const cancel = await request(app)
      .post(`/api/v1/orders/${ord.body.order.id}/cancel`)
      .set('Authorization', `Bearer ${freshUserToken}`);
    assert.equal(cancel.status, 200);
    assert.equal(cancel.body.order.status, 'CANCELLED');

    const prodAfter = await request(app).get('/api/v1/products/rw-dif-01');
    const vAfter = prodAfter.body.product.variants.find(
      (v: { id: string }) => v.id === 'dif01-120',
    );
    assert.equal(vAfter.stock, 19);

    // RBAC check
    const custAdmin = await request(app)
      .get('/api/v1/admin/reports/summary')
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(custAdmin.status, 403);

    const adminReport = await request(app)
      .get('/api/v1/admin/reports/summary')
      .set('Authorization', `Bearer ${adminToken}`);
    assert.equal(adminReport.status, 200);
    assert.ok(adminReport.body.totalSales > 0);
    assert.equal(adminReport.body.totalTransactions, 1);

    const auditLogs = await request(app)
      .get('/api/v1/admin/audit-logs')
      .set('Authorization', `Bearer ${adminToken}`);
    assert.equal(auditLogs.status, 200);
    assert.ok(auditLogs.body.auditLogs.length > 0);
  });

  it('exercises refresh token rotation and admin product/tier/point-rules/voucher management', async () => {
    const login = await request(app).post('/api/v1/auth/login').send({
      email: 'nadia.putri@rianawangi.id',
      password: process.env.SEED_DEMO_PASSWORD ?? 'RianaDemo123!',
    });
    assert.equal(login.status, 200);

    const refreshed = await request(app)
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: login.body.refreshToken });
    assert.equal(refreshed.status, 200);
    assert.ok(refreshed.body.accessToken);
    assert.ok(refreshed.body.refreshToken);

    const me = await request(app)
      .get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${refreshed.body.accessToken}`);
    assert.equal(me.status, 200);
    assert.equal(me.body.email, 'nadia.putri@rianawangi.id');

    const newProd = await request(app)
      .post('/api/v1/admin/products')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({
        categoryId: 'perfume',
        nameId: 'Riana Wangi Kemuning Mist',
        nameEn: 'Riana Wangi Kemuning Mist',
        subtitleId: 'Botanical EDP 30 ml',
        subtitleEn: 'Botanical EDP 30 ml',
        descriptionId: 'Keharuman kemuning segar.',
        descriptionEn: 'Fresh kemuning botanical fragrance.',
        price: 155000,
        rewardPoints: 15,
        images: ['assets/images/perfume_emerald.png'],
        variants: [{ sku: 'RW-KM-30', label: '30 ml', price: 155000, stock: 10 }],
      });
    assert.equal(newProd.status, 201);

    const tierUpd = await request(app)
      .patch('/api/v1/admin/membership-tiers/tier-silver')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ discountPercent: 6 });
    assert.equal(tierUpd.status, 200);
    assert.equal(tierUpd.body.tier.discount_percent, 6);

    const rulesUpd = await request(app)
      .patch('/api/v1/admin/settings/point-rules')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ maxRedeemPercentOfSubtotal: 35 });
    assert.equal(rulesUpd.status, 200);
    assert.equal(rulesUpd.body.pointRules.maxRedeemPercentOfSubtotal, 35);

    const vch = await request(app)
      .post('/api/v1/admin/vouchers')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({
        code: 'HARUM10',
        titleId: 'Diskon 10% Harum',
        titleEn: '10% Harum Off',
        discountType: 'PERCENT',
        discountValue: 10,
        minSubtotal: 100000,
      });
    assert.equal(vch.status, 201);
    assert.equal(vch.body.code, 'HARUM10');
  });

  it('allows only verified buyers to submit product reviews with photos and <=10s video', async () => {
    // Non-buyer (freshUserToken never bought rw-edp-01; cancelled rw-dif-01) cannot review
    const eligNonBuyer = await request(app)
      .get('/api/v1/products/rw-edp-01/reviews/eligibility')
      .set('Authorization', `Bearer ${freshUserToken}`);
    assert.equal(eligNonBuyer.status, 200);
    assert.equal(eligNonBuyer.body.hasPurchased, false);
    assert.equal(eligNonBuyer.body.canReview, false);

    const blockedReview = await request(app)
      .post('/api/v1/products/rw-edp-01/reviews')
      .set('Authorization', `Bearer ${freshUserToken}`)
      .send({
        rating: 5,
        comment: 'Mencoba ulasan tanpa membeli.',
      });
    assert.equal(blockedReview.status, 403);
    assert.equal(blockedReview.body.error.code, 'PURCHASE_REQUIRED');

    // Cancelled order on rw-dif-01 does not grant review eligibility
    const blockedCancelled = await request(app)
      .post('/api/v1/products/rw-dif-01/reviews')
      .set('Authorization', `Bearer ${freshUserToken}`)
      .send({
        rating: 4,
        comment: 'Pesanan dibatalkan tidak boleh menilai.',
      });
    assert.equal(blockedCancelled.status, 403);

    // Verified buyer (customerToken completed order for rw-edp-01) is eligible
    const eligBuyer = await request(app)
      .get('/api/v1/products/rw-edp-01/reviews/eligibility')
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(eligBuyer.status, 200);
    assert.equal(eligBuyer.body.hasPurchased, true);
    assert.equal(eligBuyer.body.canReview, true);

    const purchasedRes = await request(app)
      .get('/api/v1/orders/purchased-products')
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(purchasedRes.status, 200);
    assert.ok(purchasedRes.body.productIds.includes('rw-edp-01'));

    // Reject video > 10 seconds on upload and on review submission
    const longVideoUpload = await request(app)
      .post('/api/v1/reviews/media')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        fileName: 'long.mp4',
        mimeType: 'video/mp4',
        dataBase64: Buffer.from('fake-mp4-data').toString('base64'),
        durationSeconds: 12,
      });
    assert.equal(longVideoUpload.status, 400);
    assert.equal(longVideoUpload.body.error.code, 'VIDEO_DURATION_EXCEEDED');

    const longVideoReview = await request(app)
      .post('/api/v1/products/rw-edp-01/reviews')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        rating: 5,
        comment: 'Wangi sangat tahan lama!',
        media: [{ type: 'video', url: '/uploads/reviews/mock.mp4', durationSeconds: 11 }],
      });
    assert.equal(longVideoReview.status, 400);
    assert.equal(longVideoReview.body.error.code, 'VIDEO_DURATION_EXCEEDED');

    // Valid photo & <=10s video upload
    const photoUpload = await request(app)
      .post('/api/v1/reviews/media')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        fileName: 'parfum.png',
        mimeType: 'image/png',
        dataBase64: Buffer.from('fake-png-bytes').toString('base64'),
      });
    assert.equal(photoUpload.status, 201);
    assert.equal(photoUpload.body.media.type, 'image');

    const videoUpload = await request(app)
      .post('/api/v1/reviews/media')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        fileName: 'unboxing.mp4',
        mimeType: 'video/mp4',
        dataBase64: Buffer.from('fake-mp4-bytes').toString('base64'),
        durationSeconds: 8.5,
      });
    assert.equal(videoUpload.status, 201);
    assert.equal(videoUpload.body.media.type, 'video');
    assert.equal(videoUpload.body.media.durationSeconds, 8.5);

    const createdReview = await request(app)
      .post('/api/v1/products/rw-edp-01/reviews')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        rating: 5,
        comment: 'Aroma melati dan teh hijaunya sangat lembut dan tahan lama seharian!',
        media: [photoUpload.body.media, videoUpload.body.media],
      });
    assert.equal(createdReview.status, 201);
    assert.equal(createdReview.body.review.verifiedPurchase, true);
    assert.equal(createdReview.body.review.media.length, 2);

    // Public list includes the review
    const listReviews = await request(app).get('/api/v1/products/rw-edp-01/reviews');
    assert.equal(listReviews.status, 200);
    assert.equal(listReviews.body.reviews.length, 1);
    assert.equal(listReviews.body.reviews[0].authorName, 'Nadia Putri');
    assert.equal(listReviews.body.reviews[0].media.length, 2);

    // Duplicate review blocked
    const dupReview = await request(app)
      .post('/api/v1/products/rw-edp-01/reviews')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ rating: 4, comment: 'Ulasan kedua.' });
    assert.equal(dupReview.status, 409);

    // Admin sees review
    const adminReviews = await request(app)
      .get('/api/v1/admin/reviews')
      .set('Authorization', `Bearer ${adminToken}`);
    assert.equal(adminReviews.status, 200);
    assert.equal(adminReviews.body.reviews.length, 1);

    // Clean up uploaded test files
    for (const m of [photoUpload.body.media.url, videoUpload.body.media.url]) {
      const rel = String(m).replace(/^\/uploads\//, '');
      const full = path.resolve(
        path.dirname(fileURLToPath(import.meta.url)),
        '../uploads',
        rel,
      );
      if (fs.existsSync(full)) fs.unlinkSync(full);
    }
  });
});
