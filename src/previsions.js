/* Prévision Open-Meteo.

   Trois requêtes, mises en cache une heure. Le quotidien garde la sélection
   automatique de modèle : elle seule couvre les sept jours, là où AROME s'arrête
   à deux. L'horaire est demandé deux fois, une fois en sélection automatique et
   une fois avec les deux modèles de Météo-France forcés, la seconde étant posée
   par-dessus la première.

   Rien de ce qui est au-dessus de ce module ne sait qu'il existe deux modèles. */

import { cleJour, cleHeure, heureCle, recaler, heuresDeParis, heureParis, poseeParis, chercher, attendre } from "./horloge.js";

const CACHE = "mameteo.previsions.v1";
const TTL = 3600 * 1000;

/* AROME France HD tient la maille la plus fine, 1,5 km, mais ne publie qu'une
   sélection réduite de variables. Les grandeurs qu'il ne porte pas retombaient
   sur la sélection automatique, c'est-à-dire possiblement sur un modèle allemand
   ou sur ARPEGE à onze kilomètres, alors qu'AROME France les publie à 2,5 km.
   Les deux sont demandés dans un seul appel, ce qui ne coûte pas de requête de
   plus. */
const AROME = ["meteofrance_arome_france_hd", "meteofrance_arome_france"];

const QUOTIDIEN = [
  "weather_code", "temperature_2m_max", "temperature_2m_min",
  "precipitation_sum", "precipitation_probability_max", "wind_speed_10m_max",
  /* Les rafales et la direction dominante du jour, pour la ligne du vent du
     graphique de La semaine, demandée le 28 septembre 2026. */
  "wind_gusts_10m_max", "wind_direction_10m_dominant",
  "sunrise", "sunset", "daylight_duration",
  /* L'évapotranspiration de référence, en millimètres par journée. C'est ce que
     le sol et les plantes ont perdu ; comparée à la pluie tombée, elle donne le
     bilan d'eau qui décide d'un arrosage. Soixante-dix-sept octets compressés de
     plus sur une requête qui porte déjà quatorze journées écoulées. */
  "et0_fao_evapotranspiration",
].join(",");

/* Les journées se lisent en plusieurs requêtes parallèles, version 220 :
   Open-Meteo calcule les colonnes d'une requête l'une après l'autre, et le
   17 octobre 2026 la requête entière demandait neuf secondes, quand chaque
   colonne seule en demandait d'une à trois et demie. En parallèle, la lecture
   ne dure que le temps du groupe le plus lent. Le premier groupe est
   indispensable ; un autre qui manque laisse ses colonnes vides. */
const GROUPES_QUOTIDIEN = [
  ["weather_code", "sunrise", "sunset", "daylight_duration"],
  ["temperature_2m_max", "temperature_2m_min"],
  ["precipitation_sum", "precipitation_probability_max"],
  ["wind_speed_10m_max", "wind_gusts_10m_max", "wind_direction_10m_dominant"],
  ["et0_fao_evapotranspiration"],
];

const HORAIRE = [
  "temperature_2m", "apparent_temperature", "dew_point_2m",
  "relative_humidity_2m", "precipitation", "precipitation_probability",
  "weather_code", "cloud_cover", "pressure_msl", "wind_speed_10m",
  /* Les trois étages de nuages, bas, moyens et hauts, pour le ciel WebGL de
     l'accueil, version 218 : chaque plan de nuages suit le sien. */
  "cloud_cover_low", "cloud_cover_mid", "cloud_cover_high",
  "wind_gusts_10m", "wind_direction_10m", "uv_index", "is_day",
  /* L'évapotranspiration de référence, en millimètres par heure. C'est la
     vitesse à laquelle l'eau s'en va, et elle décide du séchage du linge.
     Le déficit de pression de vapeur avait d'abord été retenu pour cela, puis
     écarté à la mesure : à déficit égal au-dessus de 0,8 kPa, l'évapotranspiration
     horaire va de 0,01 à 0,57 millimètre par heure selon le vent et le soleil,
     un facteur cinquante-sept. Le déficit seul ne dit donc presque rien de la
     vitesse de séchage, quand cette colonne la donne, et l'arrosage en a de
     toute façon besoin. Deux cent soixante et onze octets compressés. */
  "et0_fao_evapotranspiration",
].join(",");

/* Quatorze jours d'antériorité. « Mon jardin » en demandait trente, calés sur la
   mise en route du réservoir de son bilan hydrique. Sans lui, quatorze suffisent
   à comparer la pluie mesurée au poste et la pluie annoncée. */
const PASSE = 14;

/* Deux journées écoulées en heures. Le ruban lisait depuis minuit du jour en
   cours et s'arrêtait là, faute d'avoir demandé les journées d'avant : la
   lecture continue du passé au futur butait sur une heure arbitraire, celle du
   changement de date. Deux journées la font remonter à avant-hier minuit, la
   semaine y gagne ses deux rangées écoulées, et la comparaison avec la veille y
   trouve la même heure la veille.

   Le surcoût est de quarante-huit heures sur la même requête, sans appel
   supplémentaire. */
const PASSE_H = 2;
// Ce que les autres écrans peuvent remonter dans le passé sans trou.
export const JOURS_PASSES = PASSE_H;

/* La portée demandée à la source. Elle entre dans la clé du cache : le jour où
   elle change, la charge gardée sous l'ancienne forme cesse d'être servie
   d'elle-même.

   Sans cela, une charge écrite par la version d'avant, qui ne demandait que
   deux jours d'heures, restait servie jusqu'à la fin de l'heure en cours. Le
   nouveau code tournait sur l'ancienne donnée, et la semaine ne s'ouvrait que
   sur ses deux premières journées. */
const JOURS = 7;
const JOURS_AROME = 3;
/* La prévision quotidienne va jusqu'à seize jours, demandé par Jérôme le 28
   septembre 2026, jalon 13 : le service les remplit tous. Les heures gardent
   leurs sept jours, d'où le ruban et les moments de chaque journée tirent
   leur matière ; les journées au-delà se lisent par leurs seuls chiffres. */
const JOURS_QUOTIDIENS = 16;

/* La signature des colonnes demandées, dans la clé du cache au même titre que
   les portées. Une colonne ajoutée manque à toute charge écrite avant elle : la
   servir ferait tourner le code nouveau sur une donnée qui ne la porte pas, ce
   que le dépôt a déjà payé une fois avec la semaine qui ne s'ouvrait que sur
   deux journées. La signature change d'elle-même, sans compteur à penser à
   incrémenter. */
const COLONNES = [...`${HORAIRE}|${QUOTIDIEN}|${JOURS_QUOTIDIENS}`]
  .reduce((h, c) => (h * 31 + c.charCodeAt(0)) >>> 0, 7).toString(36);

let charge = null;
let heureCharge = null;
/* Le lieu de la charge en mémoire, le numéro de la dernière demande, et l'échec
   de la dernière lecture. Audit du 1er octobre 2026, constats 1.1, 1.2 et
   1.10 : une réponse lente d'une commune écrasait la charge de la suivante,
   un échec réseau vidait l'écran au lieu de garder la dernière prévision, et
   le retour dans l'application ne relisait rien après un échec. */
let lieuCharge = null;
let demande = 0;
let enEchec = false;

export const chargeCourante = () => charge;

/* Superposition d'une série sur une autre, colonne par colonne. Une colonne
   entièrement vide chez le modèle du dessus est ignorée et la série de secours
   reste seule ; dans une colonne renseignée, une heure vide se replie sur la
   valeur de secours. */
function fondre(fond, dessus) {
  if (!fond?.time || !Array.isArray(dessus?.time)) return fond;
  const rang = new Map(dessus.time.map((t, i) => [t, i]));
  const venues = [];
  const out = { time: fond.time, aromeColonnes: venues };
  for (const c of Object.keys(fond)) {
    if (c === "time" || c === "aromeColonnes" || !Array.isArray(fond[c])) { out[c] = fond[c]; continue; }
    const src = dessus[c];
    if (!Array.isArray(src) || src.every(v => v === null || v === undefined)) { out[c] = fond[c]; continue; }
    venues.push(c);
    out[c] = fond[c].map((v, i) => {
      const j = rang.get(fond.time[i]);
      const w = j === undefined ? null : src[j];
      return w === null || w === undefined ? v : w;
    });
  }
  return out;
}

/* ---------- Le temps sensible, apaisé quand un seul modèle le voit ----------

   Défaut relevé sur téléphone le 9 septembre 2026 à Paris, à 7 h 43 : l'écran
   annonçait « Bruine » et peignait la pluie, quand rien ne tombait et que trois
   autres applications donnaient « très nuageux ». La source disait la même chose
   que l'écran : AROME rendait le code 51, bruine légère, avec deux dixièmes de
   millimètre, là où le modèle global rendait le code 2 et zéro millimètre.

   L'application force AROME sur les trois premiers jours ; elle affichait donc
   fidèlement une bruine que ce seul modèle voyait. Deux écrans se contredisaient
   du même coup : le ciel disait « Bruine » et la voie de pluie disait « aucune ».

   Mesuré le 9 septembre sur huit villes et soixante-douze heures :

   | Grandeur | Valeur |
   |---|---|
   | Heures qu'AROME annonce pluvieuses | 27 |
   | Dont le modèle global ne voit rien du tout | 15 |
   | Lame d'AROME sur ces heures | médiane 0,1 mm, maximum 0,6 mm |
   | Heures où le global annonce une pluie qu'AROME ne voit pas | 8 |

   Ces désaccords portent donc tous sur des pluies très faibles. La règle : un
   code de bruine ou de pluie faible ne s'écrit que si la lame atteint le seuil
   de gêne, ou si les deux modèles voient de l'eau. Sinon le temps sensible
   redevient l'état du ciel, que la couverture nuageuse donne.

   Ce qui n'est pas touché : la lame d'eau, la probabilité, le graphe de la voie
   de pluie et le rappel de parapluie. Seul le mot change, et il change partout à
   la fois, la règle s'appliquant à la charge et non à un écran. */

/* Le seuil au delà duquel un seul modèle suffit à faire dire qu'il pleut. C'est
   celui de la gêne du rappel de parapluie : une bruine en dessous ne trempe
   personne, et l'application ne parle déjà pas d'elle. */
export const SEUIL_DIT = 0.5;

/* La bruine et la pluie faible s'apaisent. La neige, la grêle, les averses
   fortes et les orages ne s'apaisent jamais : ils changent la nature de la
   journée, et une neige de deux dixièmes se voit. */
const CODES_APAISABLES = new Set([51, 53, 55, 56, 57, 61, 80]);

/* Trois seuils que la reprise du ciel partage avec les conseils : la lame que la
   voie de pluie retient, le risque qu'elle écrit, la couverture qui fait un ciel
   couvert. Ils vivent ici parce que ce module est en dessous de `conseils.js`
   dans l'ordre des imports, et `SEUILS` les reprend au lieu de les réécrire :
   deux valeurs pour la même règle finiraient par diverger. */
export const SEUIL_LAME = 0.1;
export const SEUIL_RISQUE = 5;
export const SEUIL_COUVERT = 60;
/* La rafale qui se dit, la même partout depuis le 3 octobre 2026, décision
   de Jérôme : la bande, le tableau des heures, la semaine, la carte et les
   conseils l'écrivaient à 30, 40 ou 50 km/h selon l'écran. */
export const SEUIL_RAFALE = 40;
/* L'échelle de l'indice UV, la même pour la tuile et le ruban. */
export const ECHELLE_UV = [[0, "faible"], [3, "modéré"], [6, "élevé"], [8, "très élevé"], [11, "extrême"]];
export const motUV = v => ECHELLE_UV.reduce((m, [b, n]) => (v >= b ? n : m), ECHELLE_UV[0][1]);
/* La tendance de la pression, la même pour la tuile et le ruban : l'écart sur
   les six heures qui suivent l'heure `k`, à un hectopascal près. */
export function tendancePression(pres, k) {
  const a = pres?.[k], b = pres?.[Math.min(pres.length - 1, k + 6)];
  if (!Number.isFinite(a) || !Number.isFinite(b)) return "";
  return b - a > 1 ? "en hausse" : b - a < -1 ? "en baisse" : "stable";
}

/* La borne du ciel dégagé n'appartient qu'à cette échelle : les codes 0, 2 et 3
   du ruban ne servent nulle part ailleurs. */
export const SEUIL_DEGAGE = 25;

/* Le code de ciel qui correspond à une couverture. Les bornes sont celles de
   l'échelle nommée du ruban, dégagé jusqu'à vingt-cinq pour cent, éclaircies
   jusqu'à soixante, couvert au delà. */
export function codeCiel(nua) {
  if (!Number.isFinite(nua)) return 3;
  if (nua < SEUIL_DEGAGE) return 0;
  if (nua < SEUIL_COUVERT) return 2;
  return 3;
}

export function apaiser(code, mm, mmAutre, nua, pb) {
  if (!CODES_APAISABLES.has(code)) return code;
  if ((mm ?? 0) >= SEUIL_DIT) return code;
  /* Une source qui se contredit elle-même : un code de pluie sans lame et sans
     risque. Le mot ne tient alors à rien, et la seconde voix n'y change rien.
     Mesuré le 9 septembre 2026 sur Paris : une heure sur six annoncées
     pluvieuses par le modèle global portait moins d'un dixième de millimètre. */
  if ((mm ?? 0) < SEUIL_LAME && (pb ?? 0) < SEUIL_RISQUE) return codeCiel(nua);
  // Une seule voix : rien à confronter, le code est celui qu'on a.
  if (mmAutre === null || mmAutre === undefined) return code;
  if (mmAutre > 0) return code;
  return codeCiel(nua);
}

/* La passe sur la charge. Elle ne fait rien tant que les deux séries sont le
   même objet, c'est-à-dire tant qu'AROME n'a pas été fondu : sans seconde voix,
   il n'y a pas de désaccord, seulement un modèle qu'on croit. */
export function apaiserCharge(c) {
  const h = c?.hourly, b = c?.horaireSecours;
  if (!h || !Array.isArray(h.weather_code)) return c;
  /* Sans seconde voix, la passe tourne quand même : elle n'a plus de désaccord
     à trancher, mais une source qui se contredit elle-même reste à reprendre. */
  const seule = !b || h === b || !Array.isArray(b.precipitation);
  const rang = seule ? null : new Map(b.time.map((t, k) => [t, k]));
  h.weather_code = h.weather_code.map((code, i) => {
    const j = rang ? rang.get(h.time[i]) : undefined;
    const autre = j === undefined ? null : b.precipitation[j];
    return apaiser(code, h.precipitation ? h.precipitation[i] : 0, autre,
      h.cloud_cover ? h.cloud_cover[i] : null,
      h.precipitation_probability ? h.precipitation_probability[i] : 0);
  });
  return c;
}

/* Une réponse à plusieurs modèles porte ses colonnes suffixées du nom du modèle,
   une réponse à un seul les porte nues. Les deux formes sont acceptées : le
   comportement réel n'a jamais pu être observé, le chemin de l'API étant fermé
   aux robots. La fonction rend une série par modèle, du plus grossier au plus
   fin, si bien que le plus fin est appliqué en dernier et l'emporte. */
function separerModeles(brut, modeles) {
  const suffixes = modeles.map(m => `_${m}`);
  const nu = Object.keys(brut).some(c => c !== "time" && !suffixes.some(x => c.endsWith(x)));
  if (nu) return [brut];
  const series = modeles.map(m => {
    const suf = `_${m}`;
    const out = { time: brut.time };
    let porte = false;
    for (const c of Object.keys(brut)) {
      if (c === "time" || !c.endsWith(suf)) continue;
      out[c.slice(0, -suf.length)] = brut[c];
      porte = true;
    }
    return porte ? out : null;
  }).filter(Boolean);
  return series.reverse();
}

/* La dernière série horaire connue, reprise du cache quand la requête échoue.
   Elle ne sert que si elle couvre encore l'heure en cours : une série de la
   veille rendrait une fenêtre entièrement passée. */
/* La charge telle qu'elle s'écrit sur l'appareil. La série de secours n'y
   garde que les colonnes qu'on relit, l'heure, la pluie et la température :
   entière, elle doublait la taille du cache et le temps de sa lecture à
   chaque lancement. En mémoire, elle reste entière, la reprise du temps
   sensible comparant son identité à celle de la série fondue. Audit du
   1er octobre 2026, constat 5.8. */
export const COLONNES_SECOURS = ["time", "precipitation", "temperature_2m"];
function pourCache(c) {
  const b = c?.horaireSecours;
  if (!b) return c;
  return { ...c, horaireSecours: Object.fromEntries(COLONNES_SECOURS.filter(k => Array.isArray(b[k])).map(k => [k, b[k]])) };
}

/* ---------- Les nuages accordés, version 235 ----------

   Relevé par Jérôme le 21 octobre 2026 à Paris : l'écran disait 100 % de
   ciel couvert, et le ciel peint montrait quelques nuages. AROME, tel
   qu'Open-Meteo le rend, fait basculer la couverture d'une heure à l'autre,
   100 %, 0 %, 23 %, 97 %, 0 % ; sa version la plus fine ne rend pas de
   total, et le total de l'autre version contredit parfois les étages. Le
   ciel peint suit les étages en glissant vers l'heure suivante, le chiffre
   suivait le seul total de l'heure.

   Les nuages viennent donc du modèle global, dont les étages se suivent
   mieux. Chaque colonne prend une moyenne de trois heures, l'heure elle-même
   comptant double : une heure isolée se fond dans ses voisines, une
   éclaircie qui dure reste ; une médiane intervertissait deux heures
   voisines qui basculaient. Puis le total se
   déduit des trois étages par la règle du recouvrement au hasard : un ciel
   couvert à moitié en bas et à moitié en haut l'est aux trois quarts. Le
   chiffre, le graphique, la liste et le ciel peint lisent ainsi la même
   chose. */
const NUAGES = ["cloud_cover", "cloud_cover_low", "cloud_cover_mid", "cloud_cover_high"];
const lisser3 = v => v.map((x, i) => {
  const w = [v[i - 1], x, v[i + 1]];
  if (!w.every(Number.isFinite)) return x;
  return Math.round((w[0] + 2 * w[1] + w[2]) / 4);
});

export function accorderNuages(h) {
  if (!h || !Array.isArray(h.time)) return h;
  for (const c of NUAGES) if (Array.isArray(h[c])) h[c] = lisser3(h[c]);
  const [, b, m, ha] = NUAGES.map(c => h[c]);
  if (Array.isArray(h.cloud_cover) && Array.isArray(b) && Array.isArray(m) && Array.isArray(ha)) {
    h.cloud_cover = h.cloud_cover.map((t, i) => ([b[i], m[i], ha[i]].every(Number.isFinite)
      ? Math.round(100 * (1 - (1 - b[i] / 100) * (1 - m[i] / 100) * (1 - ha[i] / 100))) : t));
  }
  /* Le nom du ciel suit la couverture accordée : « Couvert » sous un ciel
     peint à moitié dégagé se contredisait. Seuls les codes du ciel sec
     changent, la pluie, la neige et l'orage gardent le leur. */
  if (Array.isArray(h.weather_code) && Array.isArray(h.cloud_cover)) {
    h.weather_code = h.weather_code.map((w, i) => (w >= 0 && w <= 3 && Number.isFinite(h.cloud_cover[i])
      ? codeCiel(h.cloud_cover[i]) : w));
  }
  h.nuagesAccordes = true;
  return h;
}

/* La dernière charge gardée pour cette clé, tant qu'elle couvre l'heure et le
   jour en cours : c'est elle que l'écran garde hors connexion. */
function chargeGardee(cle) {
  try {
    const c = JSON.parse(localStorage.getItem(CACHE) || "null");
    if (!c || c.cle !== cle || !c.d?.hourly?.time?.includes(cleHeure())) return null;
    // Une prévision gardée par une version antérieure n'a pas ses nuages accordés.
    if (!c.d.hourly.nuagesAccordes) accorderNuages(c.d.hourly);
    return c.d.daily?.time?.includes(cleJour(new Date())) ? c : null;
  } catch { return null; }
}

function horaireRepris(cle) {
  try {
    const c = JSON.parse(localStorage.getItem(CACHE) || "null");
    if (!c || c.cle !== cle || !c.d?.hourly) return null;
    return c.d.hourly.time.includes(cleHeure()) ? c.d.hourly : null;
  } catch { return null; }
}

/* Sur un réseau à une barre, une seule requête qui échoue suffisait à vider la
   feuille. L'horaire est donc réessayé une fois, AROME part après le premier
   couple plutôt qu'avec lui, et une série qui manque est reprise de la dernière
   charge connue tant qu'elle couvre l'heure en cours. */
/* Le délai de la prévision, version 219 : le 17 octobre 2026, Open-Meteo
   mettait de six à dix secondes à calculer les journées, et la requête
   tombait sous le délai commun de dix secondes. L'accueil restait sur
   « Prévision indisponible ». Vingt secondes laissent passer un service
   lent ; un délai dépassé ne se retente pas, pour qu'un service muet rende
   la main en moins de vingt-cinq secondes, comme avant. */
export const DELAI_PREVISION = 20000;

async function prendre(url, essais) {
  for (let k = 0; k <= essais; k++) {
    try {
      const r = await chercher(url, {}, DELAI_PREVISION);
      if (r.ok) return recaler(await r.json());
      /* Un refus du quota ou une panne du serveur attend avant de réessayer, le
         temps que le service demande par Retry-After, cinq secondes au plus ;
         une autre erreur ne se réessaie pas. La relance immédiate doublait la
         consommation du quota quand il était déjà épuisé. Audit du
         1er octobre 2026, constat 1.3. */
      if (r.status !== 429 && r.status < 500) return null;
      if (k < essais) await attendre(Math.min(5000, 1000 * (Number(r.headers.get("Retry-After")) || 2)));
    } catch (e) {
      /* Un délai dépassé ne se retente pas ; une coupure du réseau, si. */
      if (e?.name === "AbortError") return null;
    }
  }
  return null;
}

/* La prévision gardée, servie d'abord, version 220 : à l'ouverture,
   l'accueil la montre aussitôt, puis la remplace par la nouvelle. Elle doit
   être du même lieu, de la même forme, couvrir l'heure et le jour en cours,
   et dater de moins de douze heures. Rend null sinon. */
const GARDE_ECRAN = 12 * 3600e3;
const cleDe = (lat, lon) => `${lat},${lon}|${JOURS}j|${JOURS_AROME}a|${PASSE_H}p|${COLONNES}c|apaise1|recale1`;
export function gardeeDabord({ lat, lon }) {
  if (lat === null || lat === undefined) return null;
  const g = chargeGardee(cleDe(lat, lon));
  if (!g || !(Date.now() - g.t < GARDE_ECRAN)) return null;
  charge = g.d; heureCharge = g.h; lieuCharge = `${lat},${lon}`;
  return charge;
}

export async function charger({ lat, lon }) {
  if (lat === null || lat === undefined) { charge = null; lieuCharge = null; return null; }
  /* La charge d'un autre lieu est oubliée dès la demande : l'écran montre
     alors le chargement, non la prévision d'avant sous le nouveau nom. */
  const lieu = `${lat},${lon}`;
  const moi = ++demande;
  if (lieuCharge !== lieu) { charge = null; lieuCharge = lieu; }
  /* La clé porte aussi la règle de lecture du temps sensible : une charge
     écrite avant elle porte les codes bruts, et la servir ferait reparaître la
     bruine qu'un seul modèle voit jusqu'à la fin de l'heure. */
  const cle = cleDe(lat, lon);
  try {
    const c = JSON.parse(localStorage.getItem(CACHE) || "null");
    if (c && c.cle === cle && c.h === heureCle() && Date.now() - c.t < TTL) {
      charge = c.d; heureCharge = c.h; enEchec = false; return charge;
    }
  } catch { /* cache indisponible */ }

  const base = `https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}`
    + `&timezone=Europe%2FParis`;
  /* Les heures portent sur les sept jours, comme la charge quotidienne : c'est
     d'elles que la semaine tire ses moments. Le surcoût est de deux kilooctets
     compressés, une fois par heure, gardés en cache.

     AROME ne va pas au delà d'environ soixante-neuf heures. Le lui demander sur
     sept jours ne rendrait que des colonnes vides : sa requête reste à trois
     jours, et la fusion laisse le modèle global au delà. */
  const uq = g => `${base}&daily=${g.join(",")}&past_days=${PASSE}&forecast_days=${JOURS_QUOTIDIENS}`;
  const uh = `${base}&hourly=${HORAIRE}&past_days=${PASSE_H}&forecast_days=${JOURS}`;
  /* AROME porte aussi les journées écoulées : sans elles, la fusion collait sa
     série sur les mauvaises heures, l'une commençant à minuit du jour en cours
     et l'autre deux jours plus tôt. La fusion se fait par horodatage, mais la
     série d'AROME s'arrêterait alors deux jours trop tôt. */
  const ua = `${base}&hourly=${HORAIRE}&past_days=${PASSE_H}&forecast_days=${JOURS_AROME}`
    + `&models=${AROME.join(",")}`;

  try {
    const [h, ...qs] = await Promise.all([prendre(uh, 1), ...GROUPES_QUOTIDIEN.map(g => prendre(uq(g), 1))]);
    const q = qs[0];
    if (!q?.daily) throw new Error("quotidien indisponible");
    for (const autre of qs.slice(1)) {
      /* Un groupe n'apporte que ses colonnes, et seulement si ses dates sont
         celles du premier. */
      const d = autre?.daily;
      if (!d || d.time?.length !== q.daily.time.length || d.time[0] !== q.daily.time[0]) continue;
      for (const [c, v] of Object.entries(d)) if (c !== "time") q.daily[c] = v;
    }
    /* La charge se construit à part et ne remplace celle du module qu'à la
       fin, si aucune demande plus récente n'est partie entre-temps. */
    const neuve = q;
    neuve.hourly = h?.hourly || horaireRepris(cle);
    /* La série de secours est gardée entière à côté de la série fondue : c'est
       elle qui permet de dire, plus tard, que les deux modèles ne s'accordent
       pas sur la pluie. */
    neuve.horaireSecours = neuve.hourly || null;
    if (neuve.hourly && h?.hourly) {
      const av = await prendre(ua, 0);
      if (av?.hourly) {
        for (const serie of separerModeles(av.hourly, AROME)) {
          /* Les nuages restent au modèle global, version 235 : ceux
             d'AROME basculent d'une heure à l'autre, voir `accorderNuages`. */
          for (const c of NUAGES) delete serie[c];
          neuve.hourly = fondre(neuve.hourly, serie);
        }
      }
    }
    if (moi !== demande) return null;
    /* La reprise du temps sensible vient après la fusion, et tourne même quand
       AROME manque : sans seconde voix elle n'a plus de désaccord à trancher,
       mais une source qui se contredit elle-même reste à reprendre. */
    accorderNuages(neuve.hourly);
    apaiserCharge(neuve);
    charge = neuve;
    heureCharge = heureCle();
    enEchec = false;
    try {
      localStorage.setItem(CACHE, JSON.stringify({ cle, t: Date.now(), h: heureCharge, d: pourCache(charge) }));
    } catch { /* quota atteint, le cache n'est pas indispensable */ }
    return charge;
  } catch {
    if (moi !== demande) return null;
    /* Hors connexion, la dernière prévision gardée pour ce lieu reste servie
       tant qu'elle couvre l'heure en cours, comme le promet le bandeau ; à
       défaut, celle qui est en mémoire, aux mêmes conditions. */
    enEchec = true;
    const gardee = chargeGardee(cle);
    if (gardee) { charge = gardee.d; heureCharge = gardee.h; return charge; }
    if (!charge?.hourly?.time?.includes(cleHeure())) charge = null;
    return charge;
  }
}

/* ---------- Aperçu des communes suivies ----------

   Open-Meteo accepte plusieurs couples de coordonnées dans un seul appel et rend
   un tableau dans le même ordre. Dix communes suivies coûtent donc une requête,
   non dix. Le résultat est gardé un quart d'heure, et le dernier connu reste
   servi hors ligne : une liste sans température vaut moins qu'une température
   d'il y a dix minutes, à condition de ne pas la faire passer pour l'instant. */

const CACHE_APERCUS = "mameteo.apercus.v1";
const TTL_APERCUS = 15 * 60 * 1000;

const lireApercus = () => {
  try { return JSON.parse(localStorage.getItem(CACHE_APERCUS) || "null"); }
  catch { return null; }
};

/* L'aperçu du lieu chargé, tiré des chiffres mêmes de l'accueil, version
   199, audit d'usage du 13 octobre 2026 : l'aperçu général donnait 18° et
   « 12° à 26° » là où l'accueil, qui lit AROME sur les premiers jours,
   disait 17° et « 9° à 25° ». La liste des lieux et la carte reprennent donc
   les valeurs de l'accueil pour le lieu affiché. */
export function apercuCourant() {
  const i = iJour();
  const d = charge?.daily;
  if (!d || i < 0 || !lieuCharge) return null;
  const s = serieHoraire(0, 1, 1);
  const jh = jourHoraire(d.time[i]);
  const tn = jh ? jh.tn : d.temperature_2m_min?.[i] ?? null;
  const tx = jh ? jh.tx : d.temperature_2m_max?.[i] ?? null;
  const t = s && Number.isFinite(s.t[0]) ? s.t[0] : Number.isFinite(tn) && Number.isFinite(tx) ? (tn + tx) / 2 : null;
  if (!Number.isFinite(t)) return null;
  return { cle: lieuCharge, a: { t, code: s ? s.code[0] : d.weather_code?.[i], jour: s ? s.clair[0] === 1 : true, tn, tx } };
}
const recouvrir = r => {
  const c = apercuCourant();
  return c && r?.par ? { ...r, par: { ...r.par, [c.cle]: c.a } } : r;
};

export async function apercus(lieux) {
  return recouvrir(await apercusLus(lieux));
}
async function apercusLus(lieux) {
  const liste = (lieux || []).filter(l => l && l.lat !== null && l.lon !== null);
  if (!liste.length) return { par: {}, age: 0 };

  const cle = liste.map(l => `${l.lat},${l.lon}`).join(";");
  const c = lireApercus();
  if (c && c.cle === cle && Date.now() - c.t < TTL_APERCUS) {
    return { par: c.par, age: Date.now() - c.t };
  }

  const u = "https://api.open-meteo.com/v1/forecast"
    + `?latitude=${liste.map(l => l.lat).join(",")}`
    + `&longitude=${liste.map(l => l.lon).join(",")}`
    + "&current=temperature_2m,weather_code,is_day"
    + "&daily=temperature_2m_max,temperature_2m_min"
    + "&timezone=Europe%2FParis&forecast_days=1";

  const d = await prendre(u, 1);
  if (!d) {
    // Hors ligne : le dernier aperçu connu, avec son âge, ou rien.
    return c ? { par: c.par, age: Date.now() - c.t } : { par: {}, age: null };
  }

  // Un seul lieu rend un objet, plusieurs rendent un tableau.
  const tab = Array.isArray(d) ? d : [d];
  const par = {};
  liste.forEach((l, k) => {
    const x = tab[k];
    if (!x?.current) return;
    par[`${l.lat},${l.lon}`] = {
      t: x.current.temperature_2m,
      code: x.current.weather_code,
      jour: x.current.is_day === 1,
      tn: x.daily?.temperature_2m_min?.[0] ?? null,
      tx: x.daily?.temperature_2m_max?.[0] ?? null,
    };
  });

  try {
    localStorage.setItem(CACHE_APERCUS, JSON.stringify({ cle, t: Date.now(), par }));
  } catch { /* quota atteint */ }
  return { par, age: 0 };
}

/* ---------- Les deux journées d'une liste de points ----------

   Ce que demande « Où est le beau temps », pour une poignée de lieux suivis
   comme pour les soixante-neuf points d'une grille de cent kilomètres : un
   appel, un élément par point, deux journées.

   La durée du jour est demandée point par point plutôt que reprise de la charge
   principale : elle coûte 257 octets compressés sur la grille entière, et un
   point porte alors tout ce que son score demande, sans dépendre d'une autre
   lecture faite à un autre moment.

   Le résultat est gardé en mémoire et non dans le stockage local. La grille pèse
   trente-neuf kilooctets bruts et répond à une question posée sur le moment, là
   où le stockage local sert à ouvrir l'application hors ligne : lui prendre sa
   place se paierait le jour où la charge principale ne tiendrait plus. */

const TTL_JOURNEES = 30 * 60 * 1000;
const JOURNEES_JOURS = 2;
const COLONNES_J = ["weather_code", "temperature_2m_max", "precipitation_sum",
  "sunshine_duration", "daylight_duration"].join(",");

/* Deux entrées suffisent : la liste des lieux suivis et la grille, qui sont les
   deux questions de la feuille. Une troisième chasse la plus ancienne. */
const memoire = new Map();

const ranger = (cle, liste) => {
  memoire.set(cle, { t: Date.now(), liste });
  while (memoire.size > 2) memoire.delete(memoire.keys().next().value);
};

export async function journees(points) {
  const liste = (points || []).filter(p => Number.isFinite(p?.lat) && Number.isFinite(p?.lon));
  if (!liste.length) return { liste: [], age: 0 };

  const cle = liste.map(p => `${p.lat},${p.lon}`).join(";");
  const m = memoire.get(cle);
  if (m && Date.now() - m.t < TTL_JOURNEES) return { liste: m.liste, age: Date.now() - m.t };

  const u = "https://api.open-meteo.com/v1/forecast"
    + `?latitude=${liste.map(p => p.lat).join(",")}`
    + `&longitude=${liste.map(p => p.lon).join(",")}`
    + `&daily=${COLONNES_J}`
    + `&timezone=Europe%2FParis&forecast_days=${JOURNEES_JOURS}`;

  const d = await prendre(u, 1);
  // Hors ligne : la dernière lecture connue, avec son âge, ou rien.
  if (!d) return m ? { liste: m.liste, age: Date.now() - m.t } : { liste: [], age: null };

  // Un seul point rend un objet, plusieurs rendent un tableau.
  const tab = Array.isArray(d) ? d : [d];
  const nombre = (v, k) => {
    const x = Array.isArray(v) ? v[k] : null;
    return x === null || x === undefined ? NaN : x;
  };
  const sortie = liste.map((p, k) => {
    const j = tab[k]?.daily;
    if (!j?.time) return null;
    return j.time.slice(0, JOURNEES_JOURS).map((date, i) => ({
      date,
      code: nombre(j.weather_code, i),
      tmax: nombre(j.temperature_2m_max, i),
      pluie: nombre(j.precipitation_sum, i),
      // Les deux durées viennent en secondes et se lisent en heures.
      soleil: nombre(j.sunshine_duration, i) / 3600,
      jour: nombre(j.daylight_duration, i) / 3600,
    }));
  });
  ranger(cle, sortie);
  return { liste: sortie, age: 0 };
}

// Index du jour en cours dans la série quotidienne.
export const iJour = () => (charge?.daily ? charge.daily.time.indexOf(cleJour(new Date())) : -1);

// Index de l'heure en cours dans la série horaire.
export const iHeure = () => (charge?.hourly ? charge.hourly.time.indexOf(cleHeure()) : -1);

/* Les vingt-quatre heures à venir, à partir de l'heure en cours. La fenêtre
   traverse minuit : le soir, la journée écoulée n'apprend plus rien.

   Rend `null` quand les rafales manquent, ce qui arrive avec une charge
   enregistrée par une version antérieure, ou quand la fenêtre porte moins de
   huit heures. Les appelants doivent traiter le cas. */
/* La fenêtre part de l'heure en cours, décalée de `depart` heures, et court sur
   `duree` heures. Les valeurs par défaut donnent les vingt-quatre heures à
   venir, qui servent au ruban et à la table des moments. L'accueil s'en sert
   aussi pour la fin de la journée en cours et pour les deux journées suivantes,
   d'où le minimum réglable : quatre heures avant minuit sont une fenêtre
   légitime, alors qu'un ruban de quatre heures n'en est pas une. */
export function serieHoraire(depart = 0, duree = 24, minimum = 8) {
  const i = iHeure() + depart;
  const h = charge?.hourly;
  if (i < 0 || !h?.wind_gusts_10m) return null;
  const n = Math.min(duree, h.time.length - i);
  if (n < minimum) return null;

  /* Un trou dans la charge n'est pas une valeur nulle. Zéro degré en août
     déclenchait « gel probable », un indice UV nul à midi ouvrait un créneau en
     plein soleil, un jour marqué nuit dessinait une lune à quatorze heures. Les
     grandeurs continues reprennent la valeur connue la plus proche, avant ou
     après. Une lame de pluie vaut bien zéro quand rien n'est annoncé :
     interpoler y inventerait de l'eau. */
  const p = (c, cumul) => {
    const b = (h[c] || []).slice(i, i + n).map(v => (v === null || v === undefined ? null : v));
    if (cumul) return b.map(v => (v === null ? 0 : v));
    let der = null;
    const out = b.map(v => (v === null ? der : (der = v)));
    let suiv = null;
    for (let k = n - 1; k >= 0; k--) {
      if (b[k] !== null) suiv = b[k];
      else if (out[k] === null) out[k] = suiv;
    }
    return out.map(v => (v === null ? 0 : v));
  };

  /* La lame de secours est celle du modèle global, gardée à côté de la série
     fondue. Elle ne s'étend que sur la portée d'AROME : au delà, les deux voix
     se confondent, et les compter comme deux ferait dire aux modèles qu'ils
     s'accordent là où un seul parle. */
  const secours = (colonne, defaut) => {
    const b = charge.horaireSecours;
    if (!Array.isArray(b?.[colonne]) || !Array.isArray(b?.time)) return null;
    const r = new Map(b.time.map((t, k) => [t, k]));
    const out = [];
    for (const t of h.time.slice(i, i + n)) {
      const k = r.get(t);
      if (k === undefined) break;
      const v = b[colonne][k];
      out.push(v === null || v === undefined ? defaut : v);
    }
    return out.length ? out : null;
  };
  const mmS = secours("precipitation", 0);
  /* La température du modèle global, à côté de celle qui est servie. Sur les
     trois premiers jours la seconde vient d'AROME : les deux voix se comparent,
     et leur écart est un désaccord entre modèles. Au delà, AROME s'arrête et les
     deux voix se confondent, ce qui se voit à leur écart nul. */
  const tS = secours("temperature_2m", null);

  return {
    n,
    /* L'indice de l'heure en cours dans la fenêtre. Négatif quand la fenêtre
       commence après elle, ce qui n'arrive pas aujourd'hui mais dirait la
       vérité si cela arrivait. Le ruban s'en sert pour poser son repère. */
    ici: iHeure() - i,
    heure: h.time.slice(i, i + n).map(t => Number(t.slice(11, 13))),
    jour: h.time.slice(i, i + n).map(t => t.slice(0, 10)),
    t: p("temperature_2m"), res: p("apparent_temperature"), ros: p("dew_point_2m"),
    hum: p("relative_humidity_2m"), mm: p("precipitation", true),
    pb: p("precipitation_probability"), code: p("weather_code"),
    nua: p("cloud_cover"), pres: p("pressure_msl"),
    nuaB: p("cloud_cover_low"), nuaM: p("cloud_cover_mid"), nuaH: p("cloud_cover_high"),
    v: p("wind_speed_10m"), raf: p("wind_gusts_10m"), dir: p("wind_direction_10m"),
    uv: p("uv_index"), clair: p("is_day"),
    /* La vitesse à laquelle l'eau s'en va. Une heure sans valeur vaut zéro et
       non la valeur voisine : c'est un flux, non un état, et l'interpoler
       inventerait de l'évaporation là où la source n'en donne pas. */
    et0: p("et0_fao_evapotranspiration", true),
    mmS, tS,
  };
}

/* L'horizon entier, de minuit du jour en cours jusqu'où porte la charge. C'est
   la série du ruban, dont la fenêtre glisse dessus : le passé de la journée y
   figure, et les sept jours annoncés aussi. La table des moments, elle, garde
   ses vingt-quatre heures à venir. */
export function serieHorizon() {
  const i = iHeure();
  if (i < 0 || !charge?.hourly) return null;
  return serieHoraire(-i, charge.hourly.time.length, 8);
}

/* La même heure la veille, comparée à l'heure en cours. « Dix-sept degrés » ne
   se juge que par rapport à quelque chose, et la veille est la seule référence
   que tout le monde a en tête.

   L'indice de la veille se cherche par son horodatage et non par un recul de
   vingt-quatre rangs : les deux nuits de changement d'heure portent vingt-trois
   et vingt-cinq heures, et le rang aurait alors désigné une autre heure.

   Rend `null` quand la charge ne porte pas la journée écoulée, ce qui est le cas
   d'une charge enregistrée par une version antérieure. */
export function ecartVeille() {
  const h = charge?.hourly;
  const i = iHeure();
  if (i < 0 || !Array.isArray(h?.temperature_2m)) return null;
  // La même heure de Paris la veille, changement d'heure compris.
  const j = h.time.indexOf(cleHeure(poseeParis(new Date(), heureParis(), -1)));
  if (j < 0) return null;
  const t = h.temperature_2m[i], hier = h.temperature_2m[j];
  if (t === null || t === undefined || hier === null || hier === undefined) return null;
  return { t, hier, ecart: Math.round(t) - Math.round(hier) };
}

/* Deux modèles chargés, un seul qui annonce la pluie : la prévision est alors
   incertaine, et le dire vaut mieux que trancher en silence. Le seuil est décidé
   par ce qui change une décision : un millimètre d'un côté et rien de l'autre.
   C'est le rapport qui décide, un contre quatre, avec un plancher d'un
   millimètre pour que des dixièmes ne parlent pas. */
export function divergencePluie(s) {
  if (!s?.mmS) return null;
  const a = s.mm.reduce((x, y) => x + y, 0);
  const b = s.mmS.reduce((x, y) => x + y, 0);
  const haut = Math.max(a, b), bas = Math.min(a, b);
  if (haut < 1 || bas > haut / 4) return null;
  return { haut, bas, arome: a > b };
}

// Sévérité d'un code de temps, pour retenir le ciel dominant d'une tranche.
export const graviteCiel = c => (c >= 95 ? 100 : c >= 80 ? 90 : c >= 71 ? 80 : c >= 51 ? 70 : c);

/* Ce qu'une journée civile vaut d'après la série horaire.

   La table de la semaine lisait la charge quotidienne, qui vient de la sélection
   automatique, quand les heures viennent d'AROME. Le même dimanche y portait
   vingt-neuf degrés et trente-deux, « orage » et « couvert » : deux sources pour
   un seul jour font des contradictions dans une même feuille. La table prend
   donc les heures là où elles couvrent la journée entière, et la charge
   quotidienne au-delà. Une journée trouée ne se résume pas et rend la main. */
/* Les quatre moments d'une journée civile : nuit, matin, après-midi, soirée,
   par tranches de six heures. Mêmes bornes que les moments de l'accueil.

   Rend `null` dès qu'une tranche n'est pas complète. Un après-midi résumé de
   trois heures sur six dirait autre chose que ce qu'il montre, et la journée
   ne doit alors pas s'ouvrir du tout. */
export function momentsJour(date) {
  const h = charge?.hourly;
  if (!Array.isArray(h?.time)) return null;

  const lots = [[], [], [], []];
  h.time.forEach((t, j) => {
    if (t.slice(0, 10) !== date) return;
    lots[Math.floor(Number(t.slice(11, 13)) / 6)].push(j);
  });
  /* Une tranche est complète quand elle porte toutes les heures que l'horloge
     de Paris connaît ce jour-là : cinq pour la nuit du passage à l'heure
     d'été, où deux heures du matin n'existe pas. */
  const existe = heuresDeParis(date);
  const attendues = [0, 1, 2, 3].map(q => [0, 1, 2, 3, 4, 5].filter(k => existe.has(q * 6 + k)).length);
  if (lots.some((l, q) => l.length !== attendues[q])) return null;

  const val = (c, j) => {
    const v = (h[c] || [])[j];
    return v === null || v === undefined ? null : v;
  };

  const out = [];
  for (let q = 0; q < 4; q++) {
    const k = lots[q];
    const t = k.map(j => val("temperature_2m", j)).filter(v => v !== null);
    if (t.length < k.length) return null;
    out.push({
      q, h0: q * 6, h1: q * 6 + 6,
      tn: Math.min(...t), tx: Math.max(...t),
      mm: k.reduce((a, j) => a + (val("precipitation", j) || 0), 0),
      /* Une colonne vide sur le moment donne une valeur absente. Audit,
         constat 1.11. */
      pb: maxConnu(k.map(j => val("precipitation_probability", j))),
      raf: maxConnu(k.map(j => val("wind_gusts_10m", j))),
      clair: k.some(j => val("is_day", j) === 1),
      code: k.reduce((a, j) => {
        const c = val("weather_code", j);
        return c !== null && graviteCiel(c) > graviteCiel(a) ? c : a;
      }, 0),
    });
  }
  return out;
}

/* Le bilan d'eau des journées écoulées : ce que la pluie a apporté moins ce que
   l'évapotranspiration a repris. C'est lui qui décide d'un arrosage, non le
   cumul de pluie seul : dix millimètres tombés sur une semaine à quatre
   millimètres d'évaporation par jour ne compensent rien.

   La fenêtre s'arrête à la veille : la journée en cours n'est pas finie, et son
   cumul sous-estimerait autant la pluie que l'évaporation. La requête
   quotidienne porte déjà quatorze journées écoulées, aucune n'est demandée en
   plus. */
export function bilanEau(jours) {
  const d = charge?.daily;
  const i = iJour();
  if (!d || i < 1 || !Array.isArray(d.et0_fao_evapotranspiration)) return null;
  const debut = Math.max(0, i - jours);
  if (i - debut < jours) return null;
  let pluie = 0, et0 = 0;
  for (let k = debut; k < i; k++) {
    const p = d.precipitation_sum?.[k], e = d.et0_fao_evapotranspiration[k];
    if (p === null || p === undefined || e === null || e === undefined) return null;
    pluie += p;
    et0 += e;
  }
  const r = v => Math.round(v * 10) / 10;
  return { jours: i - debut, pluie: r(pluie), et0: r(et0), bilan: r(pluie - et0) };
}

/* Le plus grand des nombres connus d'une liste, ou null s'il n'y en a aucun. */
const maxConnu = l => {
  const v = l.filter(Number.isFinite);
  return v.length ? Math.max(...v) : null;
};

export function jourHoraire(date) {
  const h = charge?.hourly;
  if (!Array.isArray(h?.time)) return null;
  const k = [];
  h.time.forEach((t, j) => { if (t.slice(0, 10) === date) k.push(j); });
  if (k.length < 24) return null;
  const val = (c, j) => {
    const v = (h[c] || [])[j];
    return v === null || v === undefined ? null : v;
  };
  const t = k.map(j => val("temperature_2m", j)).filter(v => v !== null);
  if (t.length < k.length) return null;
  const ih = iHeure();
  /* Le maximum d'une colonne vide est absent, non nul : « Indice UV 0 » ou
     « Aucun risque » se lisaient quand la source ne disait rien. Audit du
     1er octobre 2026, constat 1.11. */
  const maxDe = c => {
    const v = k.map(j => val(c, j)).filter(Number.isFinite);
    return v.length ? Math.max(...v) : null;
  };
  return {
    tx: Math.max(...t), tn: Math.min(...t),
    mm: k.reduce((a, j) => a + (val("precipitation", j) || 0), 0),
    /* Ce qui est déjà tombé dans la journée en cours. La table donne la journée
       civile, les heures partent de maintenant : trois millimètres tombés à
       trois heures du matin manquaient à l'appel sans que rien ne le dise. */
    passe: ih < 0 ? 0
      : k.filter(j => j < ih).reduce((a, j) => a + (val("precipitation", j) || 0), 0),
    pb: maxDe("precipitation_probability"),
    raf: maxDe("wind_gusts_10m"),
    /* Les maximums de la journée civile. L'accueil les préfère aux valeurs de
       l'heure en cours : « indice UV 0 » à dix heures du soir ne dit rien de la
       journée, et un vent de onze kilomètres par heure relevé à cet instant
       n'annonce pas les quatre-vingts de l'après-midi. */
    v: maxDe("wind_speed_10m"),
    hum: maxDe("relative_humidity_2m"),
    uv: maxDe("uv_index"),
    res: maxDe("apparent_temperature"),
    /* La couverture nuageuse, version 199 : elle manquait, et la tuile
       « Ciel » de l'accueil écrivait un tiret. Audit d'usage du 13 octobre
       2026. */
    nua: maxDe("cloud_cover"),
    /* Les vingt-quatre heures de pluie, et le jour ou la nuit de chacune, pour
       le mode pluie de « À venir », version 230. */
    pluieH: k.map(j => val("precipitation", j) || 0),
    jourH: k.map(j => val("is_day", j)),
    code: k.reduce((a, j) => {
      const c = val("weather_code", j);
      return c !== null && graviteCiel(c) > graviteCiel(a) ? c : a;
    }, 0),
  };
}

// Les plages d'heures consécutives qui vérifient une condition.
export function plagesDe(n, test) {
  const out = [];
  for (let k = 0; k < n;) {
    if (!test(k)) { k++; continue; }
    let j = k;
    while (j < n && test(j)) j++;
    out.push([k, j - 1]);
    k = j;
  }
  return out;
}

/* La feuille promet une relecture toutes les heures. Le cache la permettait,
   rien ne la déclenchait : le retour au premier plan la relit quand l'heure a
   changé, et pas plus souvent. */
export function surRetourAuPremierPlan(rappel) {
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) return;
    if (!enEchec && (heureCharge === null || heureCharge === heureCle())) return;
    rappel();
  });
}

const CARDINAUX = ["nord", "nord-est", "est", "sud-est", "sud", "sud-ouest", "ouest", "nord-ouest"];
export const CARD_ABR = ["N", "NE", "E", "SE", "S", "SO", "O", "NO"];
export const iCard = d => Math.round((((d % 360) + 360) % 360) / 45) % 8;
export const cardinal = d => CARDINAUX[iCard(d)];
// « de est » et « de ouest » ne se disent pas.
export const dCardinal = d => {
  const c = cardinal(d);
  return (c[0] === "e" || c[0] === "o" ? "d'" : "de ") + c;
};
/* La direction d'un point, non celle d'où vient le vent : « au nord-est », mais
   « à l'est ». Les vues du soleil, de la lune et du beau temps s'en servent, et
   la liste des huit points n'existe qu'ici. */
export const versCardinal = d => {
  const c = cardinal(d);
  return /^[aeiou]/.test(c) ? `à l'${c}` : `au ${c}`;
};

/* La provenance d'une masse : « elle vient du sud-ouest », « elle vient de
   l'est ». Troisième forme du même mot, pour une troisième phrase. */
export const duCardinal = d => {
  const c = cardinal(d);
  return /^[aeiou]/.test(c) ? `de l'${c}` : `du ${c}`;
};
