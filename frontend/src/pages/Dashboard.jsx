import { useState, useEffect } from 'react';
import { motion } from 'framer-motion';
import { useAuth } from '../services/AuthContext';
import { systemAPI } from '../services/api';
import { Layers, Upload, GitMerge, ClipboardCheck, MapPin, GraduationCap, Database, Target } from 'lucide-react';

const roadmap = [
  {
    id: 1,
    icon: Layers,
    title: 'Каркас и авторизация',
    desc: 'FastAPI + React + PostgreSQL, JWT-вход, docker-compose.',
    status: 'done',
  },
  {
    id: 2,
    icon: Upload,
    title: 'Импорт источников',
    desc: 'Вакансии, отзывы наставников и учебные модули: CSV/JSON, предпросмотр, исключения с причинами.',
    status: 'todo',
  },
  {
    id: 3,
    icon: GitMerge,
    title: 'Дедупликация и сопоставление',
    desc: 'Объединение формулировок одного навыка, снятие дублей вакансий, привязка к результатам обучения.',
    status: 'todo',
  },
  {
    id: 4,
    icon: ClipboardCheck,
    title: 'Карточка навыка и поправка',
    desc: 'Работодатели, фрагменты источников, модуль для обновления и проверочное задание.',
    status: 'todo',
  },
];

const statusMeta = {
  done: { cls: 'badge-success', label: 'Готово' },
  progress: { cls: 'badge-warning', label: 'В работе' },
  todo: { cls: 'badge-neutral', label: 'Запланировано' },
};

const scope = [
  { icon: MapPin, label: 'Территория', value: 'Павлодарская область' },
  { icon: GraduationCap, label: 'Специальность', value: '07140100 «Автоматизация и управление технологическими процессами»' },
  { icon: Database, label: 'Данные демонабора', value: '20–30 вакансий, 3–5 учебных модулей, отзывы наставников практики' },
  { icon: Target, label: 'Приоритетный навык', value: 'Диагностика промышленных контроллеров' },
];

export default function Dashboard() {
  const { user } = useAuth();
  const [filter, setFilter] = useState('all');
  const [health, setHealth] = useState('loading');

  useEffect(() => {
    systemAPI.health()
      .then(() => setHealth('ok'))
      .catch(() => setHealth('down'));
  }, []);

  const visible = filter === 'all' ? roadmap : roadmap.filter(r => r.status !== 'done');
  const doneCount = roadmap.filter(r => r.status === 'done').length;

  return (
    <div className="page-container">
      <motion.div
        initial={{ opacity: 0, y: 12 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.35 }}
        style={{ marginBottom: 24 }}
      >
        <h2 className="section-title" style={{ marginBottom: 4 }}>
          С возвращением, {user?.full_name || user?.username}
        </h2>
        <p className="section-subtitle">
          Сопоставление требований работодателей с результатами обучения по одной специальности.
        </p>
      </motion.div>

      {/* Stat tiles */}
      <motion.div
        initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: 0.06 }}
        style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: 16, marginBottom: 20 }}
      >
        <div className="stat">
          <div className="stat-label">Этапы прототипа</div>
          <div className="stat-value">{doneCount} из {roadmap.length}</div>
          <div className="stat-hint">Завершено</div>
        </div>
        <div className="stat">
          <div className="stat-label">Источники</div>
          <div className="stat-value">0</div>
          <div className="stat-hint">Импорт ещё не реализован</div>
        </div>
        <div className="stat">
          <div className="stat-label">Backend</div>
          <div style={{ marginTop: 10 }}>
            {health === 'loading' && <span className="badge badge-neutral">Проверка…</span>}
            {health === 'ok' && <span className="badge badge-success">Доступен</span>}
            {health === 'down' && <span className="badge badge-danger">Недоступен</span>}
          </div>
          <div className="stat-hint" style={{ marginTop: 8 }}>GET /api/health</div>
        </div>
      </motion.div>

      <div className="grid-2" style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 20, alignItems: 'start' }}>
        {/* Roadmap */}
        <motion.section
          initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: 0.12 }}
          className="card"
        >
          <div className="card-head">
            <h3 className="section-title">Этапы прототипа</h3>
            <div className="segmented">
              <button
                className={filter === 'all' ? 'is-active' : ''}
                onClick={() => setFilter('all')}
              >
                Все
              </button>
              <button
                className={filter === 'open' ? 'is-active' : ''}
                onClick={() => setFilter('open')}
              >
                Осталось
              </button>
            </div>
          </div>

          <div>
            {visible.map((item) => {
              const meta = statusMeta[item.status];
              return (
                <div key={item.id} className="list-row">
                  <div className="icon-box">
                    <item.icon size={18} />
                  </div>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12 }}>
                      <span className="row-title">{item.title}</span>
                      <span className={`badge ${meta.cls}`}>{meta.label}</span>
                    </div>
                    <p className="row-desc">{item.desc}</p>
                  </div>
                </div>
              );
            })}
          </div>
        </motion.section>

        {/* Scope */}
        <motion.section
          initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: 0.18 }}
          className="card"
        >
          <div className="card-head">
            <h3 className="section-title">Контур демонстрации</h3>
            <span className="badge badge-info">Кейс 01</span>
          </div>

          <div>
            {scope.map((row) => (
              <div key={row.label} className="list-row">
                <div className="icon-box">
                  <row.icon size={18} />
                </div>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div className="row-meta" style={{ marginTop: 0, marginBottom: 3 }}>{row.label}</div>
                  <div className="row-title" style={{ lineHeight: 1.45 }}>{row.value}</div>
                </div>
              </div>
            ))}
          </div>
        </motion.section>
      </div>
    </div>
  );
}
