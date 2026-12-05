import crypto from 'node:crypto';
import { env } from '../config/env.js';

export type DeliveryProviderCode = 'gosend' | 'grabexpress';

export interface DeliveryQuoteInput {
  destinationPostalCode: string;
  destinationCity: string;
  subtotal: number;
  freeShippingEligible: boolean;
}

export interface DeliveryQuoteResult {
  provider: DeliveryProviderCode;
  serviceName: string;
  shippingCost: number;
  etaMinutesMin: number;
  etaMinutesMax: number;
  isMock: boolean;
  integrationStatus: 'LIVE' | 'DEVELOPMENT_MOCK';
}

export interface DeliveryDispatchInput {
  orderNumber: string;
  recipientName: string;
  recipientPhone: string;
  addressLine: string;
}

export interface DeliveryDispatchResult {
  trackingNumber: string;
  courierName: string;
  courierPhone: string;
  status: 'BOOKED';
  isMock: boolean;
}

export interface DeliveryProviderAdapter {
  readonly provider: DeliveryProviderCode;
  readonly isLive: boolean;
  getQuote(
    input: DeliveryQuoteInput,
    baseFee: number,
  ): Promise<DeliveryQuoteResult>;
  dispatch(input: DeliveryDispatchInput): Promise<DeliveryDispatchResult>;
  verifyWebhookSignature(rawBody: string, signature: string | undefined): boolean;
}

function verifyHmac(
  secret: string,
  rawBody: string,
  signature: string | undefined,
): boolean {
  if (!secret || !signature) return false;
  const expected = crypto
    .createHmac('sha256', secret)
    .update(rawBody)
    .digest('hex');
  const a = Buffer.from(signature.trim().toLowerCase(), 'utf8');
  const b = Buffer.from(expected.toLowerCase(), 'utf8');
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

class GoSendAdapter implements DeliveryProviderAdapter {
  readonly provider = 'gosend' as const;
  readonly isLive =
    env.gosendBaseUrl.trim().length > 0 &&
    env.gosendClientId.trim().length > 0 &&
    env.gosendPassKey.trim().length > 0;

  async getQuote(
    input: DeliveryQuoteInput,
    baseFee: number,
  ): Promise<DeliveryQuoteResult> {
    if (!this.isLive) {
      return {
        provider: 'gosend',
        serviceName: 'GoSend Instant',
        shippingCost: input.freeShippingEligible ? 0 : baseFee,
        etaMinutesMin: 60,
        etaMinutesMax: 120,
        isMock: true,
        integrationStatus: 'DEVELOPMENT_MOCK',
      };
    }

    const res = await fetch(`${env.gosendBaseUrl}/v1/calculate-price`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Client-ID': env.gosendClientId,
        'Pass-Key': env.gosendPassKey,
      },
      body: JSON.stringify({
        destination_postal_code: input.destinationPostalCode,
        destination_city: input.destinationCity,
      }),
    });
    if (!res.ok) {
      throw new Error(`GoSend quote API error: HTTP ${res.status}`);
    }
    const body = (await res.json()) as { price: number };
    return {
      provider: 'gosend',
      serviceName: 'GoSend Instant',
      shippingCost: input.freeShippingEligible ? 0 : body.price,
      etaMinutesMin: 60,
      etaMinutesMax: 120,
      isMock: false,
      integrationStatus: 'LIVE',
    };
  }

  async dispatch(input: DeliveryDispatchInput): Promise<DeliveryDispatchResult> {
    if (!this.isLive) {
      return {
        trackingNumber: `GK-DEV-${input.orderNumber}`,
        courierName: 'GoSend Development Courier',
        courierPhone: '+62 811-0000-1111',
        status: 'BOOKED',
        isMock: true,
      };
    }

    const res = await fetch(`${env.gosendBaseUrl}/v1/booking`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Client-ID': env.gosendClientId,
        'Pass-Key': env.gosendPassKey,
      },
      body: JSON.stringify(input),
    });
    if (!res.ok) {
      throw new Error(`GoSend dispatch API error: HTTP ${res.status}`);
    }
    const body = (await res.json()) as {
      order_no: string;
      driver_name?: string;
      driver_phone?: string;
    };
    return {
      trackingNumber: body.order_no,
      courierName: body.driver_name ?? 'GoSend Courier',
      courierPhone: body.driver_phone ?? '',
      status: 'BOOKED',
      isMock: false,
    };
  }

  verifyWebhookSignature(rawBody: string, signature: string | undefined): boolean {
    return verifyHmac(env.gosendWebhookSecret, rawBody, signature);
  }
}

class GrabExpressAdapter implements DeliveryProviderAdapter {
  readonly provider = 'grabexpress' as const;
  readonly isLive =
    env.grabBaseUrl.trim().length > 0 &&
    env.grabClientId.trim().length > 0 &&
    env.grabClientSecret.trim().length > 0;

  async getQuote(
    input: DeliveryQuoteInput,
    baseFee: number,
  ): Promise<DeliveryQuoteResult> {
    if (!this.isLive) {
      return {
        provider: 'grabexpress',
        serviceName: 'GrabExpress Instant',
        shippingCost: input.freeShippingEligible ? 0 : baseFee,
        etaMinutesMin: 60,
        etaMinutesMax: 180,
        isMock: true,
        integrationStatus: 'DEVELOPMENT_MOCK',
      };
    }

    const res = await fetch(`${env.grabBaseUrl}/grabexpress/v1/deliveries/quotes`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Client-ID': env.grabClientId,
      },
      body: JSON.stringify({
        destination_postal_code: input.destinationPostalCode,
        destination_city: input.destinationCity,
      }),
    });
    if (!res.ok) {
      throw new Error(`GrabExpress quote API error: HTTP ${res.status}`);
    }
    const body = (await res.json()) as { amount: number };
    return {
      provider: 'grabexpress',
      serviceName: 'GrabExpress Instant',
      shippingCost: input.freeShippingEligible ? 0 : body.amount,
      etaMinutesMin: 60,
      etaMinutesMax: 180,
      isMock: false,
      integrationStatus: 'LIVE',
    };
  }

  async dispatch(input: DeliveryDispatchInput): Promise<DeliveryDispatchResult> {
    if (!this.isLive) {
      return {
        trackingNumber: `GE-DEV-${input.orderNumber}`,
        courierName: 'GrabExpress Development Courier',
        courierPhone: '+62 811-0000-2222',
        status: 'BOOKED',
        isMock: true,
      };
    }

    const res = await fetch(`${env.grabBaseUrl}/grabexpress/v1/deliveries`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Client-ID': env.grabClientId,
      },
      body: JSON.stringify(input),
    });
    if (!res.ok) {
      throw new Error(`GrabExpress dispatch API error: HTTP ${res.status}`);
    }
    const body = (await res.json()) as {
      deliveryID: string;
      courier?: { name?: string; phone?: string };
    };
    return {
      trackingNumber: body.deliveryID,
      courierName: body.courier?.name ?? 'GrabExpress Courier',
      courierPhone: body.courier?.phone ?? '',
      status: 'BOOKED',
      isMock: false,
    };
  }

  verifyWebhookSignature(rawBody: string, signature: string | undefined): boolean {
    return verifyHmac(env.grabWebhookSecret, rawBody, signature);
  }
}

export function getDeliveryAdapter(
  provider: DeliveryProviderCode,
): DeliveryProviderAdapter {
  return provider === 'grabexpress'
    ? new GrabExpressAdapter()
    : new GoSendAdapter();
}
