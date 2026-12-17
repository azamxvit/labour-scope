import { Outlet, NavLink, useNavigate, useLocation } from 'react-router-dom';
import { motion, AnimatePresence } from 'framer-motion';
import { useAuth } from '../services/AuthContext';
import {
  LayoutDashboard, User, LogOut, Menu, X, ChevronsLeft, Search, Bell
} from 'lucide-react';
import { useState, useEffect } from 'react';

const navItems = [
  { to: '/dashboard', icon: LayoutDashboard, label: 'Дашборд' },
  { to: '/profile', icon: User, label: 'Профиль' },
];

const pageTitles = {
  '/dashboard': 'Дашборд',
  '/profile': 'Профиль',
};

function initials(user) {
  const source = user?.full_name || user?.username || '';
  const parts = source.trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return '—';
  if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

export default function Layout() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [collapsed, setCollapsed] = useState(false);
  const [mobileOpen, setMobileOpen] = useState(false);
  const [isMobile, setIsMobile] = useState(window.innerWidth <= 768);

  useEffect(() => {
    const onResize = () => {
      const mobile = window.innerWidth <= 768;
      setIsMobile(mobile);
      if (mobile) { setCollapsed(true); setMobileOpen(false); }
    };
    window.addEventListener('resize', onResize);
    onResize();
    return () => window.removeEventListener('resize', onResize);
  }, []);

  useEffect(() => { setMobileOpen(false); }, [location.pathname]);

  const handleLogout = () => { logout(); navigate('/login'); };

  const sidebarW = isMobile ? 264 : (collapsed ? 76 : 264);
  const compact = collapsed && !isMobile;
  const title = pageTitles[location.pathname] || 'SkillScope';

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      {/* Mobile overlay */}
      <AnimatePresence>
        {mobileOpen && isMobile && (
          <motion.div
            initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }}
            onClick={() => setMobileOpen(false)}
            style={{ position: 'fixed', inset: 0, background: 'rgba(23,26,35,0.35)', zIndex: 998 }}
          />
        )}
      </AnimatePresence>

      {/* Sidebar */}
      <motion.aside
        animate={{ x: isMobile ? (mobileOpen ? 0 : -280) : 0, width: sidebarW }}
        transition={{ duration: 0.22 }}
        style={{
          position: 'fixed', top: 0, left: 0, height: '100vh',
          background: 'var(--bg-card)', borderRight: '1px solid var(--border)',
          zIndex: 999, display: 'flex', flexDirection: 'column',
          width: sidebarW, overflow: 'hidden',
        }}
      >
        {/* Logo */}
        <div style={{
          padding: compact ? '20px 0' : '20px 18px',
          borderBottom: '1px solid var(--border)',
          display: 'flex', alignItems: 'center',
          justifyContent: compact ? 'center' : 'space-between',
          gap: 10, minHeight: 73,
        }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <div style={{
              display: 'flex', alignItems: 'center', justifyContent: 'center',
              width: 36, height: 36, borderRadius: '50%',
              background: 'var(--accent)', color: '#fff',
              fontSize: '0.82rem', fontWeight: 700, letterSpacing: '-0.02em',
              flexShrink: 0,
            }}>
              SS
            </div>
            {!compact && (
              <span style={{ fontSize: '1.1rem', fontWeight: 700, letterSpacing: '-0.02em' }}>
                SkillScope
              </span>
            )}
          </div>
          {isMobile ? (
            <button className="btn-icon" onClick={() => setMobileOpen(false)}>
              <X size={18} />
            </button>
          ) : !compact && (
            <button className="btn-icon" onClick={() => setCollapsed(true)} title="Свернуть">
              <ChevronsLeft size={18} />
            </button>
          )}
        </div>

        {/* Search */}
        {!compact && (
          <div style={{ padding: '16px 16px 8px' }}>
            <div className="search-box">
              <Search size={16} />
              <input placeholder="Поиск..." />
              <span className="kbd-group">
                <span className="kbd">⌘</span>
                <span className="kbd">K</span>
              </span>
            </div>
          </div>
        )}

        {/* Nav */}
        <nav style={{ flex: 1, padding: compact ? '16px 12px' : '8px 12px', overflowY: 'auto' }}>
          {navItems.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              title={compact ? item.label : undefined}
              className={({ isActive }) => `nav-item${isActive ? ' is-active' : ''}`}
              style={compact ? { justifyContent: 'center', padding: '11px 0' } : undefined}
            >
              <item.icon size={19} strokeWidth={2} />
              {!compact && <span>{item.label}</span>}
            </NavLink>
          ))}

          {compact && (
            <button
              className="nav-item"
              onClick={() => setCollapsed(false)}
              title="Развернуть"
              style={{ justifyContent: 'center', padding: '11px 0', width: '100%', background: 'none', border: 'none' }}
            >
              <ChevronsLeft size={18} style={{ transform: 'rotate(180deg)' }} />
            </button>
          )}
        </nav>

        {/* Logout */}
        <div style={{ padding: compact ? '14px 12px' : '14px 16px', borderTop: '1px solid var(--border)' }}>
          <button
            onClick={handleLogout}
            title={compact ? 'Выйти' : undefined}
            style={{
              display: 'flex', alignItems: 'center', gap: 10,
              justifyContent: compact ? 'center' : 'flex-start',
              width: '100%', padding: '10px 12px', background: 'none',
              border: 'none', borderRadius: 'var(--radius-sm)',
              color: 'var(--text-secondary)', fontSize: '0.9rem', fontWeight: 500,
              transition: 'background 0.15s, color 0.15s',
            }}
            onMouseOver={(e) => { e.currentTarget.style.background = 'var(--danger-soft)'; e.currentTarget.style.color = 'var(--danger)'; }}
            onMouseOut={(e) => { e.currentTarget.style.background = 'none'; e.currentTarget.style.color = 'var(--text-secondary)'; }}
          >
            <LogOut size={18} />{!compact && 'Выйти'}
          </button>
        </div>
      </motion.aside>

      {/* Main */}
      <motion.main
        animate={{ marginLeft: isMobile ? 0 : sidebarW }}
        transition={{ duration: 0.22 }}
        style={{ flex: 1, minHeight: '100vh', width: '100%' }}
      >
        {/* Top bar */}
        <header style={{
          display: 'flex', alignItems: 'center', justifyContent: 'space-between',
          gap: 16, padding: isMobile ? '12px 16px' : '18px 32px',
          background: 'var(--bg-card)', borderBottom: '1px solid var(--border)',
          position: 'sticky', top: 0, zIndex: 100, minHeight: 73,
        }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12, minWidth: 0 }}>
            {isMobile && (
              <button className="btn-icon" onClick={() => setMobileOpen(true)}>
                <Menu size={20} />
              </button>
            )}
            <h1 className="page-title" style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
              {title}
            </h1>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexShrink: 0 }}>
            <button className="btn-icon" title="Уведомления">
              <Bell size={19} />
            </button>
            <div style={{ width: 1, height: 28, background: 'var(--border)', margin: '0 4px' }} />
            <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
              <span className="avatar">{initials(user)}</span>
              {!isMobile && (
                <span style={{ fontSize: '0.9rem', fontWeight: 500, color: 'var(--text-primary)' }}>
                  {user?.full_name || user?.username}
                </span>
              )}
            </div>
          </div>
        </header>

        <AnimatePresence mode="wait">
          <motion.div
            key={location.pathname}
            initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -8 }} transition={{ duration: 0.2 }}
          >
            <Outlet />
          </motion.div>
        </AnimatePresence>
      </motion.main>
    </div>
  );
}
