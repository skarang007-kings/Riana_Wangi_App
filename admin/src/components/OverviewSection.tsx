import { copy, formatIdr, type AdminLang } from '../i18n';
import type { ReportSummary } from '../types';

export function OverviewSection({
  summary,
  lang,
}: {
  summary: ReportSummary | null;
  lang: AdminLang;
}) {
  const t = copy[lang];
  if (!summary) return <div className="card">Loading...</div>;

  return (
    <div>
      <div className="kpi-grid">
        <div className="card">
          <div style={{ color: 'var(--text-secondary)', fontSize: 13 }}>
            {t.totalSales}
          </div>
          <div className="kpi-value" style={{ color: 'var(--primary-green)' }}>
            {formatIdr(summary.totalSales)}
          </div>
        </div>
        <div className="card">
          <div style={{ color: 'var(--text-secondary)', fontSize: 13 }}>
            {t.totalOrders}
          </div>
          <div className="kpi-value">{summary.totalTransactions}</div>
        </div>
        <div className="card">
          <div style={{ color: 'var(--text-secondary)', fontSize: 13 }}>
            {t.totalCustomers}
          </div>
          <div className="kpi-value">{summary.totalCustomers}</div>
        </div>
        <div className="card">
          <div style={{ color: 'var(--text-secondary)', fontSize: 13 }}>
            {t.pointsRedeemed}
          </div>
          <div className="kpi-value">{summary.pointsRedeemed.toLocaleString('id-ID')} pts</div>
        </div>
      </div>

      <div className="grid-2">
        <div className="card">
          <h3 style={{ marginTop: 0 }}>{t.topProducts}</h3>
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Produk</th>
                  <th>Terjual</th>
                  <th>Omzet</th>
                </tr>
              </thead>
              <tbody>
                {summary.topProducts.length === 0 ? (
                  <tr>
                    <td colSpan={3} style={{ color: 'var(--text-secondary)' }}>
                      Belum ada transaksi tercatat.
                    </td>
                  </tr>
                ) : (
                  summary.topProducts.map((p) => (
                    <tr key={p.productId}>
                      <td>{p.nameId}</td>
                      <td>{p.unitsSold}</td>
                      <td>{formatIdr(p.revenue)}</td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
        </div>

        <div className="card">
          <h3 style={{ marginTop: 0 }}>{t.membershipMix}</h3>
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Tier</th>
                  <th>Member</th>
                </tr>
              </thead>
              <tbody>
                {summary.membershipBreakdown.map((m) => (
                  <tr key={m.tier}>
                    <td>
                      <span className="badge">{m.tier}</span>
                    </td>
                    <td>{m.count}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </div>
  );
}
