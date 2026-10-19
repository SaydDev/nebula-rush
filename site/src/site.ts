/* Idioma (pt/en), dados da empresa vindos de config.ts e aviso de configuração pendente. */
(() => {
  type Lang = 'pt' | 'en';
  const config: Partial<SiteConfig> = window.SITE_CONFIG ?? {};

  const readStored = (): string | null => {
    try {
      return localStorage.getItem('lang');
    } catch {
      return null;
    }
  };

  const setLang = (raw: string): void => {
    const lang: Lang = raw.toLowerCase().startsWith('en') ? 'en' : 'pt';
    document.documentElement.lang = lang === 'en' ? 'en' : 'pt-BR';
    document.querySelectorAll<HTMLButtonElement>('.lang button').forEach((button) => {
      button.setAttribute('aria-pressed', String(button.dataset.set === lang));
    });
    try {
      localStorage.setItem('lang', lang);
    } catch {
      /* navegação privada: tudo bem não lembrar */
    }
  };

  const params = new URLSearchParams(location.search);
  setLang(params.get('lang') ?? readStored() ?? navigator.language ?? 'pt');
  document.querySelectorAll<HTMLButtonElement>('.lang button').forEach((button) => {
    button.addEventListener('click', () => setLang(button.dataset.set ?? 'pt'));
  });

  const formatDate = (iso: string | undefined, en: boolean): string => {
    const parts = (iso ?? '').split('-');
    if (parts.length !== 3) return iso ?? '';
    const [y, m, d] = parts;
    return en ? `${m}/${d}/${y}` : `${d}/${m}/${y}`;
  };

  document.querySelectorAll<HTMLElement>('[data-fill]').forEach((node) => {
    const key = node.dataset.fill as keyof SiteConfig | undefined;
    if (!key) return;
    if (key === 'updated') {
      node.textContent = formatDate(config.updated, node.closest('[data-lang="en"]') !== null);
    } else if (key === 'email') {
      if (!config.email) return;
      node.textContent = config.email;
      if (node instanceof HTMLAnchorElement) node.href = `mailto:${config.email}`;
    } else if (key === 'document') {
      if (config.document) node.textContent = ` · ${config.document}`;
    } else if (config[key]) {
      node.textContent = config[key] ?? '';
    }
  });

  document.querySelectorAll<HTMLElement>('[data-year]').forEach((node) => {
    node.textContent = String(new Date().getFullYear());
  });

  if (!config.email) {
    document.querySelectorAll<HTMLElement>('.setup-warning').forEach((node) => {
      node.style.display = 'block';
    });
  }
})();
