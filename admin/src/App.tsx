import { useCallback, useEffect, useState } from 'react';
import {
  BarChart3,
  LogOut,
  Menu,
  MessageSquareHeart,
  Package,
  RefreshCw,
  Settings,
  ShoppingBag,
  TicketPercent,
  Users,
} from 'lucide-react';
import { API_BASE, apiRequest, type AdminSession } from './api/client';
import { CustomersMembershipSection } from './components/CustomersMembershipSection';
import { OrdersSection } from './components/OrdersSection';
import { OverviewSection } from './components/OverviewSection';
import { ProductsSection } from './components/ProductsSection';
import { ReviewsSection } from './components/ReviewsSection';
import {
  SettingsAuditSection,
  VouchersSection,
} from './components/PromotionsSettingsSection';
import { copy, type AdminLang } from './i18n';
import type {
  AdminCategory,
  AdminCustomer,
  AdminDelivery,
  AdminOrder,
  AdminProduct,
  AdminReviewRow,
  AuditLogRow,
  MembershipTierRow,
  PointRules,
  ReportSummary,
  VoucherRow,
} from './types';

type NavTab =
  | 'overview'
  | 'products'
  | 'reviews'
  | 'orders'
  | 'customers'
  | 'promotions'
  | 'settings';

export function App() {
  const [lang, setLang] = useState<AdminLang>('id');
  const [session, setSession] = useState<AdminSession | null>(() => {
    const raw = localStorage.getItem('rw_admin_session');
    return raw ? (JSON.parse(raw) as AdminSession) : null;
  });
  const [tab, setTab] = useState<NavTab>('overview');
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [email, setEmail] = useState('admin@rianawangi.id');
  const [password, setPassword] = useState('');
  const [authError, setAuthError] = useState('');
  const [loadError, setLoadError] = useState('');

  const [summary, setSummary] = useState<ReportSummary | null>(null);
  const [products, setProducts] = useState<AdminProduct[]>([]);
  const [categories, setCategories] = useState<AdminCategory[]>([]);
  const [orders, setOrders] = useState<AdminOrder[]>([]);
  const [deliveries, setDeliveries] = useState<AdminDelivery[]>([]);
  const [customers, setCustomers] = useState<AdminCustomer[]>([]);
  const [tiers, setTiers] = useState<MembershipTierRow[]>([]);
  const [pointRules, setPointRules] = useState<PointRules | null>(null);
  const [vouchers, setVouchers] = useState<VoucherRow[]>([]);
  const [reviews, setReviews] = useState<AdminReviewRow[]>([]);
  const [auditLogs, setAuditLogs] = useState<AuditLogRow[]>([]);

  const t = copy[lang];

  const loadDashboard = useCallback(async () => {
    if (!session) return;
    setLoadError('');
    try {
      const token = session.accessToken;
      const [
        summaryRes,
        catsRes,
        prodsRes,
        ordersRes,
        delivRes,
        custRes,
        tiersRes,
        rulesRes,
        vouchersRes,
        reviewsRes,
      ] = await Promise.all([
        apiRequest<ReportSummary>('/api/v1/admin/reports/summary', {}, token),
        apiRequest<{ categories: AdminCategory[] }>('/api/v1/categories'),
        apiRequest<{ products: AdminProduct[] }>('/api/v1/products?limit=50'),
        apiRequest<{ orders: AdminOrder[] }>('/api/v1/admin/orders', {}, token),
        apiRequest<{ deliveries: AdminDelivery[] }>(
          '/api/v1/admin/deliveries',
          {},
          token,
        ),
        apiRequest<{ customers: AdminCustomer[] }>(
          '/api/v1/admin/customers',
          {},
          token,
        ),
        apiRequest<{ tiers: MembershipTierRow[] }>(
          '/api/v1/admin/membership-tiers',
          {},
          token,
        ),
        apiRequest<{ pointRules: PointRules }>(
          '/api/v1/admin/settings/point-rules',
          {},
          token,
        ),
        apiRequest<{ vouchers: VoucherRow[] }>(
          '/api/v1/admin/vouchers',
          {},
          token,
        ),
        apiRequest<{ reviews: AdminReviewRow[] }>(
          '/api/v1/admin/reviews',
          {},
          token,
        ),
      ]);

      setSummary(summaryRes);
      setCategories(catsRes.categories);
      setProducts(prodsRes.products);
      setOrders(ordersRes.orders);
      setDeliveries(delivRes.deliveries);
      setCustomers(custRes.customers);
      setTiers(tiersRes.tiers);
      setPointRules(rulesRes.pointRules);
      setVouchers(vouchersRes.vouchers);
      setReviews(reviewsRes.reviews);

      if (session.user.role === 'admin') {
        const logsRes = await apiRequest<{ auditLogs: AuditLogRow[] }>(
          '/api/v1/admin/audit-logs',
          {},
          token,
        );
        setAuditLogs(logsRes.auditLogs);
      }
    } catch (err) {
      setLoadError(
        err instanceof Error
          ? `${err.message} (API: ${API_BASE})`
          : 'Failed to reach backend API',
      );
    }
  }, [session]);

  useEffect(() => {
    void loadDashboard();
  }, [loadDashboard]);

  async function handleLogin(e: React.FormEvent) {
    e.preventDefault();
    setAuthError('');
    try {
      const res = await apiRequest<AdminSession>('/api/v1/auth/login', {
        method: 'POST',
        body: JSON.stringify({ email, password }),
      });
      if (res.user.role !== 'admin' && res.user.role !== 'staff') {
        setAuthError(t.roleError);
        return;
      }
      localStorage.setItem('rw_admin_session', JSON.stringify(res));
      setSession(res);
    } catch (err) {
      setAuthError(err instanceof Error ? err.message : 'Login failed');
    }
  }

  function handleLogout() {
    localStorage.removeItem('rw_admin_session');
    setSession(null);
  }

  if (!session) {
    return (
      <div
        style={{
          minHeight: '100vh',
          display: 'grid',
          placeItems: 'center',
          padding: 20,
        }}
      >
        <form
          className="card"
          onSubmit={handleLogin}
          style={{ width: '100%', maxWidth: 420, display: 'grid', gap: 14 }}
        >
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12 }}>
            <img
              src="/riana-logo.png"
              alt="Riana Wangi Parfum Collection"
              style={{ height: 46, width: 'auto', maxWidth: 200, objectFit: 'contain' }}
            />
            <span className="badge">{t.adminTitle}</span>
          </div>

          <h2 style={{ margin: '6px 0 0', fontSize: 20 }}>{t.signInHeading}</h2>
          <p style={{ margin: 0, fontSize: 13.5, color: 'var(--text-secondary)' }}>
            {t.signInSub}
          </p>

          {authError && (
            <div className="badge badge-danger" style={{ padding: '10px 12px' }}>
              {authError}
            </div>
          )}

          <label style={{ fontSize: 13, fontWeight: 600 }}>
            {t.email}
            <input
              className="input"
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />
          </label>
          <label style={{ fontSize: 13, fontWeight: 600 }}>
            {t.password}
            <input
              className="input"
              type="password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
            />
          </label>

          <button type="submit" className="btn btn-primary" style={{ padding: 12 }}>
            {t.signIn}
          </button>

          <div style={{ fontSize: 11.5, color: 'var(--text-secondary)' }}>
            API Endpoint: <code>{API_BASE}</code>
          </div>
        </form>
      </div>
    );
  }

  const navItems: Array<{ id: NavTab; label: string; icon: React.ReactNode }> = [
    { id: 'overview', label: t.navOverview, icon: <BarChart3 size={18} /> },
    { id: 'products', label: t.navProducts, icon: <Package size={18} /> },
    { id: 'reviews', label: t.navReviews, icon: <MessageSquareHeart size={18} /> },
    { id: 'orders', label: t.navOrders, icon: <ShoppingBag size={18} /> },
    { id: 'customers', label: t.navCustomers, icon: <Users size={18} /> },
    { id: 'promotions', label: t.navPromotions, icon: <TicketPercent size={18} /> },
    { id: 'settings', label: t.navSettings, icon: <Settings size={18} /> },
  ];

  return (
    <div className="layout">
      <aside className={`sidebar ${sidebarOpen ? 'open' : ''}`}>
        <div className="brand-mark" style={{ flexDirection: 'column', alignItems: 'flex-start', gap: 6 }}>
          <img
            src="/riana-logo.png"
            alt="Riana Wangi Parfum Collection"
            style={{ height: 42, width: 'auto', maxWidth: '100%', objectFit: 'contain' }}
          />
          <div style={{ fontSize: 11.5, color: 'var(--text-secondary)', fontWeight: 600 }}>
            {t.adminTitle} • {session.user.role.toUpperCase()}
          </div>
        </div>

        {navItems.map((item) => (
          <button
            key={item.id}
            className={`nav-item ${tab === item.id ? 'active' : ''}`}
            onClick={() => {
              setTab(item.id);
              setSidebarOpen(false);
            }}
          >
            {item.icon}
            {item.label}
          </button>
        ))}

        <div style={{ marginTop: 'auto', paddingTop: 12, borderTop: '1px solid var(--border)' }}>
          <button className="nav-item" style={{ width: '100%' }} onClick={handleLogout}>
            <LogOut size={18} />
            {t.logout}
          </button>
        </div>
      </aside>

      <div className="main-area">
        <header className="topbar">
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <button
              className="btn mobile-menu-btn"
              onClick={() => setSidebarOpen((o) => !o)}
            >
              <Menu size={18} />
            </button>
            <strong>{navItems.find((n) => n.id === tab)?.label}</strong>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <button
              className="btn"
              onClick={() => setLang((l) => (l === 'id' ? 'en' : 'id'))}
            >
              {lang === 'id' ? 'ID' : 'EN'}
            </button>
            <button className="btn" onClick={() => void loadDashboard()}>
              <RefreshCw size={15} />
              {t.refresh}
            </button>
          </div>
        </header>

        <main className="content">
          {loadError && (
            <div className="badge badge-danger" style={{ padding: '12px 16px', marginBottom: 16 }}>
              {loadError}
            </div>
          )}

          <div key={tab} className="tab-transition">
            {tab === 'overview' && <OverviewSection summary={summary} lang={lang} />}
            {tab === 'products' && (
              <ProductsSection
                token={session.accessToken}
                products={products}
                categories={categories}
                lang={lang}
                onReload={loadDashboard}
              />
            )}
            {tab === 'reviews' && (
              <ReviewsSection
                token={session.accessToken}
                reviews={reviews}
                lang={lang}
                isSuperAdmin={session.user.role === 'admin'}
                onReload={loadDashboard}
              />
            )}
            {tab === 'orders' && (
              <OrdersSection
                token={session.accessToken}
                orders={orders}
                deliveries={deliveries}
                lang={lang}
                onReload={loadDashboard}
              />
            )}
            {tab === 'customers' && (
              <CustomersMembershipSection
                token={session.accessToken}
                customers={customers}
                tiers={tiers}
                lang={lang}
                onReload={loadDashboard}
              />
            )}
            {tab === 'promotions' && (
              <VouchersSection
                token={session.accessToken}
                vouchers={vouchers}
                lang={lang}
                onReload={loadDashboard}
              />
            )}
            {tab === 'settings' && (
              <SettingsAuditSection
                token={session.accessToken}
                pointRules={pointRules}
                auditLogs={auditLogs}
                isSuperAdmin={session.user.role === 'admin'}
                onReload={loadDashboard}
              />
            )}
          </div>
        </main>
      </div>
    </div>
  );
}
