{{flutter_js}}
{{flutter_build_config}}

// Versioned entrypoints bypass legacy Flutter cache keys without touching Auth data.
(() => {
  const source = document.currentScript?.src;
  const release = source
    ? new URL(source, document.baseURI).searchParams.get('matchu_release')
    : null;
  for (const build of _flutter.buildConfig.builds) {
    if (!build.mainJsPath) continue;
    const path = new URL(build.mainJsPath, document.baseURI);
    path.searchParams.set('matchu_release', release || String(Date.now()));
    build.mainJsPath = path.href;
  }
  const retireLegacyWorker = async () => {
    if (!('serviceWorker' in navigator)) return;
    const scope = new URL('./', document.baseURI).href;
    for (const registration of await navigator.serviceWorker.getRegistrations()) {
      const worker = registration.active || registration.waiting || registration.installing;
      if (registration.scope === scope && worker &&
          new URL(worker.scriptURL).pathname.endsWith('/flutter_service_worker.js')) {
        await registration.unregister();
      }
    }
  };
  let timer;
  Promise.race([
    retireLegacyWorker(),
    new Promise(resolve => { timer = setTimeout(resolve, 1000); }),
  ]).catch(() => {}).finally(() => {
    clearTimeout(timer);
    // No new caching service worker. Session, Firestore and theme storage stay intact.
    _flutter.loader.load();
  });
})();