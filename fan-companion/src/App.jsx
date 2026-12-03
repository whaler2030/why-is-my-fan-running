import { useEffect, useMemo, useRef, useState } from 'react';
import { FanIcon } from '@phosphor-icons/react/dist/csr/Fan';
import { CpuIcon } from '@phosphor-icons/react/dist/csr/Cpu';
import { MemoryIcon } from '@phosphor-icons/react/dist/csr/Memory';
import { PushPinIcon } from '@phosphor-icons/react/dist/csr/PushPin';
import { XIcon } from '@phosphor-icons/react/dist/csr/X';
import { MonitorIcon } from '@phosphor-icons/react/dist/csr/Monitor';
import { LeafIcon } from '@phosphor-icons/react/dist/csr/Leaf';
import { LightningIcon } from '@phosphor-icons/react/dist/csr/Lightning';
import { SlidersHorizontalIcon } from '@phosphor-icons/react/dist/csr/SlidersHorizontal';
import { ArrowCounterClockwiseIcon } from '@phosphor-icons/react/dist/csr/ArrowCounterClockwise';
import { CompassIcon } from '@phosphor-icons/react/dist/csr/Compass';
import { CodeIcon } from '@phosphor-icons/react/dist/csr/Code';
import { FolderIcon } from '@phosphor-icons/react/dist/csr/Folder';
import { ChartLineIcon } from '@phosphor-icons/react/dist/csr/ChartLine';

const ASSETS = '/assets/';
const PRESETS = [
  { name: '放松', value: 18, icon: LeafIcon },
  { name: '忙碌', value: 68, icon: FanIcon },
  { name: '高负载', value: 94, icon: LightningIcon },
];

function moodFor(cpu) {
  if (cpu < 35) return { key: 'relaxed', name: '悠闲', title: '今天很轻松', line: '慢慢转，也能把日子过好。' };
  if (cpu < 80) return { key: 'focused', name: '忙碌', title: '系统有点忙', line: '在认真工作，也在好好陪你。' };
  return { key: 'busy', name: '高负载', title: '正在努力散热', line: '有点忙，给我一点点时间。' };
}

// Adjust playback rate without restarting the rotor or rerendering at frame rate.
function useRotorMotion(ref, cpu) {
  const animation = useRef(null);
  const ramp = useRef(0);
  const visible = useRef(true);
  const reduced = useRef(false);
  useEffect(() => {
    const element = ref.current;
    const preference = window.matchMedia('(prefers-reduced-motion: reduce)');
    const rotor = element.animate([{ transform: 'rotate(0deg)' }, { transform: 'rotate(360deg)' }], { duration: 5000, iterations: Infinity, easing: 'linear' });
    animation.current = rotor;
    const sync = () => {
      reduced.current = preference.matches;
      if (document.hidden || reduced.current || !visible.current) rotor.pause();
      else rotor.play();
    };
    const observer = new IntersectionObserver(([entry]) => { visible.current = entry.isIntersecting; sync(); });
    observer.observe(element);
    preference.addEventListener('change', sync);
    document.addEventListener('visibilitychange', sync);
    sync();
    return () => {
      cancelAnimationFrame(ramp.current);
      observer.disconnect();
      document.removeEventListener('visibilitychange', sync);
      preference.removeEventListener('change', sync);
      rotor.cancel();
      animation.current = null;
    };
  }, [ref]);
  useEffect(() => {
    const rotor = animation.current;
    if (!rotor) return;
    cancelAnimationFrame(ramp.current);
    const initial = Math.max(.05, rotor.playbackRate);
    const target = 0.35 + Math.pow(cpu / 100, 1.7) * 11;
    const start = performance.now();
    const tick = (now) => {
      // A queued frame's timestamp can precede a mid-frame effect. Keep
      // interpolation inside [0, 1] so an infinite animation never reverses.
      const progress = Math.max(0, Math.min((now - start) / 1000, 1));
      rotor.updatePlaybackRate(Math.max(.05, initial + (target - initial) * (1 - Math.pow(1 - progress, 3))));
      if (progress < 1 && !reduced.current && !document.hidden) ramp.current = requestAnimationFrame(tick);
      else rotor.updatePlaybackRate(target);
    };
    ramp.current = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(ramp.current);
  }, [cpu]);
}

function FanCharacter({ cpu, className = '' }) {
  const rotorRef = useRef(null);
  const mood = moodFor(cpu);
  useRotorMotion(rotorRef, cpu);
  return <span className={`fan-character ${className}`} data-mood={mood.key} role="img" aria-label={`奶油风扇精灵，${mood.name}状态`}>
    <span className="fan-rotor-position" aria-hidden="true"><img ref={rotorRef} className="fan-rotor" src={`${ASSETS}fan-rotor.png`} alt="" draggable="false" /></span>
    <img className="fan-housing" src={`${ASSETS}fan-housing.png`} alt="" draggable="false" />
    <span className="fan-face-position" aria-hidden="true">{['relaxed', 'focused', 'busy'].map((key) => <img key={key} className={`fan-face ${key === mood.key ? 'is-active' : ''}`} src={`${ASSETS}face-${key}.png`} alt="" draggable="false" />)}</span>
  </span>;
}

function AppIcon({ app, size = '' }) {
  const Icon = app.name === 'Safari' ? CompassIcon : app.name === 'Xcode' ? CodeIcon : app.name === 'Finder' ? FolderIcon : app.name === '奶油风扇精灵' ? FanIcon : MonitorIcon;
  return <span className={`system-app-icon ${size}`}><Icon weight="duotone" aria-hidden="true" /></span>;
}

function ActivityDialog({ apps, cpu, memory, onClose }) {
  const dialogRef = useRef(null);
  const [search, setSearch] = useState('');
  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    return () => { if (dialog.open) dialog.close(); };
  }, []);
  const allApps = [...apps, { name: 'Finder', value: 1, memory: '122 MB', icon: 'finder.png' }, { name: '奶油风扇精灵', value: 0.4, memory: '38 MB', icon: null }];
  const filtered = allApps.filter((app) => app.name.toLowerCase().includes(search.toLowerCase()));
  return <dialog ref={dialogRef} className="activity-dialog" onCancel={onClose} onClick={(event) => { if (event.target === dialogRef.current) onClose(); }} aria-labelledby="activity-title">
    <div className="dialog-heading"><div><span className="eyebrow">交互预览 · 示例数据</span><h2 id="activity-title">活动监视器</h2></div><button className="icon-button" onClick={onClose} aria-label="关闭活动监视器"><XIcon size={22} /></button></div>
    <div className="activity-summary"><span>CPU <strong>{cpu}%</strong></span><span>内存 <strong>{memory} / 16 GB</strong></span></div>
    <label className="search-field"><span className="sr-only">搜索进程</span><input type="search" placeholder="搜索进程" value={search} onChange={(event) => setSearch(event.target.value)} /></label>
    <div className="activity-table-wrap"><table><thead><tr><th>进程名称</th><th>CPU</th><th>内存</th></tr></thead><tbody>{filtered.map((app) => <tr key={app.name}><td><span className="process-name"><AppIcon app={app} size="small" />{app.name}</span></td><td>{app.value}%</td><td>{app.memory}</td></tr>)}</tbody></table></div>
    {filtered.length === 0 && <p className="empty-state">没有找到这个进程。</p>}
    <p className="dialog-note">这里展示面板交互，尚未读取这台电脑的实际进程。</p>
  </dialog>;
}

export function App() {
  const [cpu, setCpu] = useState(68);
  const [pinned, setPinned] = useState(false);
  const [open, setOpen] = useState(true);
  const [activityOpen, setActivityOpen] = useState(false);
  const hideTimer = useRef(null);
  const companionRef = useRef(null);
  const pinnedRef = useRef(false);
  const mood = moodFor(cpu);
  const memory = (5.8 + cpu * .05).toFixed(1);
  const apps = useMemo(() => [
    { name: 'Safari', value: Math.round(cpu * (cpu >= 80 ? .25 : .46)), memory: '2.1 GB', icon: 'safari.png' },
    { name: 'Xcode', value: Math.round(cpu * (cpu >= 80 ? .58 : .34)), memory: '3.4 GB', icon: 'xcode.png' },
    { name: 'WindowServer', value: Math.max(1, Math.round(cpu * .12)), memory: '486 MB', icon: null },
  ].sort((a, b) => b.value - a.value), [cpu]);
  const showPanel = () => { clearTimeout(hideTimer.current); setOpen(true); };
  const hidePanel = () => {
    clearTimeout(hideTimer.current);
    hideTimer.current = setTimeout(() => { if (!pinnedRef.current) setOpen(false); }, 320);
  };
  const pinPanel = () => { clearTimeout(hideTimer.current); pinnedRef.current = !pinnedRef.current; setPinned(pinnedRef.current); setOpen(true); };
  const closePanel = () => { pinnedRef.current = false; setPinned(false); companionRef.current?.focus({ preventScroll: true }); setOpen(false); };
  useEffect(() => {
    const escape = (event) => { if (event.key === 'Escape' && !activityOpen) { pinnedRef.current = false; setPinned(false); setOpen(false); } };
    document.addEventListener('keydown', escape);
    return () => document.removeEventListener('keydown', escape);
  }, [activityOpen]);
  useEffect(() => () => clearTimeout(hideTimer.current), []);
  return <main className="companion-app" data-mood={mood.key}>
    <div className="design-scene">
      <header className="brand"><LeafIcon className="brand-leaf" weight="fill" size={38} aria-hidden="true" /><h1>奶油风扇精灵</h1><span className="brand-tag">桌面陪伴</span></header>
      <div className="companion-stage">
        <div className="hero-area"><button className="hero-fan-button" onPointerEnter={showPanel} onPointerLeave={hidePanel} onFocus={showPanel} onClick={pinPanel} aria-label="查看风扇精灵的资源面板，点击固定" aria-controls="resource-panel" aria-expanded={open}><FanCharacter cpu={cpu} className="hero-fan" /></button></div>
        <div className="inspection-area" onPointerEnter={showPanel} onPointerLeave={hidePanel} onFocus={showPanel} onBlur={(event) => { if (!event.currentTarget.contains(event.relatedTarget)) hidePanel(); }}>
          <div className="small-companion"><button ref={companionRef} className={`companion-trigger ${pinned ? 'is-pinned' : ''}`} onClick={pinPanel} aria-label={pinned ? '取消固定资源面板' : '固定资源面板'} aria-controls="resource-panel" aria-expanded={open} aria-pressed={pinned}><FanCharacter cpu={cpu} /></button><span className="companion-hint">{pinned ? '面板已固定' : '悬停看看我'}</span></div>
          <section id="resource-panel" className={`resource-panel ${open ? 'is-open' : ''}`} inert={!open ? true : undefined} aria-label="当前资源占用" aria-hidden={!open}>
            <header className="panel-header"><FanIcon className="status-icon" weight="fill" aria-hidden="true" /><h2 aria-live="polite">{mood.title}</h2><span className="sample-badge">示例数据</span><button className={`icon-button pin-button ${pinned ? 'is-active' : ''}`} onClick={pinPanel} aria-label={pinned ? '取消固定' : '固定面板'} aria-pressed={pinned}><PushPinIcon size={18} weight={pinned ? 'fill' : 'regular'} /></button></header>
            <div className="resource-metrics"><div className="metric-row"><CpuIcon size={34} aria-hidden="true" /><span>CPU</span><strong>{cpu}%</strong></div><div className="metric-row"><MemoryIcon size={34} aria-hidden="true" /><span>内存</span><div><strong>{memory}</strong><span className="memory-total"> / 16 GB</span></div></div></div>
            <div className="ranking"><h3>CPU 占用排行</h3><ol>{apps.map((app) => <li key={app.name}><AppIcon app={app} /><span className="app-name">{app.name}</span><strong>{app.value}%</strong></li>)}</ol></div>
            <button className="activity-button" onClick={() => setActivityOpen(true)}><ChartLineIcon size={36} weight="duotone" aria-hidden="true" /><span>打开活动监视器</span></button>
            <div className="panel-footer"><span>{pinned ? '点击图钉取消固定' : '点击精灵可固定面板'}</span><button className="text-button" onClick={closePanel}>收起</button></div>
          </section>
        </div>
      </div>
      <div className="scene-caption"><FanIcon size={17} weight="fill" aria-hidden="true" /><p aria-live="polite">{mood.line}</p></div>
    </div>
    <section className="preview-controls" aria-labelledby="preview-label">
      <div className="preview-label"><SlidersHorizontalIcon size={20} aria-hidden="true" /><div><h2 id="preview-label">感受一下它的忙与闲</h2><p>调整示例负载，看看表情和转速。</p></div></div>
      <div className="preset-group" aria-label="负载预设">{PRESETS.map(({ name, value, icon: Icon }) => <button key={name} className={`preset-button ${cpu === value ? 'is-selected' : ''}`} aria-pressed={cpu === value} onClick={() => { setCpu(value); showPanel(); }}><Icon size={17} weight={cpu === value ? 'fill' : 'regular'} aria-hidden="true" />{name}</button>)}</div>
      <label className="load-slider"><span>模拟 CPU <output>{cpu}%</output></span><input aria-label="模拟 CPU 负载" type="range" min="1" max="100" value={cpu} onChange={(event) => { setCpu(Number(event.target.value)); showPanel(); }} /></label>
      <button className="icon-button reset-button" onClick={() => { clearTimeout(hideTimer.current); setCpu(68); pinnedRef.current = false; setPinned(false); setOpen(true); }} aria-label="重置预览"><ArrowCounterClockwiseIcon size={20} /></button>
    </section>
    <footer className="prototype-note">设计交互预览 · 以上为示例数据，尚未连接系统监测</footer>
    {activityOpen && <ActivityDialog apps={apps} cpu={cpu} memory={memory} onClose={() => setActivityOpen(false)} />}
  </main>;
}
