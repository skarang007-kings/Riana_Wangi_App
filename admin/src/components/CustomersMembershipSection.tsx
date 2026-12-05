import { useState } from 'react';
import { apiRequest } from '../api/client';
import { formatIdr, type AdminLang } from '../i18n';
import type { AdminCustomer, MembershipTierRow } from '../types';

export function CustomersMembershipSection({
  token,
  customers,
  tiers,
  lang,
  onReload,
}: {
  token: string;
  customers: AdminCustomer[];
  tiers: MembershipTierRow[];
  lang: AdminLang;
  onReload: () => Promise<void>;
}) {
  const [editingTier, setEditingTier] = useState<MembershipTierRow | null>(null);
  const [msg, setMsg] = useState('');

  async function saveTier(e: React.FormEvent) {
    e.preventDefault();
    if (!editingTier) return;
    await apiRequest(
      `/api/v1/admin/membership-tiers/${editingTier.id}`,
      {
        method: 'PATCH',
        body: JSON.stringify({
          minLifetimePoints: Number(editingTier.min_lifetime_points),
          minLifetimeSpend: Number(editingTier.min_lifetime_spend),
          discountPercent: Number(editingTier.discount_percent),
          pointMultiplier: Number(editingTier.point_multiplier),
          freeShipping: editingTier.free_shipping,
        }),
      },
      token,
    );
    setEditingTier(null);
    setMsg(lang === 'id' ? 'Aturan tier diperbarui.' : 'Tier updated.');
    await onReload();
  }

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      {msg && <div className="badge">{msg}</div>}

      <div className="card table-wrap">
        <h3 style={{ marginTop: 0 }}>Daftar Pelanggan</h3>
        <table>
          <thead>
            <tr>
              <th>Nama</th>
              <th>Email / Telepon</th>
              <th>Membership ID</th>
              <th>Tier</th>
              <th>Saldo Poin</th>
              <th>Total Belanja</th>
            </tr>
          </thead>
          <tbody>
            {customers.map((c) => (
              <tr key={c.id}>
                <td>
                  <strong>{c.name}</strong>
                </td>
                <td>
                  <div>{c.email}</div>
                  <div style={{ fontSize: 12, color: 'var(--text-secondary)' }}>
                    {c.phone ?? '-'}
                  </div>
                </td>
                <td>{c.membership_code ?? '-'}</td>
                <td>
                  <span className="badge">{c.membership_tier ?? 'REGULAR'}</span>
                </td>
                <td>{(c.current_points ?? 0).toLocaleString('id-ID')} pts</td>
                <td>{formatIdr(c.lifetime_spend ?? 0)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <div className="card table-wrap">
        <h3 style={{ marginTop: 0 }}>Konfigurasi Level Membership</h3>
        <table>
          <thead>
            <tr>
              <th>Tier</th>
              <th>Syarat Poin</th>
              <th>Syarat Belanja</th>
              <th>Diskon Member</th>
              <th>Multiplier Poin</th>
              <th>Gratis Ongkir</th>
              <th>Aksi</th>
            </tr>
          </thead>
          <tbody>
            {tiers.map((tier) => (
              <tr key={tier.id}>
                <td>
                  <strong>{tier.name_id}</strong>
                </td>
                <td>{tier.min_lifetime_points.toLocaleString('id-ID')}</td>
                <td>{formatIdr(tier.min_lifetime_spend)}</td>
                <td>{tier.discount_percent}%</td>
                <td>{tier.point_multiplier}x</td>
                <td>{tier.free_shipping ? 'Ya' : 'Tidak'}</td>
                <td>
                  <button className="btn" onClick={() => setEditingTier({ ...tier })}>
                    Edit
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {editingTier && (
        <form className="card" onSubmit={saveTier} style={{ display: 'grid', gap: 12 }}>
          <h4 style={{ margin: 0 }}>Edit Tier: {editingTier.code}</h4>
          <div className="grid-2">
            <label>
              Min. Poin
              <input
                className="input"
                type="number"
                value={editingTier.min_lifetime_points}
                onChange={(e) =>
                  setEditingTier({
                    ...editingTier,
                    min_lifetime_points: Number(e.target.value),
                  })
                }
              />
            </label>
            <label>
              Diskon (%)
              <input
                className="input"
                type="number"
                value={editingTier.discount_percent}
                onChange={(e) =>
                  setEditingTier({
                    ...editingTier,
                    discount_percent: Number(e.target.value),
                  })
                }
              />
            </label>
            <label>
              Multiplier Poin
              <input
                className="input"
                type="number"
                step="0.1"
                value={editingTier.point_multiplier}
                onChange={(e) =>
                  setEditingTier({
                    ...editingTier,
                    point_multiplier: Number(e.target.value),
                  })
                }
              />
            </label>
            <label style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
              <input
                type="checkbox"
                checked={editingTier.free_shipping}
                onChange={(e) =>
                  setEditingTier({
                    ...editingTier,
                    free_shipping: e.target.checked,
                  })
                }
              />
              Gratis Ongkir
            </label>
          </div>
          <div style={{ display: 'flex', gap: 8 }}>
            <button type="submit" className="btn btn-primary">
              Simpan
            </button>
            <button
              type="button"
              className="btn"
              onClick={() => setEditingTier(null)}
            >
              Batal
            </button>
          </div>
        </form>
      )}
    </div>
  );
}
