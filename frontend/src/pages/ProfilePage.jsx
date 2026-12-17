import { useState } from 'react';
import { motion } from 'framer-motion';
import { useAuth } from '../services/AuthContext';
import { authAPI } from '../services/api';
import { User, Lock, Check, AlertCircle, Mail, Calendar, Shield } from 'lucide-react';

export default function ProfilePage() {
  const { user } = useAuth();
  const [oldPass, setOldPass] = useState('');
  const [newPass, setNewPass] = useState('');
  const [confirmPass, setConfirmPass] = useState('');
  const [loading, setLoading] = useState(false);
  const [msg, setMsg] = useState({ type: '', text: '' });

  const handleChangePassword = async (e) => {
    e.preventDefault();
    setMsg({ type: '', text: '' });
    if (newPass !== confirmPass) {
      setMsg({ type: 'error', text: 'Пароли не совпадают' });
      return;
    }
    if (newPass.length < 4) {
      setMsg({ type: 'error', text: 'Пароль должен содержать не менее 4 символов' });
      return;
    }
    setLoading(true);
    try {
      await authAPI.changePassword({ old_password: oldPass, new_password: newPass });
      setMsg({ type: 'success', text: 'Пароль успешно обновлён' });
      setOldPass(''); setNewPass(''); setConfirmPass('');
    } catch (err) {
      setMsg({ type: 'error', text: err.response?.data?.detail || 'Не удалось обновить пароль' });
    } finally {
      setLoading(false);
    }
  };

  const infoItems = [
    { icon: User, label: 'Имя пользователя', value: user?.username },
    { icon: Mail, label: 'Email', value: user?.email },
    { icon: User, label: 'Полное имя', value: user?.full_name || '—' },
    {
      icon: Calendar,
      label: 'Дата регистрации',
      value: user?.created_at
        ? new Date(user.created_at).toLocaleDateString('ru-RU', { year: 'numeric', month: 'long', day: 'numeric' })
        : '—',
    },
  ];

  return (
    <div className="page-container" style={{ maxWidth: 760 }}>
      {/* Account info */}
      <motion.section
        initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.3 }}
        className="card" style={{ marginBottom: 20 }}
      >
        <div className="card-head">
          <h3 className="section-title">Данные аккаунта</h3>
          <Shield size={18} style={{ color: 'var(--text-muted)' }} />
        </div>

        <div>
          {infoItems.map((item) => (
            <div key={item.label} className="list-row">
              <div className="icon-box">
                <item.icon size={18} />
              </div>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div className="row-meta" style={{ marginTop: 0, marginBottom: 3 }}>{item.label}</div>
                <div className="row-title">{item.value}</div>
              </div>
            </div>
          ))}
        </div>
      </motion.section>

      {/* Change password */}
      <motion.section
        initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: 0.08 }}
        className="card"
      >
        <div className="card-head">
          <h3 className="section-title">Смена пароля</h3>
          <Lock size={18} style={{ color: 'var(--text-muted)' }} />
        </div>

        <form onSubmit={handleChangePassword}>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
            <div>
              <label className="input-label">Текущий пароль</label>
              <input className="input-field" type="password" value={oldPass} onChange={(e) => setOldPass(e.target.value)} required placeholder="Введите текущий пароль" />
            </div>
            <div>
              <label className="input-label">Новый пароль</label>
              <input className="input-field" type="password" value={newPass} onChange={(e) => setNewPass(e.target.value)} required placeholder="Введите новый пароль" />
            </div>
            <div>
              <label className="input-label">Подтвердите новый пароль</label>
              <input className="input-field" type="password" value={confirmPass} onChange={(e) => setConfirmPass(e.target.value)} required placeholder="Повторите новый пароль" />
            </div>
          </div>

          {msg.text && (
            <motion.div
              initial={{ opacity: 0 }} animate={{ opacity: 1 }}
              className={`alert ${msg.type === 'success' ? 'alert-success' : 'alert-error'}`}
              style={{ marginTop: 16 }}
            >
              {msg.type === 'success' ? <Check size={16} /> : <AlertCircle size={16} />}
              {msg.text}
            </motion.div>
          )}

          <button type="submit" className="btn-primary" disabled={loading} style={{ marginTop: 22 }}>
            {loading ? <div className="spinner" /> : <><Lock size={17} /> Обновить пароль</>}
          </button>
        </form>
      </motion.section>
    </div>
  );
}
