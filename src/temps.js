/* Le temps qu'il fait, peint sur une toile.

   Le ciel de l'accueil porte la prévision plutôt qu'un décor : la couverture
   nuageuse donne les nuages, le code de temps sensible donne la précipitation
   et le brouillard, la lame d'eau donne l'intensité, le vent donne la dérive.

   Deux familles de nuages, parce que ce sont deux objets et non deux réglages
   du même. Les cumulus sont des masses isolées qui passent devant le ciel. La
   nappe est une couche continue vue par en dessous, dont seule la base se voit.
   Un ciel couvert n'est pas un ciel qui aurait beaucoup de cumulus.

   La toile se pose devant celle de l'astre : un nuage passe devant le Soleil,
   non derrière. Elle suit le même contrat que `feu.js` et `relief.js`, une
   toile animée à la fois, trente images par seconde, arrêt hors écran. */

import * as CielGL from "./ciel-gl.js";

const melangeRVB = (a, b, t) => a.map((v, k) => Math.round(v + (b[k] - v) * t));
const rgba = (v, a) => `rgba(${v[0]},${v[1]},${v[2]},${a})`;
const borne = (v, a, b) => Math.max(a, Math.min(b, v));

const NOIR = [14, 18, 26];
const NUIT_CLAIR = [66, 77, 100];
const NUIT_SOMBRE = [29, 34, 48];
const BLANC_CIEL = [238, 242, 248];

const luma = v => 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2];
const griser = (v, k) => {
  const l = Math.round(luma(v));
  return melangeRVB(v, [l, l, l], k);
};

/* ---------- De la prévision aux grandeurs du dessin ---------- */

const NEIGE = [71, 73, 75, 77, 85, 86];
const AVERSE = [80, 81, 82];
const ORAGE = [95, 96, 99];

/* La couverture nuageuse manque à la charge de secours, qui ne porte que le
   code. Chaque code en implique une, faute de quoi une pluie tomberait d'un
   ciel vide. */
function couvertureDe(code) {
  if (code === 0) return 5;
  if (code === 1 || code === 2) return 42;
  if (code === 3) return 95;
  if (code === 45 || code === 48) return 85;
  if (ORAGE.includes(code)) return 96;
  if (AVERSE.includes(code)) return 72;
  if (NEIGE.includes(code)) return 88;
  if (code >= 51 && code <= 67) return 92;
  return 60;
}

/* La couverture décide seule de la forme du ciel. La nappe prend le relais des
   cumulus passé les deux tiers : au-delà, les masses isolées se rejoignent en
   couche, et celles qui subsistent passent dessous. */
export function depuis(code, nua, mm) {
  const n = borne((nua ?? couvertureDe(code)) / 100, 0, 1);
  const brouillard = code === 45 || code === 48 ? 0.85 : 0;
  const neige = NEIGE.includes(code);
  const orage = ORAGE.includes(code);
  const mouille = orage || neige || AVERSE.includes(code) || (code >= 51 && code <= 67);

  /* Sous une couche fermée il ne reste aucune masse isolée : le plafond est
     continu, et ce qui subsistait se lisait comme un ballon suspendu devant
     lui. Les cumulus s'éteignent donc exactement là où la nappe se ferme. */
  const nappe = borne((n - 0.62) / 0.30, 0, 1);
  const cumulus = Math.min(1, n * 1.15) * (1 - nappe);
  /* Le code annonce la pluie pour l'heure en cours, la lame peut y valoir zéro :
     un ciel de pluie sans une goutte se lirait comme un défaut. */
  const lame = mouille ? borne((mm ?? 0) * 1.6, 1.2, 10) : 0;

  return {
    cumulus, nappe, lame, brouillard, orage, couv: n,
    genre: mouille ? (neige ? "neige" : "pluie") : "",
  };
}

/* Ce que la couche cache de l'astre. Sous une nappe fermée le Soleil ne se voit
   plus du tout : le laisser pâle suspendrait un disque au travers du plafond.
   Au-delà de ce seuil, la vue ne dessine plus l'astre et seule reste la lueur
   peinte dans la couche. */
export const SEUIL_VOILE = 0.8;
export const voileDe = p => Math.min(0.96, p.nappe * 0.92 + p.brouillard * 0.78);

/* Le plomb du ciel vient de l'eau que la couche porte, non de sa fermeture.
   Les deux étaient confondus : une couche fermée poussait à quatre-vingt-douze
   pour cent vers le noir, et un couvert sec de plein jour devenait un mur
   d'ardoise. Un plafond fermé sans pluie est au contraire une grande source
   diffuse, très claire. Ce qui l'assombrit, c'est la lame d'eau, l'orage, et
   accessoirement l'épaisseur de la couche. */
export const plombDe = p => Math.min(1,
  p.nappe * 0.20 + (p.genre === "pluie" ? 0.34 : p.genre ? 0.20 : 0)
  + p.lame * 0.055 + (p.orage ? 0.22 : 0)) * (1 - 0.85 * p.brouillard);

/* La descente du plafond. Le bord festonné n'a de sens que tant que la couche
   se déchire : on ne passe sous un plafond que par ses trous. Fermé, il remplit
   le champ, et la bande de ciel nu qu'il laissait sous lui faisait lire le
   panneau comme une mer grise vue d'avion. Le bord glisse donc hors du cadre à
   mesure que la couverture se ferme. */
export const fermetureDe = p => borne((p.nappe - 0.45) / 0.55, 0, 1);

/* Les rayons des deux disques, en points, tels que les peignent `feu.js` et
   `relief.js` sur leur toile de trois cents. La lueur qui traverse la couche
   s'en sert pour donner au disque deviné la taille du vrai. */
export const RAYON_ASTRE = { soleil: 57, lune: 46.5 };

/* La clarté du ciel peint, au bas du panneau, de zéro à un. Le titre est écrit
   en blanc dessus : les voiles de lisibilité doivent donc savoir sur quoi ils
   tombent. Un plafond de plein jour est clair, et les voiles calibrés pour un
   ciel bleu n'y suffisaient plus, le nom du jour passant à deux virgule quatre
   de contraste. */
export function clarteDe(ciel, p) {
  /* Sans plafond, rien à compenser : le ciel nu et sa brume d'horizon étaient
     déjà la surface sur laquelle les voiles ont été réglés. C'est la couche qui
     change la donne, et seulement elle. */
  const part = borne((p.nappe - 0.35) / 0.35, 0, 1);
  if (!part) return 0;
  const c = couleurs(ciel, Math.max(p.cumulus, p.nappe), plombDe(p));
  return borne(part * luma(melangeRVB(c.clair, c.sombre, 0.28)) / 255, 0, 1);
}

/* La teinte des blocs de l'accueil plein ciel, version 223 : la couleur du
   ciel du moment, grisée à mesure que la couche se ferme et que l'eau la
   plombe, puis assombrie d'un tiers pour que le texte blanc s'y lise. Rend
   « r g b », pour une couleur CSS à opacité variable. */
export function teinteBlocs(ciel, p) {
  const couv = Math.max(p.cumulus, p.nappe);
  let t = melangeRVB(ciel.hautRVB, [92, 102, 116], Math.min(1, couv * 0.7 + plombDe(p) * 0.3));
  t = melangeRVB(t, [14, 24, 40], 0.5);
  return t.join(" ");
}

/* Écrit les grandeurs sur la toile. La toile porte tout ce qu'il faut pour se
   peindre : la boucle n'a pas d'état à retenir entre deux rendus d'écran. */
export function attributs(p, ciel, vent, astre) {
  const a = {
    "data-cumulus": p.cumulus.toFixed(3),
    "data-nappe": p.nappe.toFixed(3),
    "data-lame": p.lame.toFixed(2),
    "data-genre": p.genre,
    "data-brouillard": p.brouillard.toFixed(2),
    "data-orage": p.orage ? "1" : "",
    "data-vent": Math.round(vent),
    "data-bas": ciel.basRVB.join(","),
    "data-haut": ciel.hautRVB.join(","),
    "data-nuit": ciel.nuit.toFixed(3),
    "data-chaud": ciel.chaud.toFixed(3),
    "data-astre": astre ? astre.sorte : "",
    "data-ax": astre ? astre.x.toFixed(4) : "",
    "data-ay": astre ? astre.y.toFixed(4) : "",
    /* La couverture totale, et les trois étages de l'heure en cours et de
       la suivante quand la prévision les porte : le ciel WebGL s'en sert,
       version 218. */
    "data-couv": Number.isFinite(p.couv) ? p.couv.toFixed(3) : "",
    "data-etages": Array.isArray(p.etages) ? p.etages.map(v => Math.round(Number(v) || 0)).join(",") : "",
  };
  return Object.entries(a).map(([c, v]) => `${c}="${v}"`).join(" ");
}

function lire(cv) {
  const d = cv.dataset;
  const rvb = s => (s || "0,0,0").split(",").map(Number);
  return {
    cumulus: Number(d.cumulus) || 0,
    nappe: Number(d.nappe) || 0,
    lame: Number(d.lame) || 0,
    genre: d.genre || "",
    brouillard: Number(d.brouillard) || 0,
    orage: d.orage === "1",
    vent: Number(d.vent) || 0,
    ciel: {
      basRVB: rvb(d.bas), hautRVB: rvb(d.haut),
      nuit: Number(d.nuit) || 0, chaud: Number(d.chaud) || 0,
    },
    astre: d.astre ? { sorte: d.astre, x: Number(d.ax), y: Number(d.ay) } : null,
    couv: d.couv === undefined || d.couv === "" ? null : Number(d.couv),
    etages: d.etages ? d.etages.split(",").map(Number) : null,
  };
}

/* ---------- Couleurs ---------- */

/* Un nuage n'a pas de couleur propre : il prend celle du ciel, plus clair
   dessus, plus sombre dessous, d'autant plus gris que le ciel se couvre et
   d'autant plus plombé que la lame d'eau est forte. */
function couleurs(ciel, couv, sombreur) {
  const blanc = [255, 255, 255];
  const n = ciel.nuit;
  let clair = melangeRVB(ciel.basRVB, blanc, Math.max(0, 0.88 - 0.28 * couv));
  let sombre = melangeRVB(ciel.hautRVB, blanc, Math.max(0, 0.16 - 0.10 * couv));

  /* Une couche fermée ne porte pas de couleur, elle diffuse. Le bleu du zénith
     la traversait presque intact et faisait, de jour, une teinte d'ardoise là où
     un ciel couvert est un gris neutre et lumineux. Elle se désature donc et se
     relève à mesure qu'elle se ferme. De nuit rien de tel : c'est le
     renversement ci-dessous qui l'éclaire. */
  const jour = 1 - n;
  if (couv > 0.45 && jour > 0.01) {
    const k = Math.min(1, (couv - 0.45) / 0.45) * jour;
    clair = melangeRVB(griser(clair, 0.58 * k), BLANC_CIEL, 0.30 * k);
    sombre = melangeRVB(griser(sombre, 0.72 * k), BLANC_CIEL, 0.16 * k);
  }

  /* De nuit le nuage ne prend plus sa couleur du ciel : il reste plus clair que
     lui, éclairé par en dessous. Sans ce renversement, une nuit couverte ne
     serait qu'un rectangle noir. */
  if (n > 0) {
    clair = melangeRVB(clair, NUIT_CLAIR, n);
    sombre = melangeRVB(sombre, NUIT_SOMBRE, n);
  }

  /* Au ras de l'horizon la lumière est rousse, et c'est le dessous des nuages
     qu'elle prend en premier : un nuage blanc froid sur un ciel de couchant se
     lit comme un décalque. */
  if (ciel.chaud > 0 && n < 1) {
    clair = melangeRVB(clair, [255, 198, 146], ciel.chaud * 0.34 * (1 - n));
    sombre = melangeRVB(sombre, [196, 132, 116], ciel.chaud * 0.40 * (1 - n));
  }

  // La nuit a déjà tout assombri : la lame d'eau n'y ajoute presque rien.
  const s = sombreur * (1 - 0.72 * n);
  if (s > 0) {
    clair = melangeRVB(clair, NOIR, s * 0.72);
    sombre = melangeRVB(sombre, NOIR, s * 0.78);
  }

  // Ce qui reste de lumière : les crêtes ne brillent que s'il y en a.
  return { clair, sombre, lumiere: (1 - 0.82 * s) * (1 - 0.5 * n) };
}

/* Le ciel d'un lieu réduit à deux couleurs, tel qu'il paraîtrait en fond
   d'accueil. Sans couche, le ciel reste le ciel, à peine grisé par les cumulus.
   Sous une couche fermée, c'est la couche qu'on voit, sombre au zénith et claire
   vers l'horizon : c'est elle qui donne les deux couleurs. Un ciel couvert n'est
   pas un ciel bleu avec un nuage dessus. */
export function fond(ciel, p) {
  const couv = Math.max(p.cumulus, p.nappe);
  /* Le plomb est de moitié : sur une bande de soixante points il n'y a ni base
     claire ni horizon pour le compenser, et un ciel de pluie y virait au noir. */
  const sombreur = plombDe(p) * 0.5;
  const c = couleurs(ciel, couv, sombreur);
  const k = p.nappe;
  const rvb = v => `rgb(${v[0]},${v[1]},${v[2]})`;
  /* Le mélange est plus clair que dans le bandeau : sur une bande de soixante
     points, le sommet sombre d'une couche occupe la moitié de la hauteur, là où
     il n'en occupe qu'un tiers sur trois cents. Repris tel quel, un ciel couvert
     y virait au noir. */
  return {
    haut: rvb(melangeRVB(melangeRVB(ciel.hautRVB, c.sombre, 0.22 * (1 - k)),
      melangeRVB(c.clair, c.sombre, 0.60), k)),
    bas: rvb(melangeRVB(melangeRVB(ciel.basRVB, c.clair, 0.30 * (1 - k)),
      melangeRVB(c.clair, c.sombre, 0.06), k)),
  };
}

/* ---------- Silhouettes ---------- */

// Le flou de toile manque à quelques navigateurs : le dessin tient sans lui.
function flouPossible(x) {
  try { x.filter = "blur(2px)"; const bon = x.filter !== "none"; x.filter = "none"; return bon; }
  catch { return false; }
}

/* Un nuage est une masse, pas un tas de bulbes. Les formes pleines s'unissent
   donc sans se compter, un flou adoucit le pourtour, une seconde passe
   resserrée raffermit l'intérieur, et la couleur vient à la fin d'un seul tenant
   sur la silhouette obtenue. Superposer des dégradés translucides rendrait
   chaque bulbe visible et saturerait toute la vignette. */
function masse(L, H, tracer, modeler, flou, haut, bas, y0, y1, deborde) {
  const D = deborde || 0;
  const mq = document.createElement("canvas");
  mq.width = L + D * 2; mq.height = H;
  const q = mq.getContext("2d");
  q.translate(D, 0);
  q.fillStyle = "#FFFFFF";
  tracer(q);

  /* Le flou se pose sur le masque entier, débord compris, et la découpe vient
     après, sans filtre. Un `drawImage` filtré découpe sa source avant de la
     flouter : le débord ne servait alors à rien, le bord de la couche était
     flouté contre du vide, et son raccord sautait de six points à chaque
     répétition, une couture verticale en plein ciel. */
  const fl = document.createElement("canvas");
  fl.width = mq.width; fl.height = H;
  const fx = fl.getContext("2d");
  const ok = flouPossible(fx);
  if (ok) fx.filter = `blur(${flou}px)`;
  fx.drawImage(mq, 0, 0);
  if (ok) {
    fx.filter = `blur(${(flou * 0.45).toFixed(2)}px)`;
    fx.globalCompositeOperation = "lighter";
    fx.globalAlpha = 0.9;
    fx.drawImage(mq, 0, 0);
    fx.filter = "none";
    fx.globalAlpha = 1;
  }

  const cv = document.createElement("canvas");
  cv.width = L; cv.height = H;
  const x = cv.getContext("2d");
  x.drawImage(fl, D, 0, L, H, 0, 0, L, H);

  x.globalCompositeOperation = "source-in";
  const g = x.createLinearGradient(0, y0, 0, y1);
  g.addColorStop(0, rgba(haut, 1));
  g.addColorStop(0.46, rgba(melangeRVB(haut, bas, 0.14), 1));
  g.addColorStop(0.72, rgba(melangeRVB(haut, bas, 0.44), 1));
  g.addColorStop(0.92, rgba(melangeRVB(haut, bas, 0.86), 1));
  g.addColorStop(1, rgba(bas, 1));
  x.fillStyle = g;
  x.fillRect(0, 0, L, H);

  /* L'union efface les bords intérieurs : la masse serait un ballon. Le modelé
     les rend, un ventre sombre et une crête claire par bourgeon, en dégradés qui
     s'éteignent avant leur bord et découpés sur la silhouette, de sorte
     qu'aucun contour de bulbe ne ressorte. */
  if (modeler) {
    x.globalCompositeOperation = "source-atop";
    modeler(x);
  }
  return cv;
}

/* La masse doit tenir dans sa vignette, marge comprise : le flou serait tranché
   au bord. Elle est donc ramenée à l'échelle et posée sur la ligne basse,
   quelles que soient les formes tirées. */
function ajuster(formes, L, H, marge) {
  let x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity;
  for (const s of formes) {
    x0 = Math.min(x0, s[0] - s[2]); x1 = Math.max(x1, s[0] + s[2]);
    y0 = Math.min(y0, s[1] - s[3]); y1 = Math.max(y1, s[1] + s[3]);
  }
  const k = Math.min(1, (L - 2 * marge) / (x1 - x0), (H - 2 * marge) / (y1 - y0));
  const dx = L / 2 - ((x0 + x1) / 2) * k;
  const dy = (H - marge) - y1 * k;
  return { haut: y0 * k + dy,
    formes: formes.map(s => [s[0] * k + dx, s[1] * k + dy, s[2] * k, s[3] * k]) };
}

/* Huit cumulus et une nappe, dessinés une fois par teinte. Les motifs coûteux
   se gardent : chaque image ne fait que composer des images prêtes. */
const MOTIFS = new Map();
const MARGE = 16;

function motifs(cle, c, fer, poids = 1) {
  if (MOTIFS.has(cle)) return MOTIFS.get(cle);
  let graine = 20260821;
  const alea = () => (graine = (graine * 1664525 + 1013904223) >>> 0) / 4294967296;

  const cumulus = [];
  for (let k = 0; k < 8; k++) {
    const L = 360, H = 240;
    // Étalé et plat, ou étroit et bourgeonnant : la variété tient à cela.
    const etale = alea();
    const etendue = L * (0.46 + etale * 0.40);
    const relief = 0.24 + (1 - etale) * 0.36;
    const assise = H * 0.80;
    const formes = [];

    const bulbes = 5 + Math.floor(alea() * 5);
    for (let b = 0; b < bulbes; b++) {
      const p = b / (bulbes - 1);
      const bx = L * 0.5 + (p - 0.5) * etendue + (alea() - 0.5) * L * 0.05;
      const haut = Math.pow(Math.sin(p * Math.PI), 0.5) * (0.45 + alea() * 0.55);
      const r = H * (0.11 + haut * relief);
      /* Chaque bourgeon repose sur la ligne de base, il ne la traverse pas :
         c'est ce qui donne au cumulus son dessous plat. La ligne ondule
         légèrement, une droite d'un bord à l'autre se verrait. */
      const base = assise + (alea() - 0.5) * H * 0.045;
      formes.push([bx, base - r * 0.97, r * (0.9 + alea() * 0.25), r]);
    }
    // Les nuages étroits bourgeonnent : un second étage les fait monter.
    if (etale < 0.5) {
      const combien = 1 + Math.floor(alea() * 3);
      for (let b = 0; b < combien; b++) {
        const r = H * (0.08 + alea() * 0.10);
        formes.push([L * 0.5 + (alea() - 0.5) * etendue * 0.6,
          assise - H * (0.30 + alea() * 0.22) - r * 0.3, r, r]);
      }
    }
    // Le plancher : quatre galettes qui comblent les creux entre bourgeons.
    for (let b = 0; b < 4; b++) {
      const ry = H * (0.045 + alea() * 0.03);
      formes.push([L * 0.5 + (alea() - 0.5) * etendue * 0.62,
        assise - ry * 0.94, etendue * (0.16 + alea() * 0.13), ry]);
    }

    const a = ajuster(formes, L, H, MARGE);
    const tetes = a.formes.slice(0, bulbes);
    cumulus.push(masse(L, H, q => {
      for (const [fx, fy, rx, ry] of a.formes) {
        q.beginPath(); q.ellipse(fx, fy, rx, ry, 0, 0, Math.PI * 2); q.fill();
      }
    }, x => {
      /* Chaque bourgeon est modelé dans son propre repère : le dégradé est tracé
         en cercle puis aplati à la forme du bourgeon. */
      const lobe = (fx, fy, rx, ry, dy, r, arrets) => {
        x.save();
        x.translate(fx, fy + ry * dy); x.scale(1, ry / rx); x.translate(-fx, -(fy + ry * dy));
        const g = x.createRadialGradient(fx, fy + ry * dy, 0, fx, fy + ry * dy, rx * r);
        for (const [p, coul] of arrets) g.addColorStop(p, coul);
        x.fillStyle = g;
        x.beginPath(); x.arc(fx, fy + ry * dy, rx * r, 0, Math.PI * 2); x.fill();
        x.restore();
      };
      for (const [fx, fy, rx, ry] of tetes) {
        lobe(fx, fy, rx, ry, 0.34, 1.15, [
          [0, rgba(c.sombre, 0.46)], [0.46, rgba(c.sombre, 0.24)],
          [0.78, rgba(c.sombre, 0.07)], [1, rgba(c.sombre, 0)]]);
        const cl = c.lumiere;
        lobe(fx, fy, rx, ry, -0.52, 1.30, [
          [0, `rgba(255,255,255,${(0.32 * cl).toFixed(3)})`],
          [0.44, `rgba(255,255,255,${(0.16 * cl).toFixed(3)})`],
          [1, "rgba(255,255,255,0)"]]);
      }
      // L'ombre portée sous la masse : elle assied la base sur sa ligne.
      const bas = H - MARGE;
      const ob = x.createLinearGradient(0, bas - H * 0.17, 0, bas);
      ob.addColorStop(0, rgba(c.sombre, 0));
      ob.addColorStop(1, rgba(c.sombre, 0.34));
      x.fillStyle = ob;
      x.fillRect(0, bas - H * 0.17, L, H * 0.17);
    }, 6, c.clair, c.sombre, a.haut, H - MARGE));
  }

  /* La nappe. Sa base ondule sur trois périodes et s'alourdit de lobes ; les
     trois périodes se referment sur la largeur, la couche défile donc sans
     couture. Le masque déborde de part et d'autre pour que le flou ne laisse pas
     une couture claire au raccord. */
  const NL = 720, NH = 300, ND = 72;
  /* Cinq périodes d'amplitude décroissante, qui se referment toutes sur la
     largeur. Une couche vue par en dessous n'a pas d'arches : son bord est une
     ligne irrégulière et molle. Dix lobes ronds posés dessus en faisaient une
     frise de cercles, que l'œil comptait un à un. */
  const base = u => NH * 0.72
    + Math.sin(u * Math.PI * 2 + 0.4) * NH * 0.050
    + Math.sin(u * Math.PI * 6 + 1.1) * NH * 0.030
    + Math.sin(u * Math.PI * 10 + 2.2) * NH * 0.020
    + Math.sin(u * Math.PI * 18 + 0.7) * NH * 0.012
    + Math.sin(u * Math.PI * 30 + 3.4) * NH * 0.006;

  /* Les lobes ne bombent plus le bord, ils l'épaississent. Larges, plats,
     nombreux et chevauchants, ils se fondent en une lisière irrégulière.

     Leur hauteur varie autant que leur largeur : posés tous à la même profondeur
     sous la base, vingt-deux lobes alignaient leur crête et rendaient au ciel la
     ligne droite qu'on venait de lui retirer. */
  const lobes = [];
  for (let b = 0; b < 22; b++) {
    const u = (b + 0.5) / 22 + (alea() - 0.5) * 0.045;
    const rx = NH * (0.09 + alea() * 0.12);
    const ry = rx * (0.24 + alea() * 0.16);
    lobes.push([u, rx, ry, (alea() - 0.35) * rx * 0.45]);
  }

  /* Des trainées dans le corps de la couche, longues, molles, claires et
     sombres. Un plafond vu du sol n'est pas une teinte plate : il est marbré
     dans le sens du vent, sans arêtes. Six taches rondes à dix pour cent
     d'opacité, sur un motif de sept cent vingt points ramené au panneau,
     disparaissaient purement et simplement. */
  /* Deux échelles, parce qu'un plafond en a deux : de longues ondes qui font sa
     structure, et un grain plus fin par-dessus qui l'empêche de se lire comme du
     métal poli. Une seule échelle, si contrastée soit-elle, ne donne qu'un
     dégradé sale. */
  const trainees = [];
  for (let b = 0; b < 32; b++) {
    const rx = NH * (0.13 + alea() * 0.20);
    trainees.push([alea(), rx, rx * (0.16 + alea() * 0.22),
      NH * (0.02 + alea() * 0.62), alea() < 0.45, 0.30, 0.13]);
  }
  for (let b = 0; b < 96; b++) {
    const rx = NH * (0.035 + alea() * 0.045);
    trainees.push([alea(), rx, rx * (0.26 + alea() * 0.34),
      NH * (0.02 + alea() * 0.64), alea() < 0.5, 0.20, 0.08]);
  }

  const nappe = masse(NL, NH, q => {
    q.beginPath();
    q.moveTo(-ND - 4, -60); q.lineTo(NL + ND + 4, -60);
    for (let i = NL + ND + 4; i >= -ND - 4; i -= 4) q.lineTo(i, base(((i / NL) % 1 + 1) % 1));
    q.closePath(); q.fill();
    for (const [u, rx, ry, dy] of lobes) {
      for (const t of [-1, 0, 1]) {
        const bx = (u + t) * NL;
        if (bx < -ND - rx || bx > NL + ND + rx) continue;
        q.beginPath();
        q.ellipse(bx, base(u) - ry * 0.55 + dy, rx, ry, 0, 0, Math.PI * 2);
        q.fill();
      }
    }
  }, x => {
    /* Les lobes se creusent par dessous : c'est ce qui donne son épaisseur à la
       couche, qui autrement se lirait comme un simple bandeau. Le modelé suit
       leur forme aplatie, et reste léger : ils sont deux fois plus nombreux
       qu'avant et se superposent. */
    const tache = (cx, cy, rx, ry, coul, a0, a1) => {
      x.save();
      x.translate(cx, cy);
      x.scale(1, Math.max(0.10, ry / rx));
      const g = x.createRadialGradient(0, 0, 0, 0, 0, rx * 1.15);
      g.addColorStop(0, rgba(coul, a0));
      g.addColorStop(0.55, rgba(coul, a1));
      g.addColorStop(1, rgba(coul, 0));
      x.fillStyle = g;
      x.fillRect(-rx * 1.2, -rx * 1.2, rx * 2.4, rx * 2.4);
      x.restore();
    };

    for (const [u, rx, ry, dy] of lobes) {
      for (const t of [-1, 0, 1]) {
        const bx = (u + t) * NL, by = base(u) - ry * 0.55 + dy;
        if (bx < -rx * 2 || bx > NL + rx * 2) continue;
        tache(bx, by + ry * 0.5, rx, ry, c.sombre, 0.26, 0.13);
      }
    }

    /* Le marbré du plafond. Les trainées claires comptent autant que les
       sombres : c'est leur alternance qui fait lire une couche, une suite
       d'ombres seules ne faisant qu'un dégradé sale. */
    for (const [u, rx, ry, ty, claire, a0, a1] of trainees) {
      for (const t of [-1, 0, 1]) {
        const bx = (u + t) * NL;
        if (bx < -rx * 2 || bx > NL + rx * 2) continue;
        tache(bx, ty, rx, ry, claire ? c.clair : c.sombre, a0, a1);
      }
    }

    // Le ventre de la couche s'assombrit vers son bord.
    const g = x.createLinearGradient(0, NH * 0.40, 0, NH * 0.90);
    g.addColorStop(0, rgba(c.sombre, 0));
    g.addColorStop(1, rgba(c.sombre, 0.30));
    x.fillStyle = g;
    x.fillRect(0, NH * 0.40, NL, NH * 0.50);

    /* Le bord bas se dilue. Une couche n'a pas de découpe nette par en dessous,
       et de nuit, où elle est plus claire que le ciel, une découpe nette
       dessinait tout le contour au trait. */
    x.save();
    x.globalCompositeOperation = "destination-out";
    const f = x.createLinearGradient(0, NH * 0.60, 0, NH * 0.93);
    f.addColorStop(0, "rgba(0,0,0,0)");
    f.addColorStop(1, "rgba(0,0,0,0.45)");
    x.fillStyle = f;
    x.fillRect(0, NH * 0.60, NL, NH * 0.33);
    x.restore();
    /* Le dégradé du ventre couvre la hauteur qu'on voit d'elle, non la hauteur
       du motif. Fermée, la couche est agrandie et son bord passe sous le cadre :
       le panneau ne montrait plus que le premier tiers de la rampe, et cette
       tranche étroite se lisait comme un aplat. */
  }, 9, melangeRVB(c.clair, c.sombre, 0.86), melangeRVB(c.clair, c.sombre, 0.28),
    0, NH * (0.78 - 0.21 * fer), ND);

  /* Le plafond, pour une couche qui se ferme, repris le 28 septembre 2026 :
     Jérôme trouvait le ciel couvert laid, et il l'était. La nappe fermée ne
     montrait plus que son haut sombre et son marbré, un flou sans forme qui se
     lisait comme une vitre sale, la nuit surtout.

     Le plafond est fait de rangées de nuages aplatis et soudés, comme un ciel
     de stratocumulus : larges en haut du cadre, au-dessus de soi, de plus en
     plus petits et serrés vers l'horizon. Les rangées proches recouvrent les
     lointaines. Chacune a le sommet clair et la base plus sombre, si bien que
     leur recouvrement dessine des bancs nets. Aucun ciel ne reste visible entre
     elles : un nuage isolé devant un plafond se lisait comme un ballon, ce que
     la nappe avait voulu éviter. Le motif se répète sans couture. */
  /* Repris le jour même, sur une photo du ciel réel envoyée par Jérôme : un
     couvert sec de plein jour est clair et lumineux, gris bleuté pâle, et ses
     nuages sont plus clairs que le fond. Le premier plafond reprenait pour le
     jour les teintes réglées sur la nuit, et se lisait comme un ciel d'orage.
     Le poids, qui vaut le plomb de l'eau ou la nuit, règle désormais les
     teintes : léger, le plafond est pâle et ses bases à peine plus sombres ;
     lourd, il retrouve les teintes validées pour la nuit et la pluie. */
  const lourd = poids;
  const mix = (leger, plein) => leger + (plein - leger) * lourd;
  const PL = 720, PH = 300, RANGS = 5;
  const plafond = document.createElement("canvas");
  plafond.width = PL; plafond.height = PH;
  const px = plafond.getContext("2d");
  const fondP = px.createLinearGradient(0, 0, 0, PH);
  fondP.addColorStop(0, rgba(melangeRVB(c.clair, c.sombre, mix(0.34, 0.80)), 1));
  fondP.addColorStop(1, rgba(melangeRVB(c.clair, c.sombre, mix(0.16, 0.42)), 1));
  px.fillStyle = fondP;
  px.fillRect(0, 0, PL, PH);
  for (let r = RANGS - 1; r >= 0; r--) {
    const f = r / (RANGS - 1);
    /* Des rangées trop régulières s'empilaient vers l'horizon en fines bandes,
       comme des stores. Les cellules varient donc du simple au double, chaque
       rangée ondule sur toute sa longueur, et les rangées lointaines restent
       assez épaisses pour ne pas se réduire à un trait. */
    const sz = PH * (0.38 - 0.24 * f);
    const yc = PH * (0.07 + 0.86 * Math.pow(f, 0.75));
    const n = Math.max(3, Math.round(PL / (sz * 1.25)));
    const phase = alea() * Math.PI * 2, ondes = 1 + Math.floor(alea() * 3);
    const cellules = [];
    for (let k = 0; k < n; k++) {
      const u = (k + 0.5 + (alea() - 0.5) * 0.7) / n;
      cellules.push([u, sz * (0.60 + alea() * 0.85),
        yc + Math.sin(u * Math.PI * 2 * ondes + phase) * sz * 0.22 + (alea() - 0.5) * sz * 0.40,
        0.30 + alea() * 0.14]);
    }
    const forme = (q, cx, cy, rx, ap) => {
      q.beginPath(); q.ellipse(cx, cy, rx, rx * ap, 0, 0, Math.PI * 2); q.fill();
      q.beginPath(); q.ellipse(cx - rx * 0.46, cy + rx * 0.08, rx * 0.62, rx * 0.25, 0, 0, Math.PI * 2); q.fill();
      q.beginPath(); q.ellipse(cx + rx * 0.50, cy + rx * 0.07, rx * 0.56, rx * 0.23, 0, 0, Math.PI * 2); q.fill();
    };
    const D = Math.ceil(sz * 1.4);
    const rang = masse(PL, PH, q => {
      for (const [u, rx, cy, ap] of cellules) {
        for (const t of [-1, 0, 1]) forme(q, (u + t) * PL, cy, rx, ap);
      }
    }, x => {
      /* Une crête claire en haut de chaque cellule, un creux sombre dessous :
         c'est ce qui donne du volume à la rangée. */
      for (const [u, rx, cy] of cellules) {
        for (const t of [-1, 0, 1]) {
          const cx = (u + t) * PL;
          if (cx < -rx * 2 || cx > PL + rx * 2) continue;
          for (const [dy, coul, a] of [[-rx * 0.20, c.clair, mix(0.42, 0.30)], [rx * 0.22, c.sombre, mix(0.10, 0.22)]]) {
            x.save();
            x.translate(cx, cy + dy);
            x.scale(1, 0.30);
            const g = x.createRadialGradient(0, 0, 0, 0, 0, rx * 0.95);
            g.addColorStop(0, rgba(coul, a));
            g.addColorStop(1, rgba(coul, 0));
            x.fillStyle = g;
            x.fillRect(-rx, -rx, rx * 2, rx * 2);
            x.restore();
          }
        }
      }
    }, Math.max(1.5, sz * 0.07),
    melangeRVB(c.clair, c.sombre, mix(0.00, 0.06 + 0.26 * f)), melangeRVB(c.clair, c.sombre, mix(0.30 + 0.06 * f, 0.62 + 0.10 * f)),
    yc - sz * 0.36, yc + sz * 0.34, D);
    px.drawImage(rang, 0, 0);
  }

  const out = { cumulus, nappe, plafond };
  if (MOTIFS.size > 6) MOTIFS.delete(MOTIFS.keys().next().value);
  MOTIFS.set(cle, out);
  return out;
}

/* ---------- Le dessin ---------- */

/* Trois plans. Le plus proche est grand, opaque et rapide, le plus lointain
   petit, pâle et lent : c'est la parallaxe qui donne la profondeur. */
const PLANS = [
  { y: 0.47, ech: 0.47, vit: 1.00, alpha: 0.97, n: 4 },
  { y: 0.31, ech: 0.31, vit: 0.58, alpha: 0.86, n: 6 },
  { y: 0.17, ech: 0.20, vit: 0.32, alpha: 0.64, n: 8 },
];

// Suite déterministe : le même ciel à chaque rendu.
const bruit = n => { const v = Math.sin(n * 12.9898) * 43758.5453; return v - Math.floor(v); };

const GOUTTES = [];
for (let k = 0; k < 300; k++) {
  GOUTTES.push({ x: bruit(k + 1), y: bruit(k + 91), v: 0.7 + bruit(k + 181) * 0.6,
    l: 0.5 + bruit(k + 271) * 0.9, p: bruit(k + 361) * Math.PI * 2 });
}

export function dessiner(cv, t) {
  const L = cv.clientWidth, H = cv.clientHeight;
  if (!L || !H) return;
  /* La toile plein écran de l'accueil se dessine moins fin, version 214 :
     les nuages sont flous, et la moitié des pixels en moins allège chaque
     image. */
  const dpr = Math.min(Number(cv.dataset.dprMax) || 2, Math.min(2, window.devicePixelRatio || 1));
  if (cv.width !== Math.round(L * dpr)) {
    cv.width = Math.round(L * dpr); cv.height = Math.round(H * dpr);
  }
  const x = cv.getContext("2d");
  x.setTransform(dpr, 0, 0, dpr, 0, 0);
  x.clearRect(0, 0, L, H);

  const d = lire(cv);
  const ciel = d.ciel;
  const couv = Math.max(d.cumulus, d.nappe);
  /* Le plomb vient de l'eau, non de la fermeture. Le brouillard l'annule : une
     brume est laiteuse, elle éclaire au lieu d'assombrir. */
  const sombreur = plombDe(d);
  const c = couleurs(ciel, couv, sombreur);
  const fer = fermetureDe(d);
  const cle = `${Math.round(couv * 8)}:${Math.round(sombreur * 8)}:`
    + `${Math.round(ciel.nuit * 6)}:${Math.round(ciel.chaud * 6)}:${Math.round(fer * 4)}`;
  /* Le poids du plafond : l'eau l'assombrit, la nuit aussi. Un couvert sec de
     plein jour reste clair ; la clé des motifs porte déjà le plomb et la nuit. */
  const m = motifs(cle, c, Math.round(fer * 4) / 4, Math.max(sombreur, ciel.nuit));

  /* Le vent donne la dérive : cent kilomètres par heure traversent le ciel en
     une vingtaine de secondes, ce qui se voit sans agiter. */
  const derive = 6 + d.vent * 1.9;

  const posePlan = p => {
    const plan = PLANS[p];
    /* Jamais une seule masse sur un plan : isolée au milieu du ciel, elle se
       lit comme un objet posé là plutôt que comme un nuage qui passe. Un plan
       porte donc deux masses au moins, ou aucune. */
    const brut = plan.n * d.cumulus;
    const combien = brut < 0.6 ? 0 : Math.max(2, Math.round(brut));
    if (!combien) return;
    const large = L * 0.9 * plan.ech;
    const pas = (L + large * 1.3) / combien;
    x.save();
    x.globalAlpha = plan.alpha;
    for (let k = 0; k < combien; k++) {
      /* Chaque masse a sa taille propre : sans quoi le ciel se lirait comme une
         frise du même motif répété. */
      const ech = large * (0.72 + bruit(p * 17 + k + 41) * 0.56);
      const dep = k * pas + bruit(p * 31 + k + 7) * pas * 0.6;
      const xx = ((dep + t * derive * plan.vit) % (L + ech)) - ech;
      const yy = H * plan.y - ech * 0.28 + (bruit(p * 53 + k + 3) - 0.5) * H * 0.14;
      const sp = m.cumulus[(p * 3 + k) % m.cumulus.length];
      x.drawImage(sp, xx, yy, ech, ech * (sp.height / sp.width));
    }
    x.restore();
  };

  posePlan(2);
  posePlan(1);

  /* La nappe passe devant les plans lointains et derrière le plan proche : les
     lambeaux bas courent sous la couche, c'est ce qui la situe en hauteur. */
  if (d.nappe > 0) {
    const np = m.nappe;
    /* Le bord de la couche descend hors du cadre à mesure qu'elle se ferme, et
       le motif grandit d'autant : ce qu'on voit alors n'est plus une couche
       posée dans le ciel mais son ventre, sombre au zénith et clair vers
       l'horizon, ce qu'est un plafond vu du sol. Le marbré y gagne la taille
       qui lui manquait. */
    const bord = H * (0.66 + 0.62 * fer);
    const yy = -H * 0.05;
    // Le motif porte sa ligne de base aux soixante-douze centièmes de sa hauteur.
    const haut = (bord - yy) / 0.72;
    const larg = haut * (np.width / np.height);
    const dx = ((t * derive * 0.34) % larg) - larg;
    x.save();
    x.globalAlpha = d.nappe;
    for (let i = 0; i < Math.ceil(L / larg) + 2; i++) {
      x.drawImage(np, dx + larg * i, yy, larg, haut);
    }
    x.restore();
  }
  /* Le plafond se pose sur la nappe à mesure que la couche se ferme, et la
     remplace quand elle est fermée. Il couvre tout le cadre, et défile plus
     lentement que la nappe : il est plus haut qu'elle. */
  if (d.nappe > 0 && fer > 0) {
    const pf = m.plafond;
    const haut = H;
    /* Les tuiles se posent une fois pour toutes, sur des points entiers et en
       se chevauchant d'un point, dans une bande gardée tant que la taille ne
       change pas : posées à des abscisses fractionnaires, elles laissaient
       entre elles un fil. La bande entière, elle, se pose à une abscisse
       fractionnaire. Calée au point entier, elle avançait par sauts d'un point,
       un à-coup toutes les vingt images à trois points par seconde, ce que
       Jérôme a relevé le 28 septembre 2026. */
    const larg = Math.round(haut * (pf.width / pf.height));
    const n = Math.ceil(L / larg) + 1;
    if (!m.bande || m.bande.width !== larg * n || m.bande.height !== haut) {
      const b = document.createElement("canvas");
      b.width = larg * n; b.height = haut;
      const bx = b.getContext("2d");
      for (let i = 0; i < n; i++) bx.drawImage(pf, larg * i, 0, larg + 1, haut);
      m.bande = b;
    }
    const dx = ((t * derive * 0.22) % larg) - larg;
    x.save();
    x.globalAlpha = d.nappe * Math.min(1, fer * 1.25);
    x.drawImage(m.bande, dx, 0);
    if (dx + m.bande.width < L) x.drawImage(m.bande, dx + m.bande.width - 1, 0);
    x.restore();
  }

  /* La lumière de l'astre traversant la couche. Sous un plafond fermé on ne voit
     plus le disque, mais on voit parfaitement où il est : la couche s'y éclaire
     en une tache large, avec un cœur plus vif, et le disque lui-même se devine
     tant que la couche reste mince. Une seule nappe de lumière étalée sur tout
     le panneau, à douze pour cent d'opacité, ne se voyait pas du tout. */
  const voile = voileDe(d);
  if (d.astre && voile > 0.12) {
    const ax = d.astre.x * L, ay = d.astre.y * H;
    const nuit = d.astre.sorte === "lune";
    const R = RAYON_ASTRE[nuit ? "lune" : "soleil"];
    const teinte = nuit
      ? [214, 226, 246]
      : melangeRVB([255, 250, 230], [255, 208, 150], ciel.chaud);
    /* Le plomb éteint la lumière : sous un ciel de pluie battante, le Soleil ne
       perce plus, et c'est bien ce qu'on observe. */
    const passe = voile * (1 - 0.72 * sombreur) * (nuit ? 0.58 : 1);
    const pose = (r, a0, a1) => {
      const g = x.createRadialGradient(ax, ay, 0, ax, ay, r);
      g.addColorStop(0, rgba(teinte, a0));
      g.addColorStop(0.38, rgba(teinte, a1));
      g.addColorStop(1, rgba(teinte, 0));
      x.fillStyle = g;
      x.fillRect(0, 0, L, H);
    };
    x.save();
    x.globalCompositeOperation = "lighter";
    pose(Math.hypot(L, H) * 0.78, 0.060 * passe, 0.026 * passe);
    pose(R * 4.4, 0.100 * passe, 0.038 * passe);
    /* Le disque qu'on devine. Il ne paraît qu'au delà du seuil où la vue cesse
       de dessiner l'astre : en deçà, le vrai disque est là et il y en aurait
       deux. Il en reprend le rayon, et son bord reste très mou : un disque net
       au travers d'un plafond se lirait comme un trou. */
    if (voile >= SEUIL_VOILE) {
      const epais = Math.min(1, (voile - SEUIL_VOILE) / 0.15);
      const a = 0.155 * passe * (1 - 0.45 * epais);
      const g = x.createRadialGradient(ax, ay, 0, ax, ay, R * 1.75);
      g.addColorStop(0, rgba(teinte, a));
      g.addColorStop(0.46, rgba(teinte, a * 0.84));
      g.addColorStop(0.70, rgba(teinte, a * 0.28));
      g.addColorStop(1, rgba(teinte, 0));
      x.fillStyle = g;
      x.fillRect(0, 0, L, H);
    }
    x.restore();
  }

  posePlan(0);

  // Brouillard : deux bandes molles qui passent, et un voile d'ensemble.
  if (d.brouillard) {
    const v = d.brouillard;
    for (const [vit, haut] of [[0.35, 0.62], [0.2, 0.80]]) {
      const g = x.createLinearGradient(0, H * haut - H * 0.24, 0, H * haut + H * 0.24);
      g.addColorStop(0, rgba(c.clair, 0));
      g.addColorStop(0.5, rgba(c.clair, 0.5 * v));
      g.addColorStop(1, rgba(c.clair, 0));
      x.save();
      x.translate(((t * derive * vit) % (L * 2)) - L, 0);
      x.fillStyle = g;
      x.fillRect(0, 0, L * 2, H);
      x.restore();
    }
    const gv = x.createLinearGradient(0, 0, 0, H);
    gv.addColorStop(0, rgba(c.clair, 0.16 * v));
    gv.addColorStop(1, rgba(c.clair, 0.40 * v));
    x.fillStyle = gv;
    x.fillRect(0, 0, L, H);
  }

  /* Précipitation sur deux plans : un tiers des traits tombe devant, plus long,
     plus vif et plus rapide. Tous naissent au bas de la couche. */
  if (d.lame > 0 && d.genre) {
    const n = Math.min(GOUTTES.length, Math.round(46 + d.lame * 24));
    const pente = borne(d.vent / 95, -0.5, 0.5);
    x.save();
    if (d.genre === "pluie") {
      x.strokeStyle = rgba(melangeRVB(c.clair, [216, 234, 250], 0.7), 1);
      x.lineCap = "round";
      for (let k = 0; k < n; k++) {
        const g = GOUTTES[k];
        const proche = k % 3 === 0;
        const chute = ((g.y + t * g.v * (proche ? 0.80 : 0.52)) % 1.3) - 0.16;
        const px = ((((g.x + chute * pente * 0.7) % 1) + 1) % 1) * L;
        const py = chute * H;
        const lg = H * (proche ? 0.046 : 0.026) * g.l;
        x.globalAlpha = (proche ? 0.50 : 0.28) * borne(py / (H * 0.16) + 0.15, 0, 1);
        x.lineWidth = proche ? 1.4 : 0.9;
        x.beginPath(); x.moveTo(px, py); x.lineTo(px + lg * pente, py + lg); x.stroke();
      }
    } else {
      x.fillStyle = "rgb(246,250,255)";
      for (let k = 0; k < n; k++) {
        const g = GOUTTES[k];
        const proche = k % 3 === 0;
        const chute = ((g.y + t * g.v * (proche ? 0.19 : 0.12)) % 1.25) - 0.14;
        const oscille = Math.sin(t * (proche ? 0.8 : 0.5) + g.p) * (proche ? 0.045 : 0.028);
        const px = ((((g.x + oscille + chute * pente * 0.5) % 1) + 1) % 1) * L;
        const py = chute * H;
        x.globalAlpha = (proche ? 0.86 : 0.46) * borne(py / (H * 0.16) + 0.15, 0, 1);
        x.beginPath();
        x.arc(px, py, (proche ? 1.5 : 0.8) + g.l * (proche ? 1.1 : 0.5), 0, Math.PI * 2);
        x.fill();
      }
    }
    x.restore();
  }

  /* Éclair : bref, rare, et redoublé une fois, comme le sont les vrais. Il
     éclaire la couche plus que le bas du ciel. */
  if (d.orage) {
    const phase = t % 7.5;
    let force = 0;
    if (phase < 0.24) force = phase < 0.07 ? phase / 0.07 : 1 - (phase - 0.07) / 0.17;
    else if (phase > 0.38 && phase < 0.52) force = 0.55 * (1 - Math.abs(phase - 0.45) / 0.07);
    if (force > 0) {
      const g = x.createLinearGradient(0, 0, 0, H);
      g.addColorStop(0, `rgba(228,240,255,${(0.44 * force).toFixed(3)})`);
      g.addColorStop(0.62, `rgba(226,238,255,${(0.30 * force).toFixed(3)})`);
      g.addColorStop(1, "rgba(226,238,255,0)");
      x.save();
      x.globalCompositeOperation = "lighter";
      x.fillStyle = g;
      x.fillRect(0, 0, L, H);
      x.restore();
    }
  }
}

/* ---------- Boucle ----------

   Même contrat que le feu et le relief : une seule toile animée à la fois,
   trente images par seconde, arrêt dès que la toile quitte le document ou que
   l'onglet passe en arrière-plan. */

const PAS = 33;

let toileActive = null;
let boucle = null;
let debut = null;
let tCourant = 0;
let derniere = 0;

const figee = () => window.matchMedia("(prefers-reduced-motion: reduce)").matches;

/* Le ciel en WebGL, version 216 : une toile qui porte `data-gl` est peinte
   par la carte graphique, à chaque image de l'écran, si le navigateur le
   permet ; le dessin sur toile reste le repli. Le peintre est gardé avec sa
   toile, qu'un rendu d'écran peut garder d'un rendu à l'autre. */
const peintres = new WeakMap();
function peintreDe(cv) {
  if (!cv || cv.dataset.gl !== "1") return null;
  if (!peintres.has(cv)) {
    let p = null;
    try { p = CielGL.peintre(cv); } catch { p = null; }
    peintres.set(cv, p);
    /* La feuille de style rend le disque du Soleil transparent sous ce ciel,
       qui peint le sien. */
    if (p) cv.dataset.webgl = "1";
  }
  return peintres.get(cv);
}
export const enWebGL = cv => Boolean(cv && peintres.get(cv));

/* L'état du ciel pour le peintre, refait seulement quand la toile change. */
const signatures = new WeakMap();
function etatPour(cv, p) {
  const derriere = Boolean(cv.parentElement?.querySelector(".ci-astre.derriere #ciFeu"));
  /* La minute compte : les étages de nuages glissent vers l'heure suivante. */
  const minute = Math.floor(Date.now() / 60000) % 60;
  const sig = Object.values(cv.dataset).join("|") + derriere + minute;
  if (signatures.get(cv) === sig) return;
  signatures.set(cv, sig);
  const d = lire(cv);
  const couv = Math.max(d.cumulus, d.nappe);
  p.poser({
    ...d,
    teinte: couleurs(d.ciel, couv, plombDe(d)),
    voile: voileDe(d),
    derriere,
    etages: CielGL.etagesA(d.etages, minute / 60),
    /* Le tirage change toutes les trois heures : le même ciel d'un rendu à
       l'autre, un autre mélange de nuages dans la journée. */
    graine: Math.floor(Date.now() / (3 * 3600e3)),
  });
}

function peindre(cv, t, ms) {
  const p = peintres.get(cv);
  if (p) { etatPour(cv, p); p.peindre(t, ms); return; }
  dessiner(cv, t);
}

function image(ms) {
  if (!toileActive || !toileActive.isConnected) { arreter(); return; }
  boucle = requestAnimationFrame(image);
  /* Une reprise repart de l'instant atteint, non de zéro : sans quoi les
     nuages sautaient à chaque pause, version 214. */
  if (debut === null) debut = ms - tCourant * 1000;
  const gl = enWebGL(toileActive);
  if (!gl && ms - derniere < PAS) return;
  derniere = ms;
  tCourant = (ms - debut) / 1000;
  peindre(toileActive, tCourant, ms);
}

/* Pose la toile à animer. `null` arrête la boucle : c'est ce que fait tout
   rendu d'écran avant de remplacer le contenu. */
export function poser(cv) {
  /* La même toile, gardée par l'écran d'un rendu à l'autre, version 204 :
     l'animation continue sans repartir de zéro. */
  if (cv && cv === toileActive) { relancer(); return; }
  arreter();
  toileActive = cv || null;
  suivreEcran(toileActive);
  if (!toileActive) return;
  const p = peintreDe(toileActive);
  if (figee()) {
    const fixe = toileActive;
    peindre(fixe, 4.2);
    /* Figé, le ciel WebGL se repeint une fois les nuages chargés. */
    if (p) p.surPret = () => { if (fixe.isConnected) peindre(fixe, 4.2); };
    return;
  }
  tCourant = 0;
  debut = null;
  derniere = 0;
  boucle = requestAnimationFrame(image);
}

export function arreter() {
  if (boucle !== null) {
    /* L'instant atteint se note à l'arrêt, et non à la dernière image peinte,
       qui peut dater d'une demi-seconde sur un appareil chargé : la reprise
       reculait d'autant, version 221. */
    if (debut !== null) tCourant = Math.max(tCourant, (performance.now() - debut) / 1000);
    cancelAnimationFrame(boucle); boucle = null;
  }
}

export const anime = () => boucle !== null;
/* Depuis combien de secondes l'animation en cours tourne, pour les
   contrôles : un rendu qui la reprendrait de zéro se verrait. */
/* Juste après une reprise, avant la première image, l'âge est l'instant
   atteint : il valait zéro, version 223. */
export const ageAnimation = () => (boucle === null ? 0 : debut === null ? tCourant : (performance.now() - debut) / 1000);

/* La boucle ne tourne que si la toile est à l'écran : elle continuait à trente
   images par seconde une fois le ciel sorti par le défilement. Une seule
   relance pour le retour au premier plan comme pour le retour à l'écran, et
   seulement si aucune boucle ne tourne déjà : deux boucles pouvaient sinon
   tourner ensemble après un rendu fait en arrière-plan. Audit du 1er octobre
   2026, constats 5.6 et 5.9. */
let observateur = null;
let horsEcran = false;

/* La pause pendant le défilement, version 214 : le doigt qui glisse et la
   toile qui se peint se disputaient les images. */
let suspendu = false;
export function suspendre(v) {
  /* Le ciel WebGL ne se suspend pas : la carte graphique le peint sans
     disputer les images au doigt, et ses plans glissent avec la page. */
  if (v && enWebGL(toileActive)) return;
  suspendu = v;
  if (v) arreter(); else relancer();
}

function relancer() {
  if (suspendu || !toileActive || !toileActive.isConnected || figee() || document.hidden || horsEcran || boucle !== null) return;
  debut = null;
  boucle = requestAnimationFrame(image);
}

function suivreEcran(cv) {
  observateur?.disconnect();
  observateur = null;
  horsEcran = false;
  if (!cv || typeof IntersectionObserver !== "function") return;
  observateur = new IntersectionObserver(([e]) => {
    horsEcran = !e.isIntersecting;
    if (horsEcran) arreter(); else relancer();
  });
  observateur.observe(cv);
}

document.addEventListener("visibilitychange", () => {
  if (document.hidden) arreter();
  else relancer();
});
