import { useState } from 'react';
import { apiRequest } from '../api/client';
import { copy, formatIdr, type AdminLang } from '../i18n';
import type { AuditLogRow, PointRules, VoucherRow } from '../types';

export function VouchersSection({
  token,
  vouchers,
  lang,
  onReload,
}: {
  token: string;
  vouchers: VoucherRow[];
  lang: AdminLang;
  onReload: () => Promise<void>;
}) {
  const t = copy[lang];
  const [code, setCode] = useState('');
  const [titleId, setTitleId] = useState('');
  const [discountType, setDiscountType] = useState<'PERCENT' | 'FIXED'>('PERCENT');
  const [discountValue, setDiscountValue] = useState('10');
  const [minSubtotal, setMinSubtotal] = useState('100000');

  async function handleCreate(e: React.FormEvent) {
    e.preventDefault();
    await apiRequest(
      '/api/v1/admin/vouchers',
      {
        method: 'POST',
        body: JSON.stringify({
          code,
          titleId,
          titleEn: titleId,
          discountType,
          discountValue: Number(discountValue),
          minSubtotal: Number(minSubtotal),
        }),
      },
      token,
    );
    setCode('');
    setTitleId('');
    await onReload();
  }

  async function toggleVoucher(id: string) {
    await apiRequest(
      `/api/v1/admin/vouchers/${id}/toggle`,
      { method: 'PATCH' },
      token,
    );
    await onReload();
  }

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <form className="card" onSubmit={handleCreate} style={{ display: 'grid', gap: 12 }}>
        <h3 style={{ margin: 0 }}>{t.createVoucher}</h3>
        <div className="grid-2">
          <input
            className="input"
            required
            placeholder="Kode (cth: HARUM10)"
            value={code}
            onChange={(e) => setCode(e.target.value)}
          />
          <input
            className="input"
            required
            placeholder="Judul Voucher"
            value={titleId}
            onChange={(e) => setTitleId(e.target.value)}
          />
          <select
            className="select"
            value={discountType}
            onChange={(e) => setDiscountType(e.target.value as 'PERCENT' | 'FIXED')}
          >
            <option value="PERCENT">Persen (%)</option>
            <option value="FIXED">Nominal (IDR)</option>
          </select>
          <input
            className="input"
            type="number"
            required
            placeholder="Nilai Diskon"
            value={discountValue}
            onChange={(e) => setDiscountValue(e.target.value)}
          />
          <input
            className="input"
            type="number"
            required
            placeholder="Min. Belanja"
            value={minSubtotal}
            onChange={(e) => setMinSubtotal(e.target.value)}
          />
        </div>
        <div>
          <button type="submit" className="btn btn-primary">
            {t.save}
          </button>
        </div>
      </form>

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Kode</th>
              <th>Judul</th>
              <th>Diskon</th>
              <th>Min. Belanja</th>
              <th>Dipakai</th>
              <th>Status</th>
            </tr>
          </thead>
          <tbody>
            {vouchers.map((v) => (
              <tr key={v.id}>
                <td>
                  <strong>{v.code}</strong>
                </td>
                <td>{v.title_id}</td>
                <td>
                  {v.discount_type === 'PERCENT'
                    ? `${v.discount_value}%`
                    : formatIdr(v.discount_value)}
                </td>
                <td>{formatIdr(v.min_subtotal)}</td>
                <td>{v.used_count}</td>
                <td>
                  <button className="btn" onClick={() => toggleVoucher(v.id)}>
                    {v.is_active ? 'Aktif' : 'Nonaktif'}
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

export function SettingsAuditSection({
  token,
  pointRules,
  auditLogs,
  isSuperAdmin,
  onReload,
}: {
  token: string;
  pointRules: PointRules | null;
  auditLogs: AuditLogRow[];
  isSuperAdmin: boolean;
  onReload: () => Promise<void>;
}) {
  const [rules, setRules] = useState<PointRules>(
    pointRules ?? {
      idrPerPointEarned: 10000,
      pointRedeemValueIdr: 100,
      maxRedeemPercentOfSubtotal: 30,
      pointExpiryDays: 365,
      allowPointRedemption: true,
    },
  );
  const [savedMsg, setSavedMsg] = useState('');

  async function saveRules(e: React.FormEvent) {
    e.preventDefault();
    await apiRequest(
      '/api/v1/admin/settings/point-rules',
      { method: 'PATCH', body: JSON.stringify(rules) },
      token,
    );
    setSavedMsg('Aturan poin berhasil disimpan.');
    await onReload();
  }

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <form className="card" onSubmit={saveRules} style={{ display: 'grid', gap: 12 }}>
        <h3 style={{ marginTop: 0 }}>Pengaturan Loyalty Point</h3>
        {savedMsg && <div className="badge">{savedMsg}</div>}
        <div className="grid-2">
          <label>
            Belanja per 1 Poin (IDR)
            <input
              className="input"
              type="number"
              value={rules.idrPerPointEarned}
              onChange={(e) =>
                setRules({ ...rules, idrPerPointEarned: Number(e.target.value) })
              }
            />
          </label>
          <label>
            Nilai Tukar 1 Poin (IDR)
            <input
              className="input"
              type="number"
              value={rules.pointRedeemValueIdr}
              onChange={(e) =>
                setRules({ ...rules, pointRedeemValueIdr: Number(e.target.value) })
              }
            />
          </label>
          <label>
            Maks. Potongan Poin (% Subtotal)
            <input
              className="input"
              type="number"
              value={rules.maxRedeemPercentOfSubtotal}
              onChange={(e) =>
                setRules({
                  ...rules,
                  maxRedeemPercentOfSubtotal: Number(e.target.value),
                })
              }
            />
          </label>
          <label>
            Masa Berlaku Poin (Hari)
            <input
              className="input"
              type="number"
              value={rules.pointExpiryDays}
              onChange={(e) =>
                setRules({ ...rules, pointExpiryDays: Number(e.target.value) })
              }
            />
          </label>
        </div>
        <div>
          <button type="submit" className="btn btn-primary" disabled={!isSuperAdmin}>
            Simpan Aturan Poin
          </button>
        </div>
      </form>

      {isSuperAdmin && (
        <div className="card table-wrap">
          <h3 style={{ marginTop: 0 }}>Audit Log Keamanan</h3>
          <table>
            <thead>
              <tr>
                <th>Waktu</th>
                <th>Aksi</th>
                <th>Entitas</th>
                <th>ID</th>
              </tr>
            </thead>
            <tbody>
              {auditLogs.map((log) => (
                <tr key={log.id}>
                  <td>{new Date(log.created_at).toLocaleString('id-ID')}</td>
                  <td>
                    <span className="badge">{log.action}</span>
                  </td>
                  <td>{log.entity_type}</td>
                  <td style={{ fontFamily: 'monospace', fontSize: 12 }}>
                    {log.entity_id ?? '-'}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
