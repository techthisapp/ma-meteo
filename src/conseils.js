/* Ce qui est à savoir, journée par journée.

   Une règle ne parle que si elle a quelque chose à dire. « Aucune lame annoncée
   d'ici demain 16 h » occupait la première ligne tous les jours de beau temps :
   une phrase qu'on lit cent fois pour n'y rien apprendre finit par cacher celles
   qui comptent. Le silence est l'état par défaut, et le bloc disparaît quand il
   n'y a rien.

   Le même moteur tourne sur trois fenêtres, et c'est la fenêtre qui décide du
   bloc : la fin de la journée en cours, puis demain, puis après-demain. Un fait
   appartient au premier bloc dont la fenêtre le contient, et les suivants ne le
   redisent pas. Un seul moteur, trois fenêtres : les alertes journalières, qui
   portaient leurs propres seuils sur des moyennes de journée, n'ont plus lieu
   d'être.

   Chaque ligne porte sa journée et sa portée en heures. La journée nomme le
   bloc, la portée sert de garde-fou.

   Les seuils sont ceux du document de reprise, et ils sont uniques : le bandeau
   et cette section portaient dans « Mon jardin » deux jeux distincts pour le
   gel, la chaleur et le vent, si bien que le bandeau pouvait se taire sur un gel
   que la section annonçait, sur le même écran. */

import { nombreFr, heureTxt, heureParis, minuteParis, esc } from "./horloge.js";
import { plagesDe, divergencePluie, SEUIL_LAME, SEUIL_RISQUE, SEUIL_COUVERT, SEUIL_RAFALE }
  from "./previsions.js";
import { POLLENS, DEGRADE, niveauDe, etatPollen } from "./air.js";

export const SEUILS = {
  /* Ces trois-là sont repris de `previsions.js`, qui les emploie aussi pour la
     reprise du temps sensible. La valeur n'est écrite qu'une fois. */
  lame: SEUIL_LAME,       // millimètres, seuil de mention unique
  risque: SEUIL_RISQUE,   // pour cent, seuil de mention unique
  gel: 1,                 // degrés
  rafale: SEUIL_RAFALE,   // kilomètres par heure, repris de previsions.js
  ventMoyen: 25,          // kilomètres par heure
  chaleur: 30,            // degrés
  humidite: 90,           // pour cent
  humiditeHeures: 4,      // heures consécutives
  humiditeTmin: 10,       // degrés
  humiditeTmax: 26,       // degrés
  uv: 7,                  // indice
  alerteLame: 15,         // millimètres, alerte du bandeau
  risqueSeul: 40,         // pour cent, seuil d'une ligne de risque à elle seule
  couvert: SEUIL_COUVERT, // pour cent de couverture, seuil du ciel couvert
  tenue: 3,               // heures, durée qu'une bascule de ciel doit tenir
  bascule: 6,             // degrés, écart qui vaut un refroidissement ou un réchauffement
  veille: 5,              // degrés, écart avec la même heure la veille qui mérite d'être dit
  fourchette: 5,          // degrés, étendue des scénarios sur un maximum qui mérite d'être dite
  desaccord: 4,           // degrés, écart entre modèles qui vaut d'être signalé
  ressenti: 5,            // degrés, écart entre le ressenti et la température
  pression: 6,            // hectopascals, variation qui annonce un changement
  astreProche: 3,         // heures, au-delà desquelles un lever ou un coucher n'est plus un fait
};

const ORAGE = [95, 96, 99];
const NEIGE = [71, 73, 75, 77, 85, 86];
const BROUILLARD = [45, 48];

// Trois lignes au plus : au-delà, un bloc cesse d'être un résumé. Le même
// plafond vaut pour un bloc composé de deux fenêtres, d'où l'export.
export const LIGNES_MAX = 3;

/* Le nom d'une journée, compté depuis aujourd'hui. Il est absolu, non relatif au
   début de la fenêtre : une règle qui tourne sur après-demain appellerait sinon
   ce jour « demain ». */
const MOTS_JOUR = ["", "demain ", "après-demain "];
const ecartJours = (a, b) =>
  Math.round((new Date(`${a}T12:00`) - new Date(`${b}T12:00`)) / 86400000);

export function conseils(s, g) {
  if (!s) return [];
  const ici = (g && g.aujourdhui) || s.jour[0];
  const jDe = k => ecartJours(s.jour[k], ici);
  const motJour = j => MOTS_JOUR[j] !== undefined ? MOTS_JOUR[j] : "";
  const H = k => heureTxt(s.heure[k]);
  const dem = k => motJour(jDe(k)) + H(k);

  /* La borne de fin est l'heure qui suit la dernière heure de la plage, et c'est
     son jour qui décide du mot. Le test portait sur la seule heure vingt-trois :
     une plage finissant à quatorze heures le lendemain s'écrivait « de 16 h à
     14 h », une fin avant son début. */
  const jFin = k => (k + 1 < s.n ? jDe(k + 1) : jDe(k) + (s.heure[k] === 23 ? 1 : 0));
  const fin = k => motJour(jFin(k)) + heureTxt((s.heure[k] + 1) % 24);

  /* L'écriture d'une plage est une fonction pure, `ecrirePlage`, plus bas. */
  const plage = (a, b) => ecrirePlage(jDe(a), s.heure[a], jDe(b), s.heure[b], jFin(b));

  const lignes = [];
  /* `h` est la portée de la ligne, en heures à partir de maintenant : c'est
     l'heure qui suit le dernier instant dont elle parle. `j` est la journée
     dont elle parle, comptée depuis aujourd'hui : c'est elle qui nomme le bloc
     qui la porte. */
  const decalage = (g && g.decalage) || 0;
  /* Chaque conseil porte le détail où il mène, jalon 11, lot 2 : la voie du
     ruban qui le montre, ou la feuille de l'air. Le symbole le donne par
     défaut ; le soleil et la brume servent chacun à deux sortes de conseils,
     et leurs appels le précisent. */
  /* `k` est la dernière heure dont parle la ligne, ou la plage `[début, fin]`
     de son événement. `de` et `jusqua` gardent cette plage, comptée depuis
     maintenant : la page ouverte par le conseil s'y cale et la met en avant,
     version 233. */
  /* `sujet` nomme ce que la ligne annonce avec ses heures, la pluie ou les
     rafales : la phrase sous la bande horaire ne le répète pas, version 241. */
  const dire = (i, grav, k, t, d = DESTINATIONS[i] || null, sujet = null) => {
    const [a, b] = Array.isArray(k) ? k : [k, k];
    lignes.push({ i, g: grav, h: decalage + b + 1, j: jDe(Math.min(b, s.n - 1)), t, d,
      de: decalage + a, jusqua: decalage + b, sujet });
  };
  const plagesCode = codes => plagesDe(s.n, k => codes.includes(s.code[k]));

  // 1. L'orage, qui passe avant tout le reste.
  const or = plagesCode(ORAGE);
  if (or.length) {
    dire("orage", 10, [or[0][0], or[or.length - 1][1]],
      `Orages annoncés ${plage(or[0][0], or[or.length - 1][1])}.`);
  }

  // 2. La neige, avec sa lame quand elle est mesurable.
  const ne = plagesCode(NEIGE);
  if (ne.length) {
    const mmNe = ne.reduce((a, [x, y]) => {
      let t = a; for (let k = x; k <= y; k++) t += s.mm[k]; return t;
    }, 0);
    dire("neige", 9.5, [ne[0][0], ne[ne.length - 1][1]],
      `Neige annoncée ${plage(ne[0][0], ne[ne.length - 1][1])}`
      + (mmNe >= SEUILS.lame ? `, ${nombreFr(mmNe)} mm attendus.` : "."), DESTINATIONS.neige, "pluie");
  }

  /* 3. La pluie. Elle ne parle que s'il en tombe, ou si les deux modèles ne
     s'accordent pas, ou si le risque est assez fort pour qu'on s'en soucie. */
  const pl = plagesDe(s.n, k => s.mm[k] >= SEUILS.lame);
  const tot = s.mm.reduce((a, b) => a + b, 0);
  const div = divergencePluie(s);

  if (div && !ne.length) {
    /* Quand les deux modèles ne s'accordent pas, c'est la ligne de pluie qui le
       dit : deux lignes, l'une affirmative et l'autre dubitative, se
       contrediraient à la lecture. */
    dire("goutte", 9, [0, s.n - 1], div.bas < SEUILS.lame
      ? `Pluie incertaine, jusqu'à ${nombreFr(div.haut)} mm selon le modèle.`
      : `Pluie incertaine, de ${nombreFr(div.bas)} à ${nombreFr(div.haut)} mm `
        + `selon le modèle.`);
  } else if (pl.length && !ne.length) {
    dire("goutte", 9, [pl[0][0], pl[pl.length - 1][1]],
      `Pluie ${pl.length > 1 ? "par intervalles " : ""}`
      + `${plage(pl[0][0], pl[pl.length - 1][1])}, ${nombreFr(tot)} mm attendus.`,
      DESTINATIONS.goutte, "pluie");
  } else if (!pl.length && !ne.length) {
    /* Sans lame annoncée, un risque fort mérite encore une ligne : c'est une
       information, alors qu'un risque de cinq pour cent n'en est pas une. */
    const rx = Math.round(Math.max(...s.pb));
    if (rx >= SEUILS.risqueSeul) {
      const kr = s.pb.indexOf(Math.max(...s.pb));
      dire("goutte", 7.5, kr, `Risque de pluie jusqu'à ${rx} % vers ${dem(kr)}.`);
    }
  }

  // 4. Le brouillard, qui décide d'une heure de départ.
  const br = plagesCode(BROUILLARD);
  if (br.length) {
    dire("brume", 7, [br[0][0], br[br.length - 1][1]],
      `Brouillard attendu ${plage(br[0][0], br[br.length - 1][1])}.`);
  }

  // 5. Le gel. Le minimum s'arrondit au degré, comme partout, et le mot
  //    s'accorde : « jusqu'à 1 degré », « jusqu'à -3 degrés ».
  const gel = plagesDe(s.n, k => s.t[k] <= SEUILS.gel);
  if (gel.length) {
    const bas = Math.round(Math.min(...s.t));
    dire("alerte", 6, [gel[0][0], gel[gel.length - 1][1]],
      `Gel probable ${plage(gel[0][0], gel[gel.length - 1][1])}, `
      + `jusqu'à ${bas} degré${Math.abs(bas) >= 2 ? "s" : ""}.`);
  }

  // 6. Le vent. La règle regarde la rafale, non la seule moyenne.
  const gv = plagesDe(s.n, k => s.raf[k] >= SEUILS.rafale || s.v[k] >= SEUILS.ventMoyen);
  if (gv.length) {
    dire("vent", 5, [gv[0][0], gv[gv.length - 1][1]],
      `Rafales à ${Math.round(Math.max(...s.raf))} km/h `
      + `${plage(gv[0][0], gv[gv.length - 1][1])}.`, DESTINATIONS.vent, "rafales");
  }

  /* 7. La chaleur, et 8. le renversement de température. Les deux se décident
     ensemble : ils nommaient le même chiffre à la suite, « Jusqu'à 33 degrés
     vers demain 14 h » puis « Réchauffement de 8 degrés, 33° demain ». Quand
     c'est le cas, seul le renversement paraît : il dit le même maximum et, en
     plus, d'où l'on vient. */
  const mx = g && g.maxima;
  const bascule = mx ? Math.round(mx.demain) - Math.round(mx.aujourdhui) : 0;
  const renverse = mx && Math.abs(bascule) >= SEUILS.bascule;

  const tmax = Math.max(...s.t);
  if (tmax >= SEUILS.chaleur
    && !(renverse && Math.round(tmax) === Math.round(mx.demain))) {
    const kt = s.t.indexOf(tmax);
    dire("soleil", 4, kt, `Jusqu'à ${Math.round(tmax)} degrés vers ${dem(kt)}.`);
  }

  /* 8. Le renversement de température, d'un maximum de journée à l'autre. Une
     prévision qui annonce huit degrés de moins demain mérite mieux qu'un chiffre
     noyé dans un graphique.

     La règle coupait en deux la fenêtre de vingt-quatre heures et comparait les
     deux maximums, ce qui revenait à comparer un après-midi à une nuit : elle
     annonçait un refroidissement tous les jours de beau temps, et nommait « le
     plus chaud de demain » un relevé du petit matin, très en dessous du maximum
     réel du lendemain. Les deux maximums viennent maintenant des journées
     entières, à la même source que la table de la semaine. */
  if (renverse) {
    // La ligne parle du dernier instant de la fenêtre, donc de la journée entière.
    dire("thermo", 3.5, [0, s.n - 1],
      `${bascule < 0 ? "Refroidissement" : "Réchauffement"} de ${Math.abs(bascule)} degrés `
      + `demain, ${Math.round(mx.demain)}° au plus chaud contre `
      + `${Math.round(mx.aujourdhui)}° aujourd'hui.`);
  }

  /* 9. Le désaccord entre modèles. Trois voix, toutes déjà chargées : le modèle
     global, AROME par-dessus lui sur les trois premiers jours, et la médiane des
     scénarios d'ICON. Aucune requête nouvelle.

     La phrase nomme les valeurs extrêmes et l'échéance concernée, et se pose là
     où l'écart est le plus large. Au delà de la portée d'AROME les deux
     premières voix se confondent, et il n'en reste que deux : la phrase vaut
     encore, elle porte simplement sur un désaccord entre deux modèles.

     Elle passe devant la fourchette des scénarios, qui dit la dispersion d'un
     seul modèle : deux modèles qui se contredisent est un fait plus fort qu'un
     modèle qui hésite. */
  const med = g && g.medianes;
  if (Array.isArray(s.tS) && Array.isArray(med)) {
    let kd = -1, large = 0, bas = 0, haut = 0;
    for (let k = 0; k < s.n; k++) {
      const voix = [s.t[k], s.tS[k], med[k]]
        .filter(v => v !== null && v !== undefined && Number.isFinite(v));
      if (voix.length < 2) continue;
      const mn = Math.min(...voix), mx = Math.max(...voix);
      if (mx - mn > large) { large = mx - mn; kd = k; bas = mn; haut = mx; }
    }
    if (kd >= 0 && large >= SEUILS.desaccord) {
      dire("jauge", 3.7, kd,
        `Les modèles ne s'accordent pas vers ${dem(kd)}, `
        + `de ${Math.round(bas)} à ${Math.round(haut)} degrés.`);
    }
  }

  /* 10. La fourchette des scénarios sur le maximum de la journée. Elle ne se dit
     que là où elle a de la matière : à l'heure en cours la dispersion vaut un
     demi-degré et la phrase serait creuse, à trois jours elle vaut cinq degrés
     et change la décision.

     Elle ne redit pas le maximum que la règle de chaleur ou celle du
     renversement viennent de nommer : c'est l'écart qu'elle apporte, non le
     chiffre. */
  const sc = g && g.scenarios;
  if (sc && sc.maxi - sc.mini >= SEUILS.fourchette) {
    dire("jauge", 3.4, [0, s.n - 1],
      `Scénarios partagés sur le maximum, de ${Math.round(sc.mini)} `
      + `à ${Math.round(sc.maxi)}°.`);
  }

  /* 11. La comparaison avec la veille, à la même heure. C'est le premier repère
     qu'on cherche en ouvrant l'application : le thermomètre seul ne dit pas s'il
     fait plus doux ou plus frais qu'hier, et le renversement de la règle 8 parle
     de demain, non de maintenant.

     Elle ne se pose que sur la fenêtre de la journée en cours, la seule dont
     l'heure en cours fasse partie : le contexte ne porte la veille que là. Le
     seuil est celui d'une masse d'air qui a changé, non d'une oscillation
     ordinaire. */
  const vl = g && g.veille;
  if (vl && Math.abs(vl.ecart) >= SEUILS.veille) {
    dire("thermo", 3.6, 0,
      `${Math.abs(vl.ecart)} degrés de ${vl.ecart < 0 ? "moins" : "plus"} qu'hier `
      + `à la même heure, ${Math.round(vl.t)}° contre ${Math.round(vl.hier)}°.`);
  }

  /* 12. Le ressenti, quand il s'écarte franchement de la température. C'est lui
     qui dit comment s'habiller, non le thermomètre. */
  let kr = 0;
  for (let k = 1; k < s.n; k++) {
    if (Math.abs(s.res[k] - s.t[k]) > Math.abs(s.res[kr] - s.t[kr])) kr = k;
  }
  const eRes = s.res[kr] - s.t[kr];
  if (Math.abs(eRes) >= SEUILS.ressenti) {
    dire("thermo", 3.2, kr,
      `Ressenti ${Math.round(s.res[kr])}° pour ${Math.round(s.t[kr])}° vers ${dem(kr)}.`);
  }

  // 13. L'air saturé sous une température douce.
  const mal = plagesDe(s.n, k =>
    s.hum[k] >= SEUILS.humidite && s.t[k] >= SEUILS.humiditeTmin && s.t[k] <= SEUILS.humiditeTmax)
    .filter(([a, b]) => b - a >= SEUILS.humiditeHeures);
  if (mal.length) {
    dire("goutte", 3, [mal[0][0], mal[0][1]],
      `Air saturé ${plage(mal[0][0], mal[0][1])} sous une température douce. `
      + `Brouillard et rosée persistante possibles.`);
  }

  /* 14. La pression. Une baisse marquée annonce une dégradation, une hausse une
     amélioration : c'est la plus ancienne lecture du temps, et la seule qui
     porte au-delà de la fenêtre. */
  const dp = Math.round(s.pres[s.n - 1] - s.pres[0]);
  if (Math.abs(dp) >= SEUILS.pression) {
    /* La ligne nomme sa journée hors du jour même : dans le bloc de demain, une
       pression sans jour ne se situait pas, ce que la garde des fenêtres a
       relevé le 27 septembre 2026. */
    const quandP = nomJour(jDe(s.n - 1)).trim();
    const leJour = quandP ? ` ${quandP}` : "";
    dire("jauge", 2.5, [0, s.n - 1], dp < 0
      ? `Pression en baisse${leJour} de ${-dp} hPa, dégradation probable.`
      : `Pression en hausse${leJour} de ${dp} hPa, amélioration probable.`);
  }

  /* 15. La bascule du ciel. Le premier passage d'un régime à l'autre qui tienne
     trois heures : « le ciel se dégage vers 16 h » vaut mieux qu'une courbe de
     couverture. */
  const couvert = k => s.nua[k] >= SEUILS.couvert;
  for (let k = 1; k < s.n; k++) {
    if (couvert(k) === couvert(0)) continue;
    let tient = true;
    for (let j = k; j < Math.min(k + SEUILS.tenue, s.n); j++) {
      if (couvert(j) !== couvert(k)) { tient = false; break; }
    }
    if (!tient) continue;
    /* La bascule du ciel mène au ciel, version 238 : le symbole du nuage
       n'avait pas de destination, celui du soleil menait à la température. */
    dire(couvert(k) ? "nuage" : "soleil", 2, k,
      couvert(k) ? `Le ciel se couvre vers ${dem(k)}.` : `Le ciel se dégage vers ${dem(k)}.`, "nua");
    break;
  }

  /* 16. Le lever ou le coucher du Soleil, quand il tombe dans les trois heures.
     Au-delà, ce n'est plus un fait de la journée mais une donnée d'almanach, et
     l'écran du soleil est là pour cela. */
  if (g && g.evenement) {
    const dh = (g.evenement.date - Date.now()) / 3600000;
    if (dh > 0 && dh <= SEUILS.astreProche) {
      dire(g.evenement.lever ? "lever" : "coucher", 1.8, Math.ceil(dh),
        `${g.evenement.lever ? "Lever" : "Coucher"} du soleil `
        + `${heureTxt(heureParis(g.evenement.date))} ${String(minuteParis(g.evenement.date))
          .padStart(2, "0")}.`);
    }
  }

  // 17. L'indice ultraviolet.
  const uvx = Math.max(...s.uv);
  if (uvx >= SEUILS.uv) {
    const ku = s.uv.indexOf(uvx);
    dire("soleil", 1, ku, `Indice UV ${Math.round(uvx)} vers ${dem(ku)}. Exposition à limiter.`, "uv");
  }

  /* 18. L'air. Il ne se dit qu'au delà du niveau dégradé : en deçà, c'est une
     donnée de fond que la feuille de l'air porte déjà, et une ligne qui
     paraîtrait tous les jours cesserait d'être lue. La gravité suit le niveau,
     un air mauvais passant devant le vent et la chaleur.

     La ligne nomme le pire niveau de la plage, non celui de son début : c'est
     lui qui décide si l'on sort. */
  const air = g && g.air;
  if (air && Array.isArray(air.aqi)) {
    const pa = plagesDe(s.n, k => Number.isFinite(air.aqi[k]) && air.aqi[k] >= DEGRADE);
    if (pa.length) {
      const [a, b] = [pa[0][0], pa[pa.length - 1][1]];
      let pirek = a;
      for (let k = a; k <= b; k++) if ((air.aqi[k] || 0) > (air.aqi[pirek] || 0)) pirek = k;
      const niv = niveauDe(air.aqi[pirek]);
      dire("brume", 4.5 + niv.rang * 0.7, b,
        `Air ${niv.nom} ${plage(a, b)}, indice ${air.aqi[pirek]}.`, "feuille:air");
    }
  }

  /* 19. Les pollens du profil, au pic seulement. Une saison dure des semaines
     et une ligne quotidienne pendant six semaines ne se lit plus ; le pic, lui,
     est un fait de quelques jours. Un seul pollen paraît, le plus fort rapporté
     à son propre seuil : les taxons n'ont pas la même échelle, trois grains
     d'ambroisie pesant ce que trente grains de bouleau pèsent. */
  if (air && air.pollens && Array.isArray(g.pollens)) {
    let fort = null;
    for (const p of POLLENS) {
      if (!g.pollens.includes(p.cle)) continue;
      const v = air.pollens[p.cle];
      if (!Array.isArray(v)) continue;
      for (let k = 0; k < s.n && k < v.length; k++) {
        if (etatPollen(p, v[k]) !== "pic") continue;
        if (!fort || v[k] / p.pic > fort.part) fort = { p, k, v: v[k], part: v[k] / p.pic };
      }
    }
    if (fort) {
      dire("pollen", 4.2, fort.k,
        `${fort.p.nom} au pic ${dem(fort.k)}, ${nombreFr(fort.v)} grains par mètre cube.`);
    }
  }

  return lignes.sort((a, b) => b.g - a.g).slice(0, LIGNES_MAX);
}

/* Le titre d'un bloc nomme les journées dont il parle, et elles seules. Sur les
   deux journées qui suivent, une seule peut avoir quelque chose à dire : le
   titre ne promet alors pas l'autre. */
export function titreJours(lignes) {
  const j = [...new Set(lignes.map(x => x.j))].sort((a, b) => a - b);
  const nom = x => (x === 1 ? "Demain" : x === 2 ? "Après-demain" : "");
  if (!j.length) return "";
  if (j.length === 1) return nom(j[0]);
  return `Demain et après-demain`;
}

/* Une plage horaire en mots, à partir du jour et de l'heure de son début, du
   jour et de l'heure de sa dernière heure, et du jour de l'heure qui suit. Le
   nom du jour ne s'écrit qu'une fois : « demain de 03 h à 06 h ». Une journée
   entière se dit « toute la journée de demain » ; la forme mécanique donnait
   « de après-demain 00 h à 00 h », relevé le 24 septembre 2026 quand les
   conseils sont passés en deux lignes. « De » s'élide devant une voyelle, et
   une fin à minuit s'écrit « minuit » quand le jour qui suit n'a pas de nom :
   « 00 h » seul ne se situait pas. */
const deMot = x => (/^[aeiouyàâéèêh]/i.test(x) ? `d'${x}` : `de ${x}`);
const nomJour = j => (MOTS_JOUR[j] !== undefined ? MOTS_JOUR[j] : "");
export function ecrirePlage(ja, ha, jb, hb, jFinB) {
  if (ha === 0 && hb === 23 && ja === jb && ja > 0 && nomJour(ja)) {
    return `toute la journée ${deMot(nomJour(ja).trim())}`;
  }
  const hFin = heureTxt((hb + 1) % 24);
  if (ja === jFinB && ja > 0) return `${nomJour(ja)}de ${heureTxt(ha)} à ${hFin}`;
  const fin = (hb + 1) % 24 === 0 && !nomJour(jFinB) ? "minuit" : `${nomJour(jFinB)}${hFin}`;
  return `${deMot(`${nomJour(ja)}${heureTxt(ha)}`)} à ${fin}`;
}

/* Les grandes lignes de la semaine, jalon 12, lot 4 : trois phrases au plus
   sur les jours à venir, tirées de la charge quotidienne, par ordre de
   gravité. Chaque phrase porte une virgule qui la coupe en titre et
   précision, comme les conseils de l'accueil. Les seuils sont ceux de
   l'accueil : chaleur à 30°, gel à 1°. La charge quotidienne ne porte pas de
   rafales ; le vent se juge sur sa vitesse moyenne la plus forte.

   Chaque journée : { nom, tn, tx, mm, pb, code, vent }, le nom étant
   « aujourd'hui », « demain » ou le jour de la semaine en toutes lettres. */
export function grandesLignes(jours) {
  if (!jours || jours.length < 2) return [];
  const out = [];
  const dire = (i, g, t) => out.push({ i, g, t });
  const orages = jours.filter(j => ORAGE.includes(j.code));
  if (orages.length) {
    const o = orages[0];
    const noms = orages.slice(0, 2).map(j => j.nom).join(" et ");
    dire("orage", 10, `${orages.length > 1 ? "Orages probables" : "Orage probable"} ${noms}, `
      /* Le jour ne se répète dans la précision que si le titre en nomme deux. */
      + (o.mm >= SEUILS.lame ? `${nombreFr(o.mm)} mm attendus${orages.length > 1 ? ` ${o.nom}` : ""}.`
        : `risque de pluie ${Math.round(o.pb)} %.`));
  }
  const froid = jours.reduce((a, j) => (j.tn < a.tn ? j : a));
  if (froid.tn <= SEUILS.gel) dire("alerte", 9, `Gel possible ${froid.nom}, ${Math.round(froid.tn)}° au plus froid.`);
  const chaud = jours.reduce((a, j) => (j.tx > a.tx ? j : a));
  if (chaud.tx >= SEUILS.chaleur) {
    const n = jours.filter(j => j.tx >= SEUILS.chaleur - 2).length;
    dire("thermo", 8, `Chaleur jusqu'à ${Math.round(chaud.tx)}° ${chaud.nom}, `
      + (n > 1 ? `${n} jours à ${SEUILS.chaleur - 2}° et plus.` : `le jour le plus chaud.`));
  }
  /* Le vent fort se juge sur les rafales, au seuil des rafales, 3 octobre
     2026 : le seuil des rafales appliqué au vent moyen appelait « fort » un
     vent que le ruban dit modéré. */
  const venteux = jours.reduce((a, j) => ((j.raf ?? 0) > (a.raf ?? 0) ? j : a));
  if ((venteux.raf ?? 0) >= SEUILS.rafale) {
    dire("vent", 7, `Vent fort ${venteux.nom}, rafales jusqu'à ${Math.round(venteux.raf)} km/h.`);
  }
  const pluvieux = jours.map((j, k) => ({ j, k })).filter(x => x.j.mm >= 1);
  if (!pluvieux.length) {
    dire("soleil", 5, `Semaine sèche, aucune pluie notable d'ici ${jours[jours.length - 1].nom}.`);
  } else if (pluvieux[0].k >= 2) {
    const f = pluvieux[0].k;
    dire("goutte", 6, `Sec jusqu'à ${jours[f - 1].nom}, pluie à partir de ${jours[f].nom}.`);
  } else {
    const p = pluvieux.reduce((a, x) => (x.j.mm > a.j.mm ? x : a));
    if (p.j.mm >= 5) dire("goutte", 6, `Pluie la plus forte ${p.j.nom}, ${nombreFr(p.j.mm)} mm attendus.`);
  }
  const ecart = jours[jours.length - 1].tx - jours[0].tx;
  if (Math.abs(ecart) >= 5) {
    const der = jours[jours.length - 1];
    dire("thermo", 4, `Températures en ${ecart > 0 ? "hausse" : "baisse"}, de ${Math.round(jours[0].tx)}° `
      + `${jours[0].nom} à ${Math.round(der.tx)}° ${der.nom}.`);
  }
  return out.sort((a, b) => b.g - a.g).slice(0, 3);
}

/* La tendance de la semaine suivante, jalon 13, lot 4 : au-delà des sept
   premiers jours, la prévision dit une tendance, pas le temps d'une journée.
   Une seule ligne la résume : la moyenne des maximums comparée à celle de la
   semaine en cours, plus chaude ou plus fraîche au-delà de deux degrés
   d'écart, et le nombre de jours où il tombe au moins un millimètre. Il faut
   cinq journées de la semaine suivante pour en parler. */
export function tendanceSuivante(cetteSemaine, suivante) {
  if (!cetteSemaine?.length || !suivante || suivante.length < 5) return null;
  const moy = l => l.reduce((a, j) => a + j.tx, 0) / l.length;
  const m1 = moy(cetteSemaine), m2 = moy(suivante);
  const ecart = m2 - m1;
  const sens = ecart >= 2 ? "plus chaude" : ecart <= -2 ? "plus fraîche" : "semblable";
  const n = suivante.filter(j => j.mm >= 1).length;
  const pluie = n === 0 ? "sans pluie notable" : n === 1 ? "un jour de pluie" : `${n} jours de pluie`;
  return { i: "thermo", g: 3, t: `Semaine prochaine ${sens}, autour de ${Math.round(m2)}° au plus chaud, ${pluie}.` };
}

/* La destination de chaque sorte de conseil, par son symbole. Le brouillard
   mène à l'humidité, faute de voie de la visibilité ; le gel et la chaleur à
   la température. */
const DESTINATIONS = {
  goutte: "mm", orage: "mm", neige: "mm", thermo: "t", alerte: "t", soleil: "t",
  jauge: "pres", vent: "v", brume: "hum", pollen: "feuille:air",
};

/* Un conseil en deux lignes, jalon 11, lot 2, d'après la troisième maquette :
   la phrase se coupe à sa première virgule ou à son premier point, le début
   en titre, la suite en précision. « Air dégradé de 16 h à 18 h, indice 40 »
   donne « Air dégradé de 16 h à 18 h » et « Indice 40 ». Une phrase sans
   coupure reste d'une ligne. Le conseil qui a un détail devient un bouton
   avec un chevron. */
/* La teinte d'une information clé, version 201, choix de Jérôme du
   13 octobre 2026 : les conseils se lisaient comme une liste de boutons,
   titre gras, filet et chevron. Ils prennent la forme d'un encadré « à
   retenir » : un filet coloré à gauche, dont la teinte suit la gravité, le
   titre et sa précision, sans chevron ni symbole. Le toucher mène toujours au
   détail. Quatre teintes : le danger en rouge (orage, gel), l'attention en
   orange (vent fort, chaleur, neige qui tombe, air dégradé ou brouillard), la
   gêne en jaune (soleil, indice UV, pollens), l'information en bleu. */
export function tonConseil(x) {
  if (x.i === "orage" || x.i === "alerte") return "danger";
  if (x.i === "vent" || (x.i === "thermo" && x.g >= 8) || (x.i === "neige" && x.g >= 9)
    || (x.i === "brume" && x.g >= 5.9)) return "attention";
  if (x.i === "pollen" || x.i === "soleil" || x.i === "brume") return "gene";
  return "info";
}

export const conseilsHTML = l => {
  if (!l || !l.length) return "";
  return l.map(x => {
    const phrase = x.t.replace(/\.\s*$/, "");
    const m = /^(.*?)(?:, |\. )(.*)$/.exec(phrase);
    const titre = m ? m[1] : phrase;
    const prec = m ? m[2].charAt(0).toUpperCase() + m[2].slice(1) : "";
    const tete = `<span class="cj-t"><b>${esc(titre)}</b>${prec ? `<em>${esc(prec)}</em>` : ""}</span>`;
    const ton = `cj-l cj-${tonConseil(x)}`;
    /* La phrase entière reste attachée au conseil : elle est ce que les
       contrôles comparent, et ce qu'une lecture à voix haute doit dire. */
    if (!x.d) return `<p class="${ton}" data-phrase="${esc(x.t)}">${tete}</p>`;
    /* La plage de l'événement suit la porte vers le détail, version 233. */
    const plage = Number.isFinite(x.de) && Number.isFinite(x.jusqua) ? ` data-heure="${x.de}" data-fin="${x.jusqua}"` : "";
    const cible = x.d.startsWith("feuille:") ? `data-feuille="${x.d.slice(8)}"` : `data-detail="${x.d}"${plage}`;
    return `<button type="button" class="${ton} cj-porte" ${cible} data-phrase="${esc(x.t)}" aria-label="${esc(x.t)}">`
      + tete + `</button>`;
  }).join("");
};
