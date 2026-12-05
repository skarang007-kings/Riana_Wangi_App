import { Star, Trash2, Video } from 'lucide-react';
import { API_BASE, apiRequest } from '../api/client';
import type { AdminLang } from '../i18n';
import type { AdminReviewRow } from '../types';

export function ReviewsSection({
  token,
  reviews,
  lang,
  isSuperAdmin,
  onReload,
}: {
  token: string;
  reviews: AdminReviewRow[];
  lang: AdminLang;
  isSuperAdmin: boolean;
  onReload: () => Promise<void>;
}) {
  async function handleDelete(id: string) {
    await apiRequest(
      `/api/v1/admin/reviews/${id}`,
      { method: 'DELETE' },
      token,
    );
    await onReload();
  }

  function resolveUrl(url: string): string {
    if (url.startsWith('/uploads/')) return `${API_BASE}${url}`;
    return url;
  }

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div className="card">
        <h3 style={{ margin: '0 0 6px' }}>
          {lang === 'id' ? 'Penilaian Konsumen Terverifikasi' : 'Verified Buyer Product Reviews'}
        </h3>
        <p style={{ margin: 0, fontSize: 13, color: 'var(--text-secondary)' }}>
          {lang === 'id'
            ? 'Hanya konsumen yang telah membeli produk yang dapat mengirim rating, foto, dan video (maks. 10 detik).'
            : 'Only verified buyers can submit ratings, photos, and videos (max 10 seconds).'}
        </p>
      </div>

      <div className="card table-wrap">
        {reviews.length === 0 ? (
          <p style={{ margin: 0, color: 'var(--text-secondary)', fontSize: 13.5 }}>
            {lang === 'id'
              ? 'Belum ada ulasan konsumen pada database.'
              : 'No customer reviews in database yet.'}
          </p>
        ) : (
          <table>
            <thead>
              <tr>
                <th>{lang === 'id' ? 'Produk' : 'Product'}</th>
                <th>{lang === 'id' ? 'Konsumen' : 'Customer'}</th>
                <th>Rating</th>
                <th>{lang === 'id' ? 'Ulasan & Media' : 'Comment & Media'}</th>
                {isSuperAdmin && <th>{lang === 'id' ? 'Aksi' : 'Action'}</th>}
              </tr>
            </thead>
            <tbody>
              {reviews.map((r) => (
                <tr key={r.id}>
                  <td>
                    <strong>{lang === 'id' ? r.productNameId : r.productNameEn}</strong>
                  </td>
                  <td>
                    <div style={{ fontWeight: 600 }}>{r.authorName}</div>
                    <div style={{ fontSize: 12, color: 'var(--text-secondary)' }}>
                      {r.authorEmail}
                    </div>
                    {r.verifiedPurchase && (
                      <span className="badge" style={{ marginTop: 4 }}>
                        {lang === 'id' ? 'Pembeli Terverifikasi' : 'Verified Buyer'}
                      </span>
                    )}
                  </td>
                  <td>
                    <div style={{ display: 'inline-flex', alignItems: 'center', gap: 4, fontWeight: 700 }}>
                      <Star size={14} fill="#f59e0b" color="#f59e0b" />
                      {r.rating}/5
                    </div>
                  </td>
                  <td>
                    <p style={{ margin: '0 0 8px', maxWidth: 420 }}>{r.comment}</p>
                    {r.media.length > 0 && (
                      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
                        {r.media.map((m, i) =>
                          m.type === 'video' ? (
                            <a
                              key={i}
                              href={resolveUrl(m.url)}
                              target="_blank"
                              rel="noreferrer"
                              className="badge"
                              style={{ gap: 5, textDecoration: 'none' }}
                            >
                              <Video size={13} />
                              Video ({m.durationSeconds ?? 10}s)
                            </a>
                          ) : (
                            <a
                              key={i}
                              href={resolveUrl(m.url)}
                              target="_blank"
                              rel="noreferrer"
                            >
                              <img
                                src={resolveUrl(m.url)}
                                alt="Review media"
                                style={{
                                  width: 48,
                                  height: 48,
                                  objectFit: 'cover',
                                  borderRadius: 8,
                                  border: '1px solid var(--border)',
                                }}
                              />
                            </a>
                          ),
                        )}
                      </div>
                    )}
                  </td>
                  {isSuperAdmin && (
                    <td>
                      <button
                        className="btn btn-danger"
                        onClick={() => void handleDelete(r.id)}
                        title={lang === 'id' ? 'Hapus ulasan' : 'Delete review'}
                      >
                        <Trash2 size={14} />
                      </button>
                    </td>
                  )}
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </div>
  );
}
