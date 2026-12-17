import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { motion } from 'framer-motion';
import { useAuth } from '../services/AuthContext';
import { Eye, EyeOff, ArrowRight, AlertCircle } from 'lucide-react';

export default function RegisterPage() {
  const [form, setForm] = useState({ email: '', username: '', password: '', full_name: '' });
  const [showPass, setShowPass] = useState(false);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  const { register } = useAuth();
  const navigate = useNavigate();

  const update = (k, v) => setForm({ ...form, [k]: v });

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setLoading(true);
    try {
      await register(form);
      navigate('/dashboard');
    } catch (err) {
      setError(err.response?.data?.detail || 'Не удалось зарегистрироваться');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div style={{
      minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center',
      background: 'var(--accent)', padding: 24,
    }}>
      <motion.div
        initial={{ opacity: 0, y: 20 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.4, ease: [0.4, 0, 0.2, 1] }}
        style={{
          width: '100%', maxWidth: 420, padding: '40px 36px',
          background: 'var(--bg-card)',
          borderRadius: 'var(--radius-card)',
          boxShadow: '0 24px 64px rgba(16, 24, 40, 0.18)',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 28 }}>
          <div style={{
            display: 'flex', alignItems: 'center', justifyContent: 'center',
            width: 36, height: 36, borderRadius: '50%',
            background: 'var(--accent)', color: '#fff',
            fontSize: '0.82rem', fontWeight: 700, letterSpacing: '-0.02em',
          }}>
            SS
          </div>
          <span style={{ fontSize: '1.1rem', fontWeight: 700, letterSpacing: '-0.02em' }}>SkillScope</span>
        </div>

        <h1 style={{ fontSize: '1.5rem', fontWeight: 700, letterSpacing: '-0.02em', marginBottom: 6 }}>
          Создать аккаунт
        </h1>
        <p style={{ color: 'var(--text-secondary)', fontSize: '0.92rem', marginBottom: 28 }}>
          Регистрация займёт меньше минуты
        </p>

        <form onSubmit={handleSubmit}>
          {error && (
            <motion.div
              initial={{ opacity: 0 }} animate={{ opacity: 1 }}
              className="alert alert-error" style={{ marginBottom: 18 }}
            >
              <AlertCircle size={16} /> {error}
            </motion.div>
          )}

          <div style={{ marginBottom: 14 }}>
            <label className="input-label">Полное имя</label>
            <input className="input-field" placeholder="Ваше имя" value={form.full_name} onChange={(e) => update('full_name', e.target.value)} />
          </div>
          <div style={{ marginBottom: 14 }}>
            <label className="input-label">Email</label>
            <input className="input-field" type="email" placeholder="email@example.com" value={form.email} onChange={(e) => update('email', e.target.value)} required />
          </div>
          <div style={{ marginBottom: 14 }}>
            <label className="input-label">Имя пользователя</label>
            <input className="input-field" placeholder="Выберите имя пользователя" value={form.username} onChange={(e) => update('username', e.target.value)} required />
          </div>
          <div style={{ marginBottom: 26 }}>
            <label className="input-label">Пароль</label>
            <div style={{ position: 'relative' }}>
              <input
                className="input-field"
                type={showPass ? 'text' : 'password'}
                placeholder="Придумайте пароль"
                value={form.password}
                onChange={(e) => update('password', e.target.value)}
                required
                style={{ paddingRight: 44 }}
              />
              <button
                type="button"
                onClick={() => setShowPass(!showPass)}
                style={{
                  position: 'absolute', right: 10, top: '50%', transform: 'translateY(-50%)',
                  background: 'none', border: 'none', color: 'var(--text-muted)',
                  display: 'flex', alignItems: 'center', padding: 4,
                }}
              >
                {showPass ? <EyeOff size={18} /> : <Eye size={18} />}
              </button>
            </div>
          </div>

          <button type="submit" className="btn-primary" disabled={loading} style={{ width: '100%', padding: '13px' }}>
            {loading ? <div className="spinner" /> : <>Создать аккаунт <ArrowRight size={17} /></>}
          </button>
        </form>

        <p style={{ textAlign: 'center', marginTop: 22, fontSize: '0.88rem', color: 'var(--text-secondary)' }}>
          Уже есть аккаунт? <Link to="/login" style={{ fontWeight: 600 }}>Войти</Link>
        </p>
      </motion.div>
    </div>
  );
}
