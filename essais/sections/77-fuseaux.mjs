/* Le fuseau du téléphone, version 242. Les données sont à l'heure de Paris : un
   téléphone réglé ailleurs doit lire les mêmes écrans, mot pour mot. */
import { FAIN, amorceA } from "../faux-services.mjs";
import { RACINE_HTTP, ouvrirPage, reposer } from "../banc.mjs";

export const titre = "Le fuseau du téléphone";
export const avecPage = false;

/* 9 h à Paris : 3 h à Montréal, 16 h à Tokyo. À 0 h 20, Montréal est encore la
   veille : le jour change en plus de l'heure. */
const INSTANTS = ["2026-08-18T09:00:00+02:00", "2026-08-19T00:20:00+02:00"];

export default async T => {
  const { nav, ok, brancherRoutes } = T;
  const lire = async (fuseau, instant) => {
    const c = await nav.newContext({ viewport: { width: 390, height: 844 }, locale: "fr-FR",
      timezoneId: fuseau, isMobile: true, hasTouch: true });
    await c.addInitScript(amorceA(FAIN, instant));
    await brancherRoutes(c);
    const p = await c.newPage();
    const ecrans = {};
    const prendre = async nom => {
      await reposer(p, 10000);
      const texte = () => p.evaluate(() => document.getElementById("ecran").innerText);
      /* L'écran est lu quand deux lectures à une seconde d'écart concordent. */
      let avant = null, lu = await texte();
      for (let k = 0; k < 15 && lu !== avant; k++) { await p.waitForTimeout(1000); avant = lu; lu = await texte(); }
      ecrans[nom] = lu;
    };
    await ouvrirPage(p, RACINE_HTTP);
    /* La porte de l'air paraît la dernière : la réponse est déjà reçue quand
       l'écran se refait, et une machine lente se lisait entre les deux. */
    await p.waitForFunction(() => /^Air$/m.test(document.getElementById("ecran").innerText), null, { timeout: 20000 }).catch(() => {});
    await prendre("accueil");
    await p.locator('[data-onglet="ciel"]').click();
    for (const quel of ["soleil", "lune", "etoiles"]) {
      await p.locator(`[data-ciel="${quel}"]`).click();
      await prendre(quel);
    }
    await p.locator('[data-onglet="semaine"]').click();
    await prendre("avenir");
    const bornes = await p.evaluate(async () => {
      const V = await import("/src/vigilance.js");
      const t = Date.parse("2026-08-18T09:00:00+02:00");
      return [V.bornePrecedente(t), V.borneSuivante(t)].map(x => new Date(x).toISOString().slice(0, 16)).join(" ; ");
    });
    await c.close();
    return { ecrans, bornes };
  };

  const ecarts = [], bornes = [];
  for (const instant of INSTANTS) {
    const [paris, ...autres] = await Promise.all(
      ["Europe/Paris", "America/Montreal", "Asia/Tokyo"].map(f => lire(f, instant)));
    autres.forEach((a, k) => {
      for (const [nom, texte] of Object.entries(paris.ecrans)) {
        const la = texte.split("\n"), lb = a.ecrans[nom].split("\n");
        const i = la.findIndex((x, n) => x !== lb[n]);
        if (i >= 0 || lb.length !== la.length) {
          ecarts.push(`${["Montréal", "Tokyo"][k]}, ${nom}, ${instant.slice(5, 16)} : « ${la[i]} » devient « ${lb[i]} »`);
        }
      }
    });
    bornes.push(paris.bornes, ...autres.map(a => a.bornes));
  }
  ok("un téléphone réglé à Montréal ou à Tokyo lit les mêmes écrans qu'à Paris",
    ecarts.length === 0, ecarts.slice(0, 12).join(" | "));
  ok("les bornes de publication de la vigilance sont à l'heure de Paris",
    bornes.every(b => b === "2026-08-18T04:00 ; 2026-08-18T14:00"), bornes.join(" | "));
};
