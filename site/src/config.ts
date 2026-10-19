/*
 * ÚNICO LUGAR PARA EDITAR — vale para todas as páginas do site (depois rode `npm run site:build`).
 * developer: nome da empresa responsável pelo app (aparece como controladora dos dados).
 * email:     e-mail de contato/suporte para pedidos de privacidade (o mesmo da ficha da loja).
 * document:  CNPJ ou CPF (opcional — deixe vazio se não quiser mostrar).
 * updated:   data desta versão das políticas (AAAA-MM-DD). Troque sempre que mudar o texto.
 */
interface SiteConfig {
  readonly developer: string;
  readonly email: string;
  readonly document: string;
  readonly updated: string;
}

interface Window {
  SITE_CONFIG?: SiteConfig;
}

window.SITE_CONFIG = {
  developer: 'Enter Teiment',
  email: 'onltrabalho@gmail.com',
  document: '',
  updated: '2026-10-19',
};
