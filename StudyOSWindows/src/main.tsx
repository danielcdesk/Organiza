import { StrictMode, useEffect, useMemo, useState } from 'react'
import { createRoot } from 'react-dom/client'
import './styles.css'

type Page = 'overview' | 'study' | 'questions' | 'lessons' | 'exams' | 'essays' | 'plan' | 'settings'

type NavItem = { id: Page; label: string; icon: string }

const navItems: NavItem[] = [
  { id: 'overview', label: 'Visão geral', icon: '⌂' },
  { id: 'study', label: 'Estudar agora', icon: '▶' },
  { id: 'questions', label: 'Questões', icon: '✓' },
  { id: 'lessons', label: 'Aulas', icon: '▤' },
  { id: 'exams', label: 'Provas e simulados', icon: '▣' },
  { id: 'essays', label: 'Redações', icon: '✎' },
  { id: 'plan', label: 'Plano adaptativo', icon: '↗' },
  { id: 'settings', label: 'Configurações', icon: '⚙' },
]

const pageMeta: Record<Page, { title: string; subtitle: string }> = {
  overview: { title: 'Bom dia, estudante', subtitle: 'Acompanhe seu ritmo e escolha o próximo passo.' },
  study: { title: 'Estudar agora', subtitle: 'Um espaço calmo para manter o foco no que importa.' },
  questions: { title: 'Questões', subtitle: 'Registre tentativas e encontre seus pontos de atenção.' },
  lessons: { title: 'Aulas', subtitle: 'Organize o conteúdo planejado e o que já foi concluído.' },
  exams: { title: 'Provas e simulados', subtitle: 'Veja desempenho aparente e real por matéria.' },
  essays: { title: 'Redações', subtitle: 'Acompanhe competências, notas e evolução.' },
  plan: { title: 'Plano adaptativo', subtitle: 'Uma recomendação determinística baseada nos seus dados.' },
  settings: { title: 'Configurações', subtitle: 'Preferências, dados locais e segurança do seu StudyOS.' },
}

function App() {
  const [page, setPage] = useState<Page>(() => (window.location.hash.slice(1) as Page) || 'overview')
  const [sidebarOpen, setSidebarOpen] = useState(false)
  const [focusMinutes, setFocusMinutes] = useState(25)
  const [isRunning, setIsRunning] = useState(false)

  useEffect(() => {
    const onHashChange = () => setPage((window.location.hash.slice(1) as Page) || 'overview')
    window.addEventListener('hashchange', onHashChange)
    return () => window.removeEventListener('hashchange', onHashChange)
  }, [])

  useEffect(() => {
    document.title = `StudyOS | ${pageMeta[page].title}`
    document.querySelector<HTMLElement>('#main-content')?.focus()
  }, [page])

  const navigate = (nextPage: Page) => {
    window.location.hash = nextPage
    setSidebarOpen(false)
  }

  const todayProgress = useMemo(() => Math.round((focusMinutes / 120) * 100), [focusMinutes])

  return (
    <div className="app-shell">
      <aside className={`sidebar ${sidebarOpen ? 'sidebar--open' : ''}`} aria-label="Navegação principal">
        <div className="brand"><span className="brand-mark">S</span><span>StudyOS</span></div>
        <div className="workspace-label">Seu espaço de estudos</div>
        <nav className="nav-list">
          {navItems.map((item) => (
            <button className={`nav-item ${page === item.id ? 'nav-item--active' : ''}`} key={item.id} onClick={() => navigate(item.id)}>
              <span className="nav-icon" aria-hidden="true">{item.icon}</span><span>{item.label}</span>
            </button>
          ))}
        </nav>
        <div className="sidebar-footer"><div className="offline-dot" /> <span>Dados somente neste computador</span></div>
      </aside>

      {sidebarOpen && <button className="sidebar-backdrop" aria-label="Fechar menu" onClick={() => setSidebarOpen(false)} />}

      <main className="main-area">
        <header className="topbar">
          <button className="menu-button" aria-label="Abrir menu" onClick={() => setSidebarOpen(true)}>☰</button>
          <div className="breadcrumbs"><span>StudyOS</span><span className="crumb-divider">/</span><strong>{pageMeta[page].title}</strong></div>
          <div className="topbar-actions"><label className="search"><span aria-hidden="true">⌕</span><input placeholder="Buscar no StudyOS" aria-label="Buscar no StudyOS" /></label><button className="avatar" aria-label="Abrir perfil">AS</button></div>
        </header>

        <section className="content" id="main-content" tabIndex={-1}>
          <div className="page-heading"><div><p className="eyebrow">{page === 'overview' ? 'QUARTA-FEIRA, 18 DE SETEMBRO' : 'STUDYOS'}</p><h1>{pageMeta[page].title}</h1><p className="subtitle">{pageMeta[page].subtitle}</p></div><button className="primary-button" onClick={() => navigate('study')}>+ Registrar estudo</button></div>
          {page === 'overview' && <Overview onNavigate={navigate} progress={todayProgress} focusMinutes={focusMinutes} />}
          {page === 'study' && <Study focusMinutes={focusMinutes} setFocusMinutes={setFocusMinutes} isRunning={isRunning} setIsRunning={setIsRunning} />}
          {page !== 'overview' && page !== 'study' && <PlaceholderPage page={page} onNavigate={navigate} />}
        </section>
      </main>
    </div>
  )
}

function Overview({ onNavigate, progress, focusMinutes }: { onNavigate: (page: Page) => void; progress: number; focusMinutes: number }) {
  return <>
    <div className="stats-grid"><Stat label="Tempo estudado" value={`${focusMinutes} min`} detail="de 2h planejadas" tone="green" /><Stat label="Questões resolvidas" value="24" detail="8 acima da média" tone="blue" /><Stat label="Aulas concluídas" value="3" detail="esta semana" tone="amber" /><Stat label="Sequência atual" value="7 dias" detail="melhor: 12 dias" tone="violet" /></div>
    <div className="dashboard-grid">
      <section className="panel focus-panel"><div className="panel-heading"><div><p className="panel-kicker">PRÓXIMO PASSO</p><h2>Retomar seu ritmo</h2></div><span className="status-pill status-pill--positive">No caminho</span></div><p className="panel-description">Você está a {Math.max(0, 120 - focusMinutes)} minutos da sua meta diária.</p><div className="progress-track"><span style={{ width: `${Math.min(100, progress)}%` }} /></div><div className="progress-labels"><span>{focusMinutes} min feitos</span><strong>120 min</strong></div><button className="secondary-button" onClick={() => onNavigate('study')}>Iniciar sessão de foco <span>→</span></button></section>
      <section className="panel priority-panel"><div className="panel-heading"><div><p className="panel-kicker">ATENÇÃO RECOMENDADA</p><h2>Prioridades de hoje</h2></div><button className="icon-button" aria-label="Ver plano adaptativo" onClick={() => onNavigate('plan')}>↗</button></div><Priority title="Funções orgânicas" subject="Química" level="Revisar" tone="red" /><Priority title="Cinemática" subject="Física" level="Praticar" tone="amber" /><Priority title="Interpretação de texto" subject="Português" level="Manter" tone="green" /></section>
    </div>
    <section className="panel activity-panel"><div className="panel-heading"><div><p className="panel-kicker">HISTÓRICO RECENTE</p><h2>Seu movimento</h2></div><button className="text-button" onClick={() => onNavigate('questions')}>Ver tudo <span>→</span></button></div><div className="activity-list"><Activity title="Lista de exercícios" detail="Matemática · 12 questões" time="Hoje, 09:42" value="+45 min" /><Activity title="Aula concluída" detail="Brasil República" time="Ontem, 18:10" value="+32 min" /><Activity title="Simulado ENEM" detail="Linguagens e Humanas" time="Ontem, 15:20" value="72%" /></div></section>
  </>
}

function Study({ focusMinutes, setFocusMinutes, isRunning, setIsRunning }: { focusMinutes: number; setFocusMinutes: (minutes: number) => void; isRunning: boolean; setIsRunning: (running: boolean) => void }) {
  return <div className="study-layout"><section className="panel timer-panel"><p className="panel-kicker">SESSÃO DE FOCO</p><div className={`timer-circle ${isRunning ? 'timer-circle--running' : ''}`}><span>{String(focusMinutes).padStart(2, '0')}:00</span><small>{isRunning ? 'Em andamento' : 'Pronto para começar'}</small></div><div className="timer-controls"><button className="primary-button" onClick={() => setIsRunning(!isRunning)}>{isRunning ? 'Pausar sessão' : 'Começar foco'}</button><button className="secondary-button" onClick={() => setFocusMinutes(25)}>Redefinir</button></div></section><section className="panel session-panel"><p className="panel-kicker">COMO VOCÊ QUER ESTUDAR?</p><h2>Escolha uma duração</h2><div className="duration-options">{[25, 50, 90].map((duration) => <button key={duration} className={focusMinutes === duration ? 'duration-option duration-option--active' : 'duration-option'} onClick={() => setFocusMinutes(duration)}><strong>{duration}</strong><span>minutos</span></button>)}</div><label className="field-label">Matéria ou assunto<input placeholder="Ex.: Funções orgânicas" /></label><label className="field-label">Nota da sessão<textarea placeholder="Uma anotação rápida (opcional)" rows={4} /></label></section></div>
}

function PlaceholderPage({ page, onNavigate }: { page: Page; onNavigate: (page: Page) => void }) { return <section className="panel empty-panel"><div className="empty-icon">{navItems.find((item) => item.id === page)?.icon}</div><h2>{pageMeta[page].title}</h2><p>Este espaço está pronto para receber seus registros locais. A estrutura de navegação e o design system já estão ativos.</p><button className="secondary-button" onClick={() => onNavigate('overview')}>Voltar para visão geral</button></section> }
function Stat({ label, value, detail, tone }: { label: string; value: string; detail: string; tone: string }) { return <article className="stat-card"><span className={`stat-dot stat-dot--${tone}`} /><p>{label}</p><strong>{value}</strong><small>{detail}</small></article> }
function Priority({ title, subject, level, tone }: { title: string; subject: string; level: string; tone: string }) { return <div className="priority-row"><div className={`priority-marker priority-marker--${tone}`} /><div><strong>{title}</strong><span>{subject}</span></div><span className={`priority-level priority-level--${tone}`}>{level}</span></div> }
function Activity({ title, detail, time, value }: { title: string; detail: string; time: string; value: string }) { return <div className="activity-row"><div className="activity-symbol">✓</div><div className="activity-main"><strong>{title}</strong><span>{detail}</span></div><span className="activity-time">{time}</span><strong className="activity-value">{value}</strong></div> }

createRoot(document.getElementById('root')!).render(<StrictMode><App /></StrictMode>)
