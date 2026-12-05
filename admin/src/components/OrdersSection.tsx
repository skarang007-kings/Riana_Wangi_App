import { useState } from 'react';
import { apiRequest } from '../api/client';
import { copy, formatIdr, type AdminLang } from '../i18n';
import type { AdminDelivery, AdminOrder } from '../types';

const ORDER_STATUSES = [
  'WAITING_PAYMENT',
  'PAID',
  'PROCESSING',
  'READY_TO_SHIP',
  'OUT_FOR_DELIVERY',
  'COMPLETED',
  'CANCELLED',
  'EXPIRED',
];

export function OrdersSection({
  token,
  orders,
  deliveries,
  lang,
  onReload,
}: {
  token: string;
  orders: AdminOrder[];
  deliveries: AdminDelivery[];
  lang: AdminLang;
  onReload: () => Promise<void>;
}) {
  const t = copy[lang];
  const [statusFilter, setStatusFilter] = useState('ALL');
  const [errorMsg, setErrorMsg] = useState('');

  const filtered =
    statusFilter === 'ALL'
      ? orders
      : orders.filter((o) => o.status === statusFilter);

  async function updateStatus(orderId: string, status: string) {
    setErrorMsg('');
    try {
      await apiRequest(
        `/api/v1/admin/orders/${orderId}/status`,
        { method: 'PATCH', body: JSON.stringify({ status }) },
        token,
      );
      await onReload();
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : 'Failed to update status');
    }
  }

  async function dispatchOrder(orderId: string) {
    setErrorMsg('');
    try {
      await apiRequest(
        '/api/v1/deliveries/dispatch',
        { method: 'POST', body: JSON.stringify({ orderId }) },
        token,
      );
      await onReload();
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : 'Dispatch failed');
    }
  }

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div className="card" style={{ display: 'flex', flexWrap: 'wrap', gap: 12, justifyContent: 'space-between', alignItems: 'center' }}>
        <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
          <label style={{ fontSize: 13, fontWeight: 600 }}>Status:</label>
          <select
            className="select"
            style={{ width: 210 }}
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
          >
            <option value="ALL">Semua / All</option>
            {ORDER_STATUSES.map((s) => (
              <option key={s} value={s}>
                {s}
              </option>
            ))}
          </select>
        </div>
        <span className="badge badge-warn">{t.devMockNotice}</span>
      </div>

      {errorMsg && (
        <div className="badge badge-danger" style={{ padding: '10px 14px' }}>
          {errorMsg}
        </div>
      )}

      <div className="card table-wrap">
        <h3 style={{ marginTop: 0 }}>Pesanan</h3>
        <table>
          <thead>
            <tr>
              <th>No. Pesanan</th>
              <th>Pelanggan</th>
              <th>Total</th>
              <th>Kurir</th>
              <th>Status</th>
              <th>Aksi</th>
            </tr>
          </thead>
          <tbody>
            {filtered.length === 0 ? (
              <tr>
                <td colSpan={6} style={{ color: 'var(--text-secondary)' }}>
                  Belum ada pesanan.
                </td>
              </tr>
            ) : (
              filtered.map((o) => (
                <tr key={o.id}>
                  <td>
                    <strong>{o.order_number}</strong>
                  </td>
                  <td>
                    <div>{o.customer_name}</div>
                    <div style={{ fontSize: 12, color: 'var(--text-secondary)' }}>
                      {o.customer_email}
                    </div>
                  </td>
                  <td>{formatIdr(o.total_amount)}</td>
                  <td>{o.courier_code.toUpperCase()}</td>
                  <td>
                    <select
                      className="select"
                      value={o.status}
                      onChange={(e) => updateStatus(o.id, e.target.value)}
                    >
                      {ORDER_STATUSES.map((s) => (
                        <option key={s} value={s}>
                          {s}
                        </option>
                      ))}
                    </select>
                  </td>
                  <td>
                    {['PAID', 'PROCESSING', 'READY_TO_SHIP'].includes(o.status) && (
                      <button
                        className="btn btn-primary"
                        onClick={() => dispatchOrder(o.id)}
                      >
                        {t.dispatchCourier}
                      </button>
                    )}
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      <div className="card table-wrap">
        <h3 style={{ marginTop: 0 }}>Status Pengiriman (GoSend & GrabExpress)</h3>
        <table>
          <thead>
            <tr>
              <th>Order</th>
              <th>Layanan</th>
              <th>Resi / Tracking</th>
              <th>Status</th>
              <th>Mode</th>
            </tr>
          </thead>
          <tbody>
            {deliveries.length === 0 ? (
              <tr>
                <td colSpan={5} style={{ color: 'var(--text-secondary)' }}>
                  Belum ada data pengiriman.
                </td>
              </tr>
            ) : (
              deliveries.map((d) => (
                <tr key={d.id}>
                  <td>{d.order_number}</td>
                  <td>{d.service_name}</td>
                  <td>{d.tracking_number ?? '-'}</td>
                  <td>
                    <span className="badge">{d.status}</span>
                  </td>
                  <td>
                    <span className={d.is_mock ? 'badge badge-warn' : 'badge'}>
                      {d.is_mock ? 'Development Mock' : 'Live API'}
                    </span>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
