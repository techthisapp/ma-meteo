/* Largeur des écrans. Section de la suite des contrôles, sortie de essais/controle.mjs
   le 2 octobre 2026 ; elle part d'un état neuf préparé par essais/banc.mjs. */

export const titre = "Largeur des écrans";
export const avecPage = true;

export default async T => {
  const { pg, ok, onglet, ouvrirEcran, ecranCiel } = T;
  for (const cle of ["accueil", "temps", "semaine", "soleil", "lune", "carte"]) {
    await ouvrirEcran(cle);
    /* Le débord se mesure sur la couche de contenu, non sur le document : le
       document est écrêté par `overflow-x:hidden`, ce qui masque la faute au
       lieu de la corriger. Un bloc qui sort de la fenêtre coupe la colonne des
       valeurs sur téléphone, et c'est lui qu'on cherche. */
    const trop = await pg.evaluate(() => {
      const ecran = document.getElementById("ecran");
      const debord = ecran.scrollWidth - ecran.clientWidth;
      const large = window.innerWidth;
      const coupables = [...ecran.querySelectorAll(".carte, .section, .plein, .bandeau, .groupe")]
        .filter(e => {
          const b = e.getBoundingClientRect();
          return b.width > 0 && (b.right > large + 1 || b.left < -1);
        })
        .map(e => e.className).slice(0, 3);
      if (debord <= 1 && !coupables.length) return null;
      return `${debord}px de débord | ${coupables.join(" | ")}`;
    });
    ok(`aucun débord horizontal sur ${cle}`, trop === null, trop);
  }
  await onglet("accueil");

  /* Constat du 24 décembre 2026 : à 320 points, les noms de la barre du bas se
     coupaient après une lettre, et la borne haute d'une journée recouvrait la
     barre des températures. */
  const avant = pg.viewportSize();
  await pg.setViewportSize({ width: 320, height: 700 });
  await onglet("semaine");
  await pg.waitForTimeout(400);
  const etroit = await pg.evaluate(() => {
    const noms = [...document.querySelectorAll(".onglet-seg")].map(b => {
      const t = b.querySelector("span"), r = document.createRange(); r.selectNodeContents(t);
      return r.getBoundingClientRect().right <= b.getBoundingClientRect().right && t.scrollWidth <= t.clientWidth + 1; });
    const bornes = [...document.querySelectorAll(".sem-r")].map(r => {
      const p = r.querySelector(".sem-piste"), x = r.querySelector(".sem-max");
      return !p || !x || p.getBoundingClientRect().right <= x.getBoundingClientRect().left + 1; });
    return { noms, bornes: bornes.filter(b => !b).length, jours: bornes.length };
  });
  ok("à 320 points, la barre du bas montre ses noms entiers et les bornes ne recouvrent rien",
    etroit.noms.length === 2 && etroit.noms.every(Boolean) && etroit.jours > 0 && etroit.bornes === 0, JSON.stringify(etroit));
  await pg.setViewportSize(avant);
  await onglet("accueil");

  /* Version 241, constats M6 et M7 de l'audit du 24 décembre 2026 : l'accueil
     sur deux colonnes à partir de 1 000 points, le même document qu'avant en
     dessous, et une seule écriture pour les titres posés sur le ciel. */
  const colonnes = async largeur => {
    await pg.setViewportSize({ width: largeur, height: 800 });
    await pg.waitForTimeout(700);
    return pg.evaluate(() => {
      const r = q => document.querySelector(`#ecran ${q}`)?.getBoundingClientRect();
      const bande = r("#bande"), retenir = r('[data-bloc="jour"] .retenir'), demain = r('[data-bloc="suite"]');
      const tuiles = r(".tuiles"), portes = r(".portes");
      const blocs = [...document.querySelectorAll("#ecran #bande, #ecran .tuiles, #ecran [data-bloc=suite], #ecran .portes")]
        .map(e => e.id || e.dataset.bloc || e.classList[e.classList.length - 1]).join();
      return { deux: tuiles.left > bande.right, blocs,
        gauche: [bande, retenir, demain].every(b => Math.abs(b.left - bande.left) < 2),
        droite: Math.abs(tuiles.left - portes.left) < 2, bord: Math.round(portes.right), centre: Math.round((bande.left + portes.right) / 2),
        debord: document.getElementById("ecran").scrollWidth - document.getElementById("ecran").clientWidth };
    });
  };
  const cote = { l1280: await colonnes(1280), l1000: await colonnes(1000), l999: await colonnes(999) };
  ok("à partir de 1 000 points de large, l'accueil se range sur deux colonnes",
    [cote.l1280, cote.l1000].every(c => c.deux && c.gauche && c.droite && c.debord <= 1 && c.blocs === "bande,suite,tuiles,portes")
    && Math.abs(cote.l1280.centre - 640) <= 1 && cote.l1000.bord <= 1000
    && !cote.l999.deux && cote.l999.blocs === "bande,tuiles,suite,portes", JSON.stringify(cote));
  await pg.setViewportSize(avant);
  await pg.waitForTimeout(500);
  const titres = await pg.evaluate(() => [".tu-portee", '[data-bloc="suite"] > h2'].map(q => {
    const e = document.querySelector(`#ecran ${q}`), c = getComputedStyle(e);
    return [c.fontSize, c.fontWeight, c.letterSpacing, c.textTransform, c.color, c.paddingLeft, Math.round(e.getBoundingClientRect().left)].join(" ");
  }));
  ok("« Jusqu'à minuit » et « Demain » ont la même écriture", titres[0] === titres[1] && /uppercase/.test(titres[0]), titres.join(" | "));

  /* Audit du 1er octobre 2026, constat 4.8 : en paysage, les marges latérales
     de l'encoche. Chromium ne simule pas l'encoche ; le contrôle force les
     deux jetons à 47 points, la marge d'un iPhone récent, et mesure que les
     onglets, le ruban, les commandes de la carte et le bouton de fermeture du
     ciel plein écran se tiennent au-delà. */
  await pg.setViewportSize({ width: 844, height: 390 });
  await pg.waitForTimeout(300);
  /* Les onglets se répartissent d'eux-mêmes sur la largeur : le premier se tient
     loin du bord avec ou sans marge. Le contrôle compare donc sa place sans
     marge et avec. */
  const premierOnglet = () => pg.evaluate(() => document.querySelector(".onglets [data-onglet]").getBoundingClientRect().left);
  const ongletSansMarge = await premierOnglet();
  await pg.evaluate(() => {
    document.documentElement.style.setProperty("--gauche", "47px");
    document.documentElement.style.setProperty("--droite", "47px");
  });
  await pg.waitForTimeout(300);
  const dans = sel => pg.evaluate(s => {
    const e = document.querySelector(s);
    if (!e) return `${s} absent`;
    const b = e.getBoundingClientRect();
    return b.left >= 47 && b.right <= window.innerWidth - 47 ? "" : `${s} de ${Math.round(b.left)} à ${Math.round(b.right)}`;
  }, sel);
  const decalage = (await premierOnglet()) - ongletSansMarge;
  const encoche = [await dans(".onglets [data-onglet]"), await dans(".onglets [data-onglet]:last-child"),
    decalage > 10 ? "" : `onglets décalés de ${Math.round(decalage)} points seulement`];
  await onglet("temps");
  encoche.push(await dans("#ecran .hh-bloc"));
  await onglet("carte");
  await pg.waitForTimeout(400);
  encoche.push(await dans("#caIci"), await dans("#caEchelle"));
  await ecranCiel(pg, "etoiles");
  await pg.waitForTimeout(400);
  if (await pg.locator("#ciBandeau").count()) {
    await pg.locator("#ciBandeau").click();
    await pg.waitForTimeout(500);
    encoche.push(await dans("#ciFermer"));
    await pg.locator("#ciFermer").click();
  } else encoche.push("bandeau du ciel absent");
  await pg.evaluate(() => {
    document.documentElement.style.removeProperty("--gauche");
    document.documentElement.style.removeProperty("--droite");
  });
  await pg.setViewportSize({ width: 390, height: 844 });
  await onglet("accueil");
  ok("en paysage, rien ne passe sous les marges latérales de l'encoche",
    encoche.every(x => x === ""), encoche.filter(Boolean).join(" ; "));

  /* Grand corps de texte. Safari suit le réglage d'accessibilité du système :
     à deux crans au-dessus, une valeur insécable débordait de sa carte et la
     colonne des heures se coupait au bord de l'écran. */
};
