import crypto from 'node:crypto';
import { env } from '../config/env.js';

export interface QrisCreateRequest {
  orderId: string;
  orderNumber: string;
  amount: number;
  expiresAt: Date;
}

export interface QrisCreateResponse {
  provider: string;
  externalReference: string;
  qrisPayload: string;
  qrisImageUrl: string | null;
  isMock: boolean;
}

export interface QrisGatewayAdapter {
  readonly providerName: string;
  readonly isLive: boolean;
  createDynamicQris(req: QrisCreateRequest): Promise<QrisCreateResponse>;
  verifyWebhookSignature(rawBody: string, signatureHeader: string | undefined): boolean;
}

export class DynamicQrisAdapter implements QrisGatewayAdapter {
  readonly providerName: string;
  readonly isLive: boolean;

  constructor() {
    this.isLive =
      env.qrisBaseUrl.trim().length > 0 && env.qrisServerKey.trim().length > 0;
    this.providerName = this.isLive ? env.qrisProvider : 'mock_qris_dev';
  }

  async createDynamicQris(req: QrisCreateRequest): Promise<QrisCreateResponse> {
    if (!this.isLive) {
      // Development mock QRIS payload — clearly flagged isMock: true
      const ref = `MOCK-QRIS-${req.orderNumber}`;
      const payload = `00020101021226580014ID.CO.QRIS.DEV0118RIANA-WANGI-MOCK520459995303360540${req.amount}5802ID5911RIANA WANGI6007JAKARTA62180114${req.orderNumber}6304MOCK`;
      return {
        provider: this.providerName,
        externalReference: ref,
        qrisPayload: payload,
        qrisImageUrl: null,
        isMock: true,
      };
    }

    const response = await fetch(`${env.qrisBaseUrl}/v1/qris`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${env.qrisServerKey}`,
      },
      body: JSON.stringify({
        order_id: req.orderNumber,
        amount: req.amount,
        expires_at: req.expiresAt.toISOString(),
      }),
    });

    if (!response.ok) {
      throw new Error(`QRIS gateway returned HTTP ${response.status}`);
    }

    const data = (await response.json()) as {
      reference_id: string;
      qr_string: string;
      qr_image_url?: string;
    };

    return {
      provider: this.providerName,
      externalReference: data.reference_id,
      qrisPayload: data.qr_string,
      qrisImageUrl: data.qr_image_url ?? null,
      isMock: false,
    };
  }

  verifyWebhookSignature(
    rawBody: string,
    signatureHeader: string | undefined,
  ): boolean {
    if (!signatureHeader || !env.qrisWebhookSecret) return false;
    const expected = crypto
      .createHmac('sha256', env.qrisWebhookSecret)
      .update(rawBody)
      .digest('hex');

    const a = Buffer.from(signatureHeader.trim().toLowerCase(), 'utf8');
    const b = Buffer.from(expected.toLowerCase(), 'utf8');
    if (a.length !== b.length) return false;
    return crypto.timingSafeEqual(a, b);
  }
}
