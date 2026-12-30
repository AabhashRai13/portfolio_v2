export interface FlutterApp {
  addView(view: { hostElement: Element; initialData: object }): number;
  removeView(id: number): void;
}

interface FlutterLoader {
  load(options: {
    config: object;
    onEntrypointLoaded(engine: { initializeEngine(config: object): Promise<{ runApp(): Promise<FlutterApp> }> }): void;
  }): Promise<void>;
}

function addScript(src: string): Promise<void> {
  return new Promise((resolve, reject) => {
    const script = document.createElement('script');
    script.src = src;
    script.onload = () => resolve();
    script.onerror = () => reject(new Error(`${src} did not load`));
    document.head.append(script);
  });
}

export async function startFlutter(folder: string): Promise<FlutterApp> {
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
