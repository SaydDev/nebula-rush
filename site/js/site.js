"use strict";
/* Idioma (pt/en), dados da empresa vindos de config.ts e aviso de configuração pendente. */
(() => {
    var _a, _b, _c, _d;
    const config = (_a = window.SITE_CONFIG) !== null && _a !== void 0 ? _a : {};
    const readStored = () => {
        try {
            return localStorage.getItem('lang');
        }
        catch {
            return null;
        }
    };
    const setLang = (raw) => {
        const lang = raw.toLowerCase().startsWith('en') ? 'en' : 'pt';
        document.documentElement.lang = lang === 'en' ? 'en' : 'pt-BR';
        document.querySelectorAll('.lang button').forEach((button) => {
            button.setAttribute('aria-pressed', String(button.dataset.set === lang));
        });
        try {
            localStorage.setItem('lang', lang);
        }
        catch {
            /* navegação privada: tudo bem não lembrar */
        }
    };
    const params = new URLSearchParams(location.search);
    setLang((_d = (_c = (_b = params.get('lang')) !== null && _b !== void 0 ? _b : readStored()) !== null && _c !== void 0 ? _c : navigator.language) !== null && _d !== void 0 ? _d : 'pt');
    document.querySelectorAll('.lang button').forEach((button) => {
        button.addEventListener('click', () => { var _a; return setLang((_a = button.dataset.set) !== null && _a !== void 0 ? _a : 'pt'); });
    });
    const formatDate = (iso, en) => {
        const parts = (iso !== null && iso !== void 0 ? iso : '').split('-');
        if (parts.length !== 3)
            return iso !== null && iso !== void 0 ? iso : '';
        const [y, m, d] = parts;
        return en ? `${m}/${d}/${y}` : `${d}/${m}/${y}`;
    };
    document.querySelectorAll('[data-fill]').forEach((node) => {
        var _a;
        const key = node.dataset.fill;
        if (!key)
            return;
        if (key === 'updated') {
            node.textContent = formatDate(config.updated, node.closest('[data-lang="en"]') !== null);
        }
        else if (key === 'email') {
            if (!config.email)
                return;
            node.textContent = config.email;
            if (node instanceof HTMLAnchorElement)
                node.href = `mailto:${config.email}`;
        }
        else if (key === 'document') {
            if (config.document)
                node.textContent = ` · ${config.document}`;
        }
        else if (config[key]) {
            node.textContent = (_a = config[key]) !== null && _a !== void 0 ? _a : '';
        }
    });
    document.querySelectorAll('[data-year]').forEach((node) => {
        node.textContent = String(new Date().getFullYear());
    });
    if (!config.email) {
        document.querySelectorAll('.setup-warning').forEach((node) => {
            node.style.display = 'block';
        });
    }
})();
