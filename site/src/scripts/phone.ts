import { sendMessage } from './contact';
import { copyNotice } from './forms';
import { isLive, record, recordLeaving } from './page';

/** What the phone is told, as lib/phone/page_host.dart reads it. */
interface Setting {
  isDark: boolean;
  isInView: boolean;
  left: number;
  top: number;
  scale: number;
}

interface FlutterApp {
  addView(view: { hostElement: Element; initialData: object }): number;
  removeView(id: number): void;
}

interface FlutterLoader {
  load(options: {
    config: object;
    onEntrypointLoaded(engine: { initializeEngine(config: object): Promise<{ runApp(): Promise<FlutterApp> }> }): void;
  }): Promise<void>;
}

const hasRoom = matchMedia('(width >= 1000px)');
const widthOfPhone = 300;
/** How far Flutter lets a mouse move before a press becomes a pull. */
const mouseSlop = 2;

function addScript(src: string): Promise<void> {
  return new Promise((resolve, reject) => {
    const script = document.createElement('script');
    script.src = src;
    script.onload = () => resolve();
    script.onerror = () => reject(new Error(`${src} did not load`));
    document.head.append(script);
  });
}

async function startFlutter(folder: string): Promise<FlutterApp> {
  await addScript(`${folder}flutter_bootstrap.js`);
  const { loader } = (window as unknown as { _flutter: { loader: FlutterLoader } })._flutter;
  const config = { entrypointBaseUrl: folder, assetBase: folder, multiViewEnabled: true };
  return new Promise((resolve, reject) => {
    loader
      .load({
        config,
        onEntrypointLoaded: (engine) =>
          void engine
            .initializeEngine(config)
            .then((runner) => runner.runApp())
            .then(resolve, reject),
      })
      .catch(reject);
  });
}

/** Leaves a press on the phone to Flutter, whatever the browser would make of it. */
function handPressesOver(box: Element): void {
  let press: PointerEvent | undefined;
  // Out of its outline too, where the page takes the pointer.
  box.addEventListener('pointerdown', (event) => {
    press = event as PointerEvent;
    (press.target as Element).setPointerCapture(press.pointerId);
  });
  // The click that ends a pull would give a tile the focus. Flutter listens on
  // the document, so this has to come before it.
  addEventListener(
    'click',
    (event) => {
      // A screen reader's click belongs to no pointer.
      const endsPress = (event as PointerEvent).pointerId === press?.pointerId;
      if (!press || !endsPress || press.pointerType !== 'mouse' || !box.contains(event.target as Node)) return;
      const pulled = Math.hypot(event.clientX - press.clientX, event.clientY - press.clientY);
      if (pulled <= mouseSlop) return;
      event.preventDefault();
      event.stopPropagation();
    },
    true,
  );
  // The tiles are links, and the browser would drag the link instead.
  box.addEventListener('dragstart', (event) => event.preventDefault());
  // Flutter gives the first tile any focus that comes without a target.
  box.addEventListener('mousedown', (event) => {
    if (!(event.target as Element).closest('input, textarea')) event.preventDefault();
  });
}

/**
 * Swaps the drawn phone for the real one while the window has room for it. If
 * that never works, the drawn one stays, and its tiles are ordinary links.
 */
export function offerPhone(hero: HTMLElement): void {
  const drawing = hero.querySelector<HTMLElement>('.phone')!;
  const box = hero.querySelector('.box')!;
  let app: Promise<FlutterApp> | undefined;
  let view: number | undefined;
  let tell: ((setting: Setting) => void) | undefined;
  let isInView = true;

  function setting(): Setting {
    const around = hero.getBoundingClientRect();
    return {
      isDark: document.documentElement.dataset.theme === 'dark',
      isInView,
      left: drawing.offsetLeft,
      top: drawing.offsetTop,
      scale: around.width && drawing.offsetWidth / widthOfPhone,
    };
  }

  const update = () => tell?.(setting());

  /** The drawing springs in first, and whoever is on a link of it keeps it. */
  async function showPhone(): Promise<void> {
    await Promise.allSettled(drawing.getAnimations().map(({ finished }) => finished));
    if (view === undefined) return;
    if (!drawing.matches(':focus-within')) {
      hero.classList.add('phone-ready');
      return;
    }
    drawing.addEventListener('focusout', () => setTimeout(showPhone), { once: true });
  }

  const page = {
    listen(onSetting: (setting: Setting) => void) {
      tell = onSetting;
      update();
    },
    async send(name: string, email: string, message: string) {
      if (!isLive) throw new Error(copyNotice);
      await sendMessage(name, email, message);
      record('contact_submitted', { came_from: '/' });
    },
    open: (route: string) => location.assign(route),
    openOutside(url: string) {
      recordLeaving(new URL(url));
      window.open(url, '_blank', 'noopener');
    },
    showForward: (isForward: boolean) => hero.classList.toggle('forward', isForward),
    showDrawn: () => void showPhone(),
  };

  async function addPhone(): Promise<void> {
    app ??= startFlutter(hero.dataset.phoneApp!);
    const flutter = await app;
    if (hasRoom.matches && view === undefined) view = flutter.addView({ hostElement: box, initialData: page });
  }

  async function removePhone(): Promise<void> {
    if (view === undefined) return;
    const leaving = view;
    view = tell = undefined;
    hero.classList.remove('phone-ready', 'forward');
    (await app)!.removeView(leaving);
  }

  const makeRoom = () => (hasRoom.matches ? addPhone() : removePhone()).catch(() => {});

  new ResizeObserver(update).observe(hero);
  new MutationObserver(update).observe(document.documentElement, { attributeFilter: ['data-theme'] });
  new IntersectionObserver(([{ isIntersecting }]) => {
    isInView = isIntersecting;
    update();
  }).observe(hero);
  hasRoom.addEventListener('change', makeRoom);
  handPressesOver(box);
  void makeRoom();
}
