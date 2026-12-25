#!/bin/bash
# Épreuve des gardes de la bande horaire de l'accueil, jalon 10, lot 1.
# Usage : essais/epreuve-bande.sh <n>
set -u
# Le navigateur des contrôles : celui du poste de développement de claude.ai
# s'il existe, sinon celui que Playwright installe (npx playwright install
# chromium). Le chemin était écrit en dur jusqu'au 1er octobre 2026, ce qui
# empêchait les contrôles de démarrer ailleurs, sur un poste avec Claude Code.
if [ -z "${CHROMIUM:-}" ] && [ -x /opt/pw-browsers/chromium-1194/chrome-linux/chrome ]; then
  CHROMIUM=/opt/pw-browsers/chromium-1194/chrome-linux/chrome
fi
. "$(dirname "$0")/borne.sh"
cd "$(dirname "$0")/.."
N="$1"
OLD="$PWD"
COPIE=/tmp/copie-bande-$N
rm -rf "$COPIE"; mkdir -p "$COPIE"
cp -r donnees essais icones src index.html manifest.webmanifest package.json \
  styles.css sw.js "$COPIE/"
ln -s "$OLD/node_modules" "$COPIE/node_modules"
cd "$COPIE"
PORT_ESSAIS=$((8360 + N))
JUSQUA="${JUSQUA_EPREUVE:-La bande horaire}"

case "$N" in
  1) # La bande descend sous les tuiles des paramètres.
     perl -0pi -e 's/        Bande\.bandeHoraire\(s, g\)\n        \+ \(lJour/        (lJour/' src/app.js
     perl -0pi -e 's/(          \+ `<\/div>` : ""\)), true\);/$1 + Bande.bandeHoraire(s, g), true);/' src/app.js
     ATTENDU="la bande horaire se pose sous les avis urgents, avant les tuiles et les portes" ;;
  2) # Douze heures seulement.
     perl -0pi -e 's/export const HEURES = 24;/export const HEURES = 12;/' src/bande.js
     ATTENDU="elle compte vingt-quatre heures, qui glissent sous le doigt" ;;
  3) # Le Soleil ne s'intercale plus.
     perl -0pi -e 's/      if \(!t \|\| t\.getTime\(\) < depart\.getTime\(\) \|\| t\.getTime\(\) >= fin\) continue;/      continue;/' src/bande.js
     ATTENDU="le coucher et le lever du Soleil s.intercalent à leur minute" ;;
  4) # La phrase oublie le moment de la pluie.
     perl -0pi -e 's/      : `Pluie \$\{quand\} de /      : `Pluie de /' src/bande.js
     ATTENDU="la phrase dit la pluie avec son moment, et les rafales fortes" ;;
  5) # Le trait des températures ne relie plus rien.
     perl -0pi -e 's/    points\.push\(\[x \+ LARGEUR_HEURE \/ 2, yDe\(s\.t\[k\]\)\]\);\n//' src/bande.js
     ATTENDU="un trait relie les températures des vingt-quatre heures" ;;
  6) # Le symbole de temps s'écrit en toutes lettres, le défaut de la première capture.
     perl -0pi -e 's/      \+ icoTemps\(icoCiel\(s\.code\[k\], s\.clair\[k\] === 1\), "bh-ic", 26\)/      + icoCiel(s.code[k], s.clair[k] === 1)/' src/bande.js
     ATTENDU="chaque heure porte son symbole, son degré et son vent" ;;
  7) # Le ciel de l'accueil reprend sa hauteur d'origine.
     perl -0pi -e 's/\.plein-accueil \.ci\{aspect-ratio:390 \/ 250\}/.plein-accueil .ci{aspect-ratio:390 \/ 306}/' styles.css
     ATTENDU="le ciel de l.accueil est plus bas que celui des autres écrans" ;;
  8) # Les tuiles passent sur une colonne quelle que soit la taille du texte.
     perl -0pi -e 's/\@container \(max-width:18rem\)\{\n  \.bd-mesures\.tuiles\{/\@container (max-width:60rem){\n  .bd-mesures.tuiles{/' styles.css
     ATTENDU="les neuf tuiles des paramètres se rangent sur deux colonnes, l.eau sur toute la largeur" ;;
  9) # La bande compte de nouveau les heures à fort risque sans quantité, le
     # défaut qui la faisait contredire la suite de la page.
     perl -0pi -e 's/export const pluvieuse = \(s, k\) => \(s\.mm\[k\] \?\? 0\) >= SEUIL_LAME;/export const pluvieuse = (s, k) => (s.mm[k] ?? 0) >= SEUIL_LAME || (s.pb[k] ?? 0) >= 50;/' src/bande.js
     ATTENDU="la bande dit les mêmes heures de pluie que la suite de la page" ;;
  10) # Le risque d'une période devient la moyenne de ses heures.
     perl -0pi -e 's/      pb: max\(k => s\.pb\[k\]\),/      pb: moy(k => s.pb[k]),/' src/ecritures.js
     ATTENDU="le risque d.une période est le plus fort de ses heures" ;;
  11) # L'heure touchée n'est plus désignée à la vue d'ensemble.
     perl -0pi -e 's/ouvrirLeTemps\(tps\.dataset\.heure != null \? Number\(tps\.dataset\.heure\) : null\)/ouvrirLeTemps(null)/' src/app.js
     ATTENDU="la liste y surligne l.heure touchée, à l.écran";;
  12) # Le retour renvoie en haut de l'accueil.
     perl -0pi -e 's/  rendre\(\);\n  window\.scrollTo\(\{ top: y, behavior: "instant" \}\);/  rendre();\n  window.scrollTo({ top: 0, behavior: "instant" });/' src/app.js
     ATTENDU="le retour ramène l.accueil à l.endroit quitté" ;;
  13) # Un onglet ne referme plus la page de détail.
     perl -0pi -e 's/  if \(detail\) \{ detail = null; history\.back\(\); \}\n  onglet = nom;/  onglet = nom;/' src/app.js
     ATTENDU="un onglet referme la page de détail" ;;
  14) # Une lecture reste d'une ouverture précédente.
     perl -0pi -e 's/    if \(heure === null\) Ruban\.poserHeure\(-1\);\n//' src/app.js
     ATTENDU="sans heure désignée, aucune lecture ne reste d.une ouverture précédente" ;;
  15) # Retirée le 3 octobre 2026 : le glissement du ruban n'existe plus, jalon 21, lot 2.
     echo "ÉPREUVE 15 RETIRÉE : le glissement du ruban n'existe plus, jalon 21, lot 2."; exit 0 ;;
  16) # La version du module n'est pas montée avec celle de la coque.
     perl -0pi -e 's/export const VERSION = "ma-meteo-v(\d+)";/export const VERSION = "ma-meteo-v1";/' src/version.js
     ATTENDU="le numéro de version est celui de la coque" ;;
  17) # Toute version publiée différente fait paraître l'offre, même plus ancienne.
     perl -0pi -e 's/p !== null && n !== null && p > n \? p : null/p !== null \&\& n !== null \&\& p !== n ? p : null/' src/version.js
     ATTENDU="une version plus ancienne publiée ne propose rien" ;;
  18) # La recherche ne se relance plus au retour au premier plan.
     perl -0pi -e 's/document\.addEventListener\("visibilitychange", \(\) => \{ if \(!document\.hidden\) chercherVersion\(\); \}\);//' src/app.js
     ATTENDU="une version plus récente publiée fait paraître l.offre de recharger" ;;
  19) # Le service worker repasse par le cache du navigateur.
     perl -0pi -e 's/fetch\(ev\.request, \{ cache: "no-cache" \}\)/fetch(ev.request)/' sw.js
     ATTENDU="le service worker redemande la coque sans le cache du navigateur" ;;
  20) # Retirée le 3 octobre 2026 : le glissement du ruban n'existe plus, jalon 21, lot 2.
     echo "ÉPREUVE 20 RETIRÉE : le glissement du ruban n'existe plus, jalon 21, lot 2."; exit 0 ;;
  21) # La largeur du dessin redevient fixe : le paysage grossit tout.
     perl -0pi -e 's/  L = largeurVoulue\(\);/  L = L_PORTRAIT;/' src/ruban.js
     ATTENDU="le ruban garde en paysage la densité du portrait" ;;
  22) # Les portes repassent sur une colonne.
     perl -0pi -e 's/\.portes\{display:grid;grid-template-columns:1fr 1fr;/.portes{display:grid;grid-template-columns:1fr;/' styles.css
     ATTENDU="les quatre portes se rangent en grille de deux sur deux" ;;
  23) # Les portes remontent au-dessus des chiffres du jour.
     perl -0pi -e 's/    corps \+= `<div class="section" data-bloc="portes">\$\{portesHTML\}<\/div>`;\n//' src/app.js
     perl -0pi -e 's/(      \+ panneauPluieProche\(\)\n)/$1      + `<div class="section" data-bloc="portes">\$\{portesHTML\}<\/div>`\n/' src/app.js
     ATTENDU="les quatre portes ferment l.accueil, après demain et après-demain" ;;
  24) # La tuile de l'air perd sa feuille.
     perl -0pi -e 's/"pas de mesure", "", null, "brume", "nuage", "air"\]/"pas de mesure", "", "air", "brume", "nuage", null]/' src/app.js
     ATTENDU="chaque tuile mène au détail de son paramètre" ;;
  25) # Le conseil ne se coupe plus en titre et précision.
     perl -0pi -e 's/    const m = \/\^\(\.\*\?\)\(\?:, \|\\\. \)\(\.\*\)\$\/\.exec\(phrase\);/    const m = null;/' src/conseils.js
     ATTENDU="un conseil se lit en deux lignes, titre et précision, avec son chevron" ;;
  26) # Les conseils perdent leur destination.
     perl -0pi -e 's/d = DESTINATIONS\[i\] \|\| null, sujet/d = null, sujet/' src/conseils.js
     ATTENDU="chaque conseil de l.accueil mène au détail qu.il décrit" ;;
  27) # La journée entière retombe dans la forme mécanique.
     perl -0pi -e 's/  if \(ha === 0 && hb === 23 && ja === jb/  if (false \&\& ha === 0 \&\& hb === 23 \&\& ja === jb/' src/conseils.js
     ATTENDU="une journée entière se dit « toute la journée », avec l.élision" ;;
  28) # La flèche retrouve ses cent quatre-vingts degrés de trop.
     perl -0pi -e 's/export const angleFleche = d => \(\(Math\.round\(d\) % 360\) \+ 360\) % 360;/export const angleFleche = d => (((Math.round(d) + 180) % 360) + 360) % 360;/' src/fleche.js
     ATTENDU="la flèche du vent montre où il va" ;;
  29) # Les rafales paraissent à toute heure.
     perl -0pi -e 's/\$\{r >= SEUIL_RAFALES \? `raf\. \$\{r\}` : ""\}/raf. \$\{r\}/; s/const avecRafales = s\.raf\.slice\(0, n\)\.some\(r => \(r \?\? 0\) >= SEUIL_RAFALES\);/const avecRafales = true;/' src/bande.js
     ATTENDU="les rafales ne paraissent dans la bande que fortes" ;;
  30) # La colonne du moment présent perd son fond.
     perl -0pi -e 's/    \+ `<span class="bh-fond" aria-hidden="true"><\/span>`\n//' src/bande.js
     ATTENDU="la colonne du moment présent se détache, sous le titre « Maintenant et prochaines heures »" ;;
  31) # Un fichier listé deux fois dans la coque.
     perl -0pi -e 's/  "\.\/src\/fleche\.js",\n/  "\.\/src\/fleche\.js",\n  "\.\/src\/vent\.js",\n/' sw.js
     ATTENDU="la coque hors ligne ne liste aucun fichier deux fois" ;;
  32) # Le département n'est plus écrit.
     perl -0pi -e 's/  \$\("navLieuDep"\)\.textContent = nomDep \|\| "";\n//' src/app.js
     ATTENDU="l.en-tête porte le département sous la commune, sans grandir" ;;
  33) # Les cartes de l'accueil perdent leur arrondi. Depuis le jalon 12, lot 6,
     # toute carte le reçoit de la règle générale : les deux règles se retirent.
     perl -0pi -e 's/\[data-bloc\] \.carte,\.portes \.porte\{border-radius:var\(--rayon-carte\)\}//' styles.css
     perl -0pi -e 's/(\.carte,\.groupe\{\n  background:var\(--surface\);\n)  border-radius:var\(--rayon-carte\);\n/$1/' styles.css
     ATTENDU="les cartes de l.accueil prennent l.arrondi de 24 points" ;;
  34) # L'onglet « Le temps » revient dans la barre.
     perl -0pi -e 's/(  \["accueil", "maison", "Accueil"\],\n)/$1  ["temps", "horloge", "Le temps"],\n/' src/app.js
     ATTENDU="les destinations sont les bonnes" ;;
  35) # Le niveau de confiance ne paraît plus sur la ligne.
     perl -0pi -e 's/      \+ \(accord \? `<em class="sem-conf">/      + (false \&\& accord ? `<em class="sem-conf">/' src/vues/avenir.js
     ATTENDU="chaque journée à venir porte son niveau de confiance, en un mot" ;;
  36) # La barre ne s'estompe plus.
     perl -0pi -e 's/<s class="sem-plage\$\{accord \? ` sem-\$\{accord\}` : ""\}" `/<s class="sem-plage" `/' src/vues/avenir.js
     ATTENDU="la barre s.estompe aux journées moins sûres, et elles seules" ;;
  37) # La semaine perd son graphique.
     perl -0pi -e 's/    corps: grapheSemaine\(jours, boutonSemaine\(plusDispo\)\) \+ /    corps: boutonSemaine(plusDispo) + /' src/vues/avenir.js
     ATTENDU="La semaine s.ouvre sur son graphique, un point par journée" ;;
  38) # Les jours passés ne sont plus atténués dans le graphique.
     perl -0pi -e 's/  const fonds = jours\.map\(\(j, k\) => \(j\.passe \|\| j\.auj \|\| j\.tend\)/  const fonds = jours.map((j, k) => (j.auj || j.tend)/' src/vues/avenir.js
     ATTENDU="le graphique atténue les jours passés et repère aujourd.hui" ;;
  39) # Le graphique n'est plus borné en largeur.
     perl -0pi -e 's/\.sg\{display:block;width:100%;max-width:520px;margin:0 auto\}/.sg{display:block;width:100%;margin:0 auto}/' styles.css
     ATTENDU="le graphique borne sa largeur, et se résume en une phrase" ;;
  40) # La chaleur n'est plus relevée.
     perl -0pi -e 's/  if \(chaud\.tx >= SEUILS\.chaleur\) \{/  if (chaud.tx >= 99) {/' src/conseils.js
     ATTENDU="les grandes lignes disent l.orage, la chaleur et la pluie la plus forte, par gravité" ;;
  41) # Une semaine sans pluie ne se dit plus.
     perl -0pi -e 's/    dire\("soleil", 5, `Semaine sèche, aucune pluie notable d.ici \$\{jours\[jours\.length - 1\]\.nom\}\.`\);//' src/conseils.js
     ATTENDU="une semaine sans pluie se dit sèche" ;;
  42) # Le jour de l'orage se répète toujours.
     perl -0pi -e 's/mm attendus\$\{orages\.length > 1 \? ` \$\{o\.nom\}` : ""\}\./mm attendus \$\{o.nom\}./' src/conseils.js
     ATTENDU="un orage seul ne répète pas son jour" ;;
  43) # La journée ouvre le ruban sans le caler sur son minuit.
     perl -0pi -e 's/  Ruban\.glisser\(cible - Ruban\.decalageCourant\(\)\);\n//' src/app.js
     ATTENDU="une journée dépliée mène à ses heures, le ruban ouvert à son minuit" ;;
  44) # Le week-end n'est plus repéré.
     perl -0pi -e 's/\$\{weekEnd \? " sem-we" : ""\}//' src/vues/avenir.js
     ATTENDU="le week-end de La semaine se repère d.un fond léger, et lui seul" ;;
  45) # Les cartes reprennent l'ancien arrondi.
     perl -0pi -e 's/\.carte,\.groupe\{\n  background:var\(--surface\);\n  border-radius:var\(--rayon-carte\);/.carte,.groupe{\n  background:var(--surface);\n  border-radius:var(--rayon-lg);/' styles.css
     ATTENDU="toute carte prend l.arrondi de 24 points, Le ciel compris" ;;
  46) # Le symbole de rangée perd sa pastille.
     perl -0pi -e 's/  border-radius:var\(--rayon-md\);background:color-mix\(in srgb, currentColor 14%, transparent\);\n\}/  border-radius:var(--rayon-md);\n}/' styles.css
     ATTENDU="le premier symbole d.une rangée se pose dans une pastille, teintée du Soleil dans la course du jour" ;;
  47) # La part se compte à un degré près au lieu de deux.
     perl -0pi -e 's/part2: Math\.round\(d\.filter\(v => Math\.abs\(v\) <= 2\)/part2: Math.round(d.filter(v => Math.abs(v) <= 1)/' src/justesse.js
     ATTENDU="la justesse se calcule par échéance : écart, biais et part à 2° près" ;;
  48) # Une échéance paraît même sans assez de relevés.
     perl -0pi -e 's/export const COUPLES_MIN = 5;/export const COUPLES_MIN = 1;/' src/justesse.js
     ATTENDU="une échéance ne paraît qu.avec assez de relevés" ;;
  49) # Après-demain revient dans le bloc de l'accueil.
     perl -0pi -e 's/(    const lSuite = \[\n)/$1      ...((x => x ? conseils(x, { aujourdhui: cejour, decalage: restant + 24 }) : [])(P.serieHoraire(restant + 24, 24, 12))),\n/' src/app.js
     ATTENDU="l.accueil ne parle que de demain, après-demain restant dans La semaine" ;;
  50) # La phrase sur le délai revient dans la carte de la justesse.
     perl -0pi -e 's/  return tete \+ lignes\n/  return tete + `<p class="note">12 jours relevés, sur les 60 qui assiéront les chiffres.<\/p>` + lignes\n/' src/vues/feuilles.js
     ATTENDU="les réglages disent la justesse sans phrase sur le délai" ;;
  51) # Le plafond ne se peint plus : l'ancienne nappe floutée revient seule.
     perl -0pi -e 's/  if \(d\.nappe > 0 && fer > 0\) \{/  if (false \&\& d.nappe > 0 \&\& fer > 0) {/' src/temps.js
     ATTENDU="un ciel couvert se peint en bancs de nuages, de jour comme de nuit, et non en flou" ;;
  52) # Le plafond de jour reprend les teintes de nuit.
     perl -0pi -e 's/  const lourd = poids;/  const lourd = 1;/' src/temps.js
     ATTENDU="un couvert sec de plein jour reste clair, la pluie l.assombrit" ;;
  53) # Le voile du bas retrouve la moitié du cadre.
     perl -0pi -e 's/position:absolute;left:0;right:0;bottom:0;height:44%;z-index:1;/position:absolute;left:0;right:0;bottom:0;height:52%;z-index:1;/' styles.css
     ATTENDU="les voiles de lisibilité se resserrent sur le texte, en bleu-gris" ;;
  54) # La quantité de pluie ne s'écrit plus au-dessus des barres.
     perl -0pi -e 's/      \+ `<text class="sg-mm\$\{j\.passe \? " sg-p" : ""\}" x="\$\{x\(k\)\.toFixed\(1\)\}" y="\$\{\(pied - h - 3\)\.toFixed\(1\)\}">\$\{q\}<\/text>`;/      ;/' src/vues/avenir.js
     ATTENDU="la pluie du graphique porte sa quantité, en millimètres" ;;
  55) # La ligne du vent disparaît.
     perl -0pi -e 's/\+ fonds \+ pluie \+ vent \+ ligne/+ fonds + pluie + ligne/' src/vues/avenir.js
     ATTENDU="le graphique trace les rafales du jour, avec la flèche de leur direction" ;;
  56) # Le graphique tasse seize jours dans la largeur de l'écran.
     perl -0pi -e 's/  const defile = n > 10;/  const defile = n > 99;/' src/vues/avenir.js
     ATTENDU="sur seize jours, le graphique défile à colonnes fixes et nomme la seconde semaine" ;;
  57) # La confiance ne réunit plus les deux modèles.
     perl -0pi -e 's/const reunis = resume\(\[\.\.\.\(icon \? vi : \[\]\), \.\.\.\(ecmwf \? ve : \[\]\)\]\);/const reunis = resume(ecmwf ? ve : vi);/' src/scenarios.js
     ATTENDU="la confiance réunit les deux modèles où ils se recouvrent, ECMWF seul au-delà, rien après" ;;
  58) # Les seuils de l'ensemble horaire reviennent.
     perl -0pi -e 's/  \[4, "moyenne"\],\n  \[7, "faible"\],/  [3, "moyenne"],\n  [6, "faible"],/' src/scenarios.js
     ATTENDU="les seuils de la confiance quotidienne tombent à quatre et à sept degrés" ;;
  59) # La semaine ignore les scénarios quotidiens.
     perl -0pi -e 's/    const sc = prevue \? Scenarios\.jour\(dd\.time\[k\]\) : null;/    const sc = null;/' src/vues/avenir.js
     ATTENDU="La semaine tire sa confiance des deux modèles, et le volet les compare" ;;
  60) # Les scénarios quotidiens ne demandent plus que sept jours.
     # Sa garde est dans la section « Les scénarios » : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/^const JOURS = 15;/const JOURS = 7;/m' src/scenarios.js
     ATTENDU="les deux modèles se demandent ensemble, sur quinze jours" ;;
  61) # La phrase ne dit plus que les modèles s'écartent.
     perl -0pi -e 's/const accord = s\.ecart >= 2 \?/const accord = s.ecart >= 99 ?/' src/vues/avenir.js
     ATTENDU="la confiance dit quand les deux modèles s.écartent, et nomme ECMWF seul au-delà" ;;
  62) # La tendance ne voit plus les écarts de température.
     perl -0pi -e 's/const sens = ecart >= 2 \? "plus chaude" : ecart <= -2 \?/const sens = ecart >= 20 ? "plus chaude" : ecart <= -20 ?/' src/conseils.js
     ATTENDU="la semaine suivante se dit en une ligne de tendance, et seulement avec cinq jours" ;;
  63) # La tendance se colle à la charge sans écarter les dates déjà prévues.
     perl -0pi -e 's/  const plus = tend\.filter\(t => t\.date > dernier\);/  const plus = tend;/' src/vues/avenir.js
     ATTENDU="la tendance prolonge la charge quotidienne, sans doublon, le symbole tiré de la pluie" ;;
  64) # Le bouton « Voir plus » disparaît.
     perl -0pi -e 's/  const plusDispo = lim >= i;/  const plusDispo = false;/' src/vues/avenir.js
     ATTENDU="La semaine se déplie d.un « Voir plus » commun au graphique et à la liste, jusqu.à la tendance" ;;
  65) # Une journée de tendance affiche une moyenne de pluie.
     perl -0pi -e 's/    const eau = k >= nPrev \? \(pb >= SEUILS\.risque/    const eau = false ? (pb >= SEUILS.risque/' src/vues/avenir.js
     ATTENDU="une journée de tendance dit la part de ses scénarios pluvieux, sans mot de confiance" ;;
  66) # Le plafond se cale de nouveau au point entier.
     perl -0pi -e 's/    const dx = \(\(t \* derive \* 0\.22\) % larg\) - larg;/    const dx = Math.round(((t * derive * 0.22) % larg) - larg);/' src/temps.js
     ATTENDU="le plafond du ciel couvert avance à chaque image, sans à-coup" ;;
  67) # L'onglet reprend son ancien nom.
     perl -0pi -e 's/  \["semaine", "semaine", "À venir"\],/  ["semaine", "semaine", "La semaine"],/' src/app.js
     ATTENDU="l.onglet des jours à venir s.appelle « À venir »" ;;
  68) # La rangée prise ne suit plus le doigt.
     # Sa garde est dans une section plus loin : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/    const suivre = \(\) => \{ el\.style\.transform = [^\n]*\n/    const suivre = () => {};\n/' src/vues/lieux.js
     ATTENDU="la rangée prise suit le doigt" ;;
  69) # La page reprend son ancien nom.
     perl -0pi -e 's/titre: "Heure par heure"/titre: "Le temps"/g; s/>Heure par heure<\/h1>/>Le temps<\/h1>/g' src/vues/heures.js
     ATTENDU="la page des heures s.appelle « Heure par heure »";;
  71) # Retirée le 3 octobre 2026 : le calque de minuit a disparu en version 160 ; l'erreur 283 éprouve son retour.
     echo "ÉPREUVE 71 RETIRÉE : le calque de minuit a disparu en version 160 ; l'erreur 283 éprouve son retour."; exit 0 ;;
  72) # La semaine commence le dimanche.
     perl -0pi -e 's/  const decal = \(d\.getDay\(\) \+ 6\) % 7;/  const decal = d.getDay();/' src/comparaison.js
     ATTENDU="la semaine va du lundi au dimanche, un 29 février devient le 28" ;;
  73) # La pluie se juge à la moindre différence.
     perl -0pi -e 's/    : Math\.abs\(p1 - p2\) >= seuilPluie\(avecPluie\.length\)/    : Math.abs(p1 - p2) >= 0.5/' src/comparaison.js
     ATTENDU="le bilan de la comparaison dit l.écart de température, et la pluie au-delà de dix millimètres" ;;
  74) # La carte de la comparaison n'est plus branchée.
     # Sa garde est dans la section du climat : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/      brancherComparaison\(bloc\.querySelector\("#clComparer"\), bloc, g, c, date\);\n//' src/vues/climat.js
     ATTENDU="la feuille du climat compare les 7 derniers jours aux mêmes jours de l.an dernier, dans l.archive" ;;
  75) # Une semaine sans pluie notable nomme quand même un lieu arrosé.
     perl -0pi -e 's/: arrose\.mm < 1 \? `sec partout/: arrose.mm < 0 ? `sec partout/' src/comparaison.js
     ATTENDU="les lieux se demandent ensemble, et une semaine sans pluie notable se dit sèche partout" ;;
  76) # Tous les lieux reçoivent la charge du premier.
     # Sa garde est dans la section du climat : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/journeesDe\(tab\[k\]\?\.daily\)/journeesDe(tab[0]?.daily)/' src/comparaison.js
     ATTENDU="la feuille du climat compare les 7 derniers jours entre lieux suivis, en une requête à l.archive" ;;
  77) # Les périodes passées finissent aujourd'hui au lieu d'hier.
     perl -0pi -e 's/x\.setDate\(d\.getDate\(\) \+ \(passe \? -\(n - k\) : k \+ 1\)\);/x.setDate(d.getDate() + (passe ? -(n - 1 - k) : k + 1));/' src/comparaison.js
     ATTENDU="le passé finit hier, l.avenir commence demain, et le seuil de la pluie croît avec la durée" ;;
  78) # Le seuil de la pluie reste celui d'une semaine.
     perl -0pi -e 's/export const seuilPluie = n => Math\.round\(10 \* Math\.sqrt\(n \/ 7\)\);/export const seuilPluie = () => 10;/' src/comparaison.js
     ATTENDU="le passé finit hier, l.avenir commence demain, et le seuil de la pluie croît avec la durée" ;;
  79) # Le choix de la période n'est plus écouté.
     # Sa garde est dans la section du climat : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/    cmp\.querySelector\("\.cmp-p-temps"\)\.addEventListener\("change", e => \{ periodeTemps = e\.target\.value; montrer\(\); \}\);\n//' src/vues/climat.js
     ATTENDU="une période passée se lit dans l.archive jusqu.à hier, une période à venir dans la prévision dès demain" ;;
  80) # Les lieux du passé se lisent dans la prévision.
     # Sa garde est dans la section du climat : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/Comparaison\.lireLieux\(lieux, dates, Comparaison\.estPassee\(periodeLieux\)\)/Comparaison.lireLieux(lieux, dates, false)/' src/vues/climat.js
     ATTENDU="la feuille du climat compare les 7 derniers jours entre lieux suivis, en une requête à l.archive" ;;
  81) # Une station a son pied au-dessus de son sommet.
     perl -0pi -e 's/\["Megève", "FR", 45\.8544, 6\.6575, 820, 2371,/["Megève", "FR", 45.8544, 6.6575, 2371, 820,/' src/stations.js
     ATTENDU="la liste des stations couvre la France et ses voisins, le pied sous le sommet, rangées sous leur domaine" ;;
  84) # Les stations ne sont plus rangées sous les Trois Vallées.
     perl -0pi -e 's/, "Les Trois Vallées"\]/, null]/g' src/stations.js
     ATTENDU="la liste des stations couvre la France et ses voisins, le pied sous le sommet, rangées sous leur domaine" ;;
  82) # Une station à dix heures de route passe pour proche.
     perl -0pi -e 's/^export const MINUTES_MAX = 60;/export const MINUTES_MAX = 600;/m' src/trajets.js
     ATTENDU="les stations proches sont celles à une heure de route, en une requête à OSRM" ;;
  83) # Sans OSRM, plus aucune station.
     perl -0pi -e 's/  \} catch \{\n    return cands\.filter\(p => p\.vol <= KM_PAR_HEURE_ESTIMEE\)/  } catch {\n    return [];\n    return cands.filter(p => p.vol <= KM_PAR_HEURE_ESTIMEE)/' src/trajets.js
     ATTENDU="sans réponse d.OSRM, une estimation à vol d.oiseau prend le relais, marquée comme telle" ;;
  85) # Une chute ordinaire passe pour notable.
     perl -0pi -e 's/if \(\(trois >= 20 \|\| jourMax >= 10\)/if ((trois >= 2 || jourMax >= 1)/' src/neige.js
     ATTENDU="une chute notable se dit à la station où il en tombera le plus, un temps calme se tait" ;;
  86) # La porte de la neige paraît toute l'année.
     perl -0pi -e 's/  if \(m >= 11 \|\| m <= 4\) return true;/  return true;/' src/neige.js
     ATTENDU="la saison de la neige va de novembre à avril, et au-delà tant que la neige tient" ;;
  87) # La porte large disparaît de l'accueil.
     perl -0pi -e 's/      \+ \(saisonNeige \? `<button type="button" class="carte rangee porte porte-large"/      + (false \&\& saisonNeige ? `<button type="button" class="carte rangee porte porte-large"/' src/app.js
     ATTENDU="en saison, une porte large mène à la neige, au-dessus de la grille, et une chute notable se dit en tête" ;;
  88) # La neige fraîche ne compte plus que les dernières 24 heures.
     perl -0pi -e 's/h\.snowfall\.slice\(Math\.max\(0, k - 71\), k \+ 1\)/h.snowfall.slice(Math.max(0, k - 23), k + 1)/' src/neige.js
     ATTENDU="la neige d.un point se résume : au sol, fraîche sur 24 et 72 heures, chutes à venir, isotherme, rafales" ;;
  89) # Les noms des plages reviennent en capitales.
     perl -0pi -e 's/\["Côte des Basques", "FR"/["COTE DES BASQUES", "FR"/' src/plages.js
     ATTENDU="la liste des plages couvre la France et ses côtes voisines, chaque plage française située, les noms lisibles" ;;
  90) # Une plage à dix heures de route passe pour proche.
     perl -0pi -e 's/^export const MINUTES_MAX = 60;/export const MINUTES_MAX = 600;/m' src/trajets.js
     ATTENDU="les plages proches sont celles à une heure de route, en une requête à OSRM" ;;
  91) # Les durées d'OSRM se décalent d'une destination.
     perl -0pi -e 's/\(durees\[k \+ 1\] == null \? null : Math\.round\(durees\[k \+ 1\] \/ 60\)\)/(durees[k] == null ? null : Math.round(durees[k] \/ 60))/' src/trajets.js
     ATTENDU="les plages proches sont celles à une heure de route, en une requête à OSRM" ;;
  92) # L'extrême de la marée reste calé sur l'heure.
     perl -0pi -e 's/    const dx = courbe \? \(a - c\) \/ \(2 \* courbe\) : 0;/    const dx = 0;/' src/plage.js
     ATTENDU="les marées se situent entre deux heures, pleines et basses mers avec leur hauteur" ;;
  93) # La porte de la plage paraît toute l'année.
     perl -0pi -e 's/  if \(m >= 6 && m <= 9\) return true;/  return true;/' src/plage.js
     ATTENDU="la saison de la plage va de juin à septembre, et au-delà tant que l.eau dépasse 20°" ;;
  94) # Le classement se lit de travers.
     perl -0pi -e 's/const QUALITES = \{ 0: "non classée", 1: "excellente", 2: "bonne"/const QUALITES = { 0: "non classée", 1: "bonne", 2: "excellente"/' src/plage.js
     ATTENDU="la feuille de la plage dit les marées, le marnage, la qualité de l.eau classée et mène à la fiche du ministère" ;;
  95) # La porte de la plage disparaît de l'accueil.
     perl -0pi -e 's/      \+ \(saisonPlage \? `<button type="button" class="carte rangee porte porte-large" data-feuille="plage">`/      + (false \&\& saisonPlage ? `<button type="button" class="carte rangee porte porte-large" data-feuille="plage">`/' src/app.js
     ATTENDU="en saison, une porte large mène à la plage, avec l.eau et les vagues" ;;
  96) # Des vagues de plus d'un mètre et demi ne gênent plus la baignade.
     perl -0pi -e 's/export const SEUILS_BAIN = \{ air: 20, eau: 16, vagues: 1\.5,/export const SEUILS_BAIN = { air: 20, eau: 16, vagues: 15,/' src/plage.js
     ATTENDU="un créneau de baignade est la plus longue suite d.heures favorables, ou dit ce qui l.empêche" ;;
  97) # Le vent perd sa préposition.
     perl -0pi -e 's/  const dit = \/\^\(est\|ouest\)\$\/\.test\(c\) \? `de l.\$\{c\}` : `du \$\{c\}`;/  const dit = c;/' src/plage.js
     ATTENDU="le vent de la plage se dit par sa direction" ;;
  98) # La crise ne se range plus.
     perl -0pi -e 's/export const NIVEAUX = \["vigilance", "alerte", "alerte_renforcee", "crise"\];/export const NIVEAUX = ["vigilance", "alerte", "alerte_renforcee"];/' src/vigieau.js
     ATTENDU="les restrictions d.eau se rangent de la vigilance à la crise" ;;
  99) # La couche des restrictions d'eau n'est plus tracée.
     # Sa garde est dans la section des nappes de la carte : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/const COUCHES = \[coucheEau, coucheVigiFond,/const COUCHES = [coucheVigiFond,/' src/vues/carte-couches.js
     ATTENDU="la nappe des restrictions d.eau teinte les départements en restriction, et eux seuls" ;;
  100) # Une nappe au plus haut se dit très basse.
     perl -0pi -e 's/\[0\.9, "haute"\], \[1\.01, "très haute"\]\]/[0.9, "haute"], [1.01, "très basse"]]/' src/eau.js
     ATTENDU="l.état d.une nappe se lit par la part des années plus basses, dix années au moins" ;;
  101) # Un piézomètre qui ne mesure plus peut être retenu.
     perl -0pi -e 's/ && \(s\.date_fin_mesure \|\| ""\) >= iso\(recent\)//' src/eau.js
     ATTENDU="le piézomètre retenu mesure depuis quinze ans et a une mesure récente, le plus proche" ;;
  102) # La tuile de l'eau disparaît.
     perl -0pi -e 's/      \.\.\.\(Eau\.tuileEau\(ez\) \?/      ...(false \&\& Eau.tuileEau(ez) ?/' src/app.js
     ATTENDU="la tuile de l.eau dit la restriction et la nappe, et une alerte se dit parmi les conseils" ;;
  103) # Une restriction en alerte ne se dit plus parmi les conseils.
     perl -0pi -e 's/if \(rEau && rEau\.rang >= 2\)/if (rEau \&\& rEau.rang >= 5)/' src/app.js
     ATTENDU="la tuile de l.eau dit la restriction et la nappe, et une alerte se dit parmi les conseils" ;;
  104) # La station la plus proche est retenue même sans débit.
     perl -0pi -e 's/    if \(!Q\.length && !repli\) \{/    if (false) {/; s/    if \(!Q\.length\) continue;\n//' src/eau.js
     ATTENDU="la rivière retenue mesure le débit, et la feuille dit sa hauteur, sa tendance et sa situation" ;;
  105) # Un débit au plus bas se dit normal.
     perl -0pi -e 's/\[\[0\.1, "très bas"\], \[0\.2, "bas"\]/[[0.1, "normal"], [0.2, "bas"]/' src/eau.js
     ATTENDU="la situation d.un débit se lit par la part des années plus basses, et la tendance de la hauteur à deux centimètres près" ;;
  106) # L'étiage compte toutes les campagnes, pas seulement la dernière.
     perl -0pi -e 's/  const campagne = l\.filter\(o => o\.date_observation === date\);/  const campagne = l;/' src/eau.js
     ATTENDU="l.étiage se résume par la dernière campagne, chaque point à sa dernière observation" ;;
  107) # La température de l'eau ne se dit plus.
     perl -0pi -e 's/    \+ \(t \? `<p class="pl-lieu">Eau de la rivière/    + (false \&\& t ? `<p class="pl-lieu">Eau de la rivière/' src/vues/loisirs.js
     ATTENDU="la feuille de l.eau dit l.étiage de la dernière campagne et la température récente de la rivière" ;;
  108) # Le plafond nuageux se pose en tuiles étroites qui ne se raccordent pas.
     # Sa vérification est dans la section du suivi de la position : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/    const larg = Math\.round\(haut \* \(pf\.width \/ pf\.height\)\);/    const larg = Math.round(haut * (pf.width \/ pf.height) \/ 4);/; s/bx\.drawImage\(pf, larg \* i, 0, larg \+ 1, haut\);/bx.drawImage(pf, 0, 0, pf.width \/ 2, pf.height, larg * i, 0, larg + 1, haut);/' src/temps.js
     ATTENDU="la couche se répète sans couture verticale" ;;
  109) # Il faudrait cinquante millimètres attendus pour renoncer à arroser.
     perl -0pi -e 's/  if \(sol\.pluie3 >= 5\) return/  if (sol.pluie3 >= 50) return/' src/eau.js
     ATTENDU="l.humidité du sol se classe, et le conseil d.arrosage suit la pluie attendue, la sécheresse et la restriction" ;;
  110) # Le conseil d'arrosage ne se dit plus dans la feuille.
     perl -0pi -e 's/    \+ `<p class="pl-lieu">\$\{esc\(Eau\.conseilArrosage\(s, r\)\)\}<\/p>`;/    + "";/' src/vues/loisirs.js
     ATTENDU="la feuille de l.eau dit l.humidité du sol, la semaine écoulée, la pluie attendue et le conseil d.arrosage" ;;
  111) # Les étiquettes des prévisions ne s'effacent plus quand elles se chevauchent.
     # Sa vérification est dans la section des nappes de la carte : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/      el\.hidden = dehors \|\| serre;/      el.hidden = dehors;/' src/vues/carte-etiquettes.js
     ATTENDU="les prévisions des villes se posent sur la carte sans se chevaucher, au moment en cours" ;;
  112) # L'après-midi prend 15 h au lieu du maximum.
     perl -0pi -e 's/  const valeur = moment === "apres" \? Math\.max\(\.\.\.temps\) : h\.temperature_2m\[kr\];/  const valeur = h.temperature_2m[kr];/' src/villes.js
     ATTENDU="le temps d.une ville se lit pour chaque moment : 9 h, le maximum de l.après-midi, 21 h, le lendemain" ;;
  113) # Les plages de la carte ne s'espacent plus.
     perl -0pi -e 's/if \(out\.every\(q => distanceKm\(p\.lat, p\.lon, q\.lat, q\.lon\) >= ecart\)\) out\.push\(p\);/out.push(p);/' src/plage.js
     ATTENDU="les plages de la carte s.espacent de soixante kilomètres, les grands domaines de vingt-cinq, les plus grands d.abord" ;;
  114) # Les domaines sans neige portent une étiquette à 0 cm.
     # Sa vérification est dans la section des nappes de la carte : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/neigeLue\.filter\(s => s\.sol > 0\)\.map/neigeLue.map/' src/vues/carte-etiquettes.js
     ATTENDU="la mer et la neige se posent sur la carte avant les prévisions, sans chevauchement, sources citées" ;;
  115) # Les prévisions passent avant la mer et la neige.
     # Sa vérification est dans la section des nappes de la carte : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/zonePrev\.innerHTML = neiges \+ mers \+ rivs \+ previs;/zonePrev.innerHTML = previs + neiges + mers + rivs;/' src/vues/carte-etiquettes.js
     ATTENDU="la mer et la neige se posent sur la carte avant les prévisions, sans chevauchement, sources citées" ;;
  116) # Les cours d'eau se lisent sur la France entière.
     # Sa vérification est dans la section des nappes de la carte : lancer avec JUSQUA_EPREUVE.
     perl -0pi -e 's/const ZOOM_RIVIERES = 7\.5;/const ZOOM_RIVIERES = 0;/' src/vues/carte-etiquettes.js
     ATTENDU="les cours d.eau ne se lisent qu.en zoomant, et chaque station dit sa hauteur et sa tendance" ;;
  117) # L'écart d'une station se lit à l'envers.
     perl -0pi -e 's/    ecart: e\.recent\.resultat_obs - e\.ancien\.resultat_obs \}\)\);/    ecart: e.ancien.resultat_obs - e.recent.resultat_obs }));/' src/eau.js
     ATTENDU="les cours d.eau d.un cadre se regroupent par station, la hauteur la plus récente et l.écart sur six heures" ;;
  118) # L'ouverture en attente ne regarde plus si la feuille a été refermée.
     perl -0pi -e 's/      if \(vueCourante === null\) return;\n      \$\("voile"\)\.classList\.add/      \$("voile").classList.add/' src/app.js
     ATTENDU="une feuille refermée avant sa première image reste fermée, et rouverte pendant sa fermeture reste ouverte" ;;
  119) # L'ouverture se juge de nouveau sur l'attribut hidden.
     perl -0pi -e 's/  if \(!dejaOuverte\) \{/  if (\$("feuille").hidden) {/' src/app.js
     ATTENDU="une feuille refermée avant sa première image reste fermée, et rouverte pendant sa fermeture reste ouverte" ;;
  120) # La carte des réglages propose de nouveau l'écriture de la page.
     perl -0pi -e 's/(      \/\* Le choix entre ruban et liste pour)/      + `<div class="carte"><div class="carte-tete"><h3>Heure par heure<\/h3><\/div><\/div>`\n$1/' src/vues/feuilles.js
     ATTENDU="les réglages ne proposent plus de choisir l.écriture de « Heure par heure »";;
  121) # Toute tuile qui ouvre une feuille annonce de nouveau l'air qu'on respire.
     perl -0pi -e 's/\$\{esc\(e\)\}, \$\{TUILE_VERS\[feuille\]\}">/\$\{esc(e)\}, voir l\x27air qu\x27on respire">/' src/app.js
     ATTENDU="une tuile qui ouvre une feuille dit au lecteur d.écran celle qu.elle ouvre" ;;
  122) # L'application interroge un hôte qu'aucune route d'essai ne sert.
     perl -0pi -e 's/\z/\nfetch("https:\/\/exemple.invalid\/fuite").catch(() => {});\n/' src/app.js
     ATTENDU="aucune requête ne sort vers le vrai réseau" ;;
  123) # Les réponses d'Open-Meteo ne sont plus recalées sur l'heure de Paris.
     perl -0pi -e 's/if \(r\.ok\) return recaler\(await r\.json\(\)\);/if (r.ok) return await r.json();/' src/previsions.js
     ATTENDU="une prévision lue en heure d.été se lit à l.heure de Paris après le passage à l.heure d.hiver" ;;
  124) # Les quatre moments exigent de nouveau six heures par tranche.
     perl -0pi -e 's/if \(lots\.some\(\(l, q\) => l\.length !== attendues\[q\]\)\) return null;/if (lots.some(l => l.length !== 6)) return null;/' src/previsions.js
     ATTENDU="le jour du passage à l.heure d.été porte vingt-trois heures et ouvre ses quatre moments" ;;
  125) # L'heure en double du passage à l'heure d'hiver n'est plus retirée.
     perl -0pi -e 's/if \(!vus\.has\(t\)\) \{ vus\.add\(t\); garder\.push\(i\); \}/garder.push(i);/' src/horloge.js
     ATTENDU="une prévision lue en heure d.été se lit à l.heure de Paris après le passage à l.heure d.hiver" ;;
  126) # Hors connexion, la prévision gardée n'est plus servie.
     perl -0pi -e 's/if \(gardee\) \{ charge = gardee\.d; heureCharge = gardee\.h; return charge; \}/if (false) { }/' src/previsions.js
     ATTENDU="hors connexion, la dernière prévision gardée pour le lieu reste servie" ;;
  127) # Le retour dans l'application ne relit plus rien après un échec.
     perl -0pi -e 's/if \(!enEchec && \(heureCharge === null \|\| heureCharge === heureCle\(\)\)\) return;/if (heureCharge === null || heureCharge === heureCle()) return;/' src/previsions.js
     ATTENDU="après un premier chargement manqué, le retour dans l.application relit la prévision" ;;
  128) # Une réponse tardive remplace de nouveau la prévision.
     perl -0pi -e 's/    if \(moi !== demande\) return null;\n    \/\* La reprise/    \/* La reprise/' src/previsions.js
     ATTENDU="une réponse lente de la commune précédente n.écrase pas la prévision de la suivante" ;;
  129) # La prévision de la commune précédente n'est plus oubliée.
     perl -0pi -e 's/if \(lieuCharge !== lieu\) \{ charge = null; lieuCharge = lieu; \}/if (lieuCharge !== lieu) { lieuCharge = lieu; }/' src/previsions.js
     ATTENDU="une commune demandée oublie aussitôt la prévision de la précédente" ;;
  130) # L'air accepte de nouveau une réponse tardive.
     perl -0pi -e 's/  if \(cleChargee !== cle\) return null;\n  charge = d;/  charge = d;/' src/air.js
     ATTENDU="l.air, l.ensemble et les scénarios d.une commune précédente ne reparaissent pas sous la suivante" ;;
  131) # L'ensemble accepte de nouveau une réponse tardive.
     perl -0pi -e 's/  if \(cleChargee !== cle\) return null;\n  charge = d;/  charge = d;/' src/ensemble.js
     ATTENDU="l.air, l.ensemble et les scénarios d.une commune précédente ne reparaissent pas sous la suivante" ;;
  132) # Les scénarios acceptent de nouveau une réponse tardive.
     perl -0pi -e 's/  if \(cleChargee !== cle\) return null;\n  if \(!icon && !ecmwf\)/  if (!icon && !ecmwf)/' src/scenarios.js
     ATTENDU="l.air, l.ensemble et les scénarios d.une commune précédente ne reparaissent pas sous la suivante" ;;
  133) # Une panne de VigiEau se lit de nouveau comme une liste vide.
     perl -0pi -e 's/\.then\(r => \(r\.ok \? r\.json\(\) : null\)\)/.then(r => (r.ok ? r.json() : []))/' src/eau.js
     ATTENDU="une panne de VigiEau ne se lit pas comme une absence de restriction" ;;
  134) # Les mêmes dates réécrivent de nouveau l'année de chaque date.
     perl -0pi -e 's/const an = a \+ ecart;/const an = annee;/' src/comparaison.js
     ATTENDU="une période qui chevauche le 1er janvier garde ses deux années dans une autre année" ;;
  135) # Une installation incomplète active de nouveau la version.
     perl -0pi -e 's/(cache: "reload" \}\)\)\)\)\n      \.then\(\(\) => self\.skipWaiting\(\)\)),/$1\n      .catch(() => self.skipWaiting()),/' sw.js
     ATTENDU="une installation incomplète ne remplace pas la version en place" ;;
  136) # Le ciel des étoiles quitte la copie hors ligne.
     perl -0pi -e 's/  "\.\/donnees\/ciel\.json",\n//' sw.js
     ATTENDU="la copie hors ligne garde le ciel des étoiles et les icônes" ;;
  137) # Toute requête reçoit de nouveau la page en secours.
     perl -0pi -e 's/if \(navigation\) \{\n      const page/if (true) {\n      const page/' sw.js
     ATTENDU="hors connexion, l.application se recharge et seule une navigation reçoit la page en secours" ;;
  138) # Une adresse à paramètres entre de nouveau dans la copie.
     perl -0pi -e 's/if \(r\.ok && !r\.redirected && !u\.search\) \{/if (r.ok \&\& !r.redirected) {/' sw.js
     ATTENDU="une adresse à paramètres n.entre pas dans la copie hors ligne" ;;
  139) # La position publique garde de nouveau le dix-millième de degré.
     perl -0pi -e 's/export const envoi = v => Math\.round\(v \* 100\) \/ 100;/export const envoi = v => Math.round(v * 10000) \/ 10000;/' src/reglages.js
     ATTENDU="les services ne reçoivent que la position arrondie" ;;
  140) # Le service d'adresses reçoit de nouveau le relevé précis.
     perl -0pi -e 's/const lat = Math\.round\(latBrute \* 1000\) \/ 1000, lon = Math\.round\(lonBrute \* 1000\) \/ 1000;/const lat = latBrute, lon = lonBrute;/' src/reglages.js
     ATTENDU="les services ne reçoivent que la position arrondie" ;;
  141) # Les réglages prétendent de nouveau qu'aucune donnée n'est envoyée.
     perl -0pi -e 's/Aucun compte, aucune base de données\. Pour lire/Aucun compte, aucune base de données, aucune donnée envoyée. Pour lire/' src/vues/feuilles.js
     ATTENDU="les réglages disent quels services reçoivent le lieu affiché" ;;
  142) # Les caches par lieu ne sont plus plafonnés.
     perl -0pi -e 's/\.sort\(\(a, b\) => b\[1\]\.t - a\[1\]\.t\)\.slice\(0, ENTREES_MAX\);/.sort((a, b) => b[1].t - a[1].t);/' src/horloge.js
     ATTENDU="les caches par lieu oublient les entrées périmées et n.en gardent que vingt" ;;
  143) # Les caches par lieu gardent de nouveau les entrées périmées.
     perl -0pi -e 's/maintenant - e\.t < garde\)/true)/' src/horloge.js
     ATTENDU="les caches par lieu oublient les entrées périmées et n.en gardent que vingt" ;;
  144) # Le bouton d'effacement n'efface plus rien.
     perl -0pi -e 's/if \(k\.startsWith\("mameteo\."\)\) localStorage\.removeItem\(k\);/if (false) { }/' src/vues/feuilles.js
     ATTENDU="le bouton d.effacement retire les données de l.application, et elles seules" ;;
  145) # Un lien venu d'un service entre de nouveau quel que soit son protocole.
     perl -0pi -e 's/return x\.protocol === "https:" \? x\.href : null;/return x.href;/' src/eau.js
     ATTENDU="un lien venu d.un service n.entre dans la page qu.en https" ;;
  146) # La température de l'accueil se lit de nouveau sans sa valeur.
     perl -0pi -e 's/aria-label="\$\{Math\.round\(t\)\} degrés, voir heure par heure"/aria-label="Température, voir les vingt-quatre heures"/' src/app.js
     ATTENDU="la température et le ciel de l.accueil se lisent avec leur valeur" ;;
  147) # La vigilance ne nomme plus ses phénomènes.
     perl -0pi -e 's/\.\.\.\(enCours \? v\.alertes : v\.annonces\)\n      \.map\(a => `\$\{a\.nom\}/...[]\n      .map(a => `\${a.nom}/' src/app.js
     ATTENDU="la vigilance nomme ses phénomènes aux lecteurs d.écran" ;;
  148) # Les heures de la bande reprennent le rôle d'élément de liste.
     perl -0pi -e 's/\+ `data-temps data-heure=/+ `role="listitem" data-temps data-heure=/' src/bande.js
     ATTENDU="les heures de la bande restent des boutons et disent leur ciel";;
  149) # Les heures de la bande ne disent plus leur ciel.
     perl -0pi -e 's/, \$\{tempsDe\(s\.code\[k\]\)\[1\]\.toLowerCase\(\)\}, \$\{t\} degrés/, \${t} degrés/' src/bande.js
     ATTENDU="les heures de la bande restent des boutons et disent leur ciel" ;;
  150) # La colonne du ciel perd son texte lu.
     perl -0pi -e 's/  \+ `<span class="titre-lu">\$\{esc\(tempsDe\(s\.code\[k\]\)\[1\]\)\}<\/span><\/span>`;/  + `<\/span>`;/' src/ecritures.js
     ATTENDU="la colonne du ciel se lit dans la liste des heures";;
  151) # Les journées d'À venir ne nomment plus leurs bornes.
     perl -0pi -e 's/<span class="titre-lu">minimum<\/span>//' src/vues/avenir.js
     ATTENDU="chaque journée d.À venir dit son ciel et nomme ses bornes" ;;
  152) # Le texte tertiaire reprend son gris clair.
     perl -0pi -e 's/--etiquette-3:#646F7A;/--etiquette-3:#8B97A2;/' styles.css
     ATTENDU="le texte tertiaire et le bleu de la pluie atteignent 4,5 de contraste dans les deux thèmes" ;;
  153) # Le bleu de la pluie écrit en texte reprend le bleu des icônes.
     perl -0pi -e 's/--pluie-texte:#2C6BA6;/--pluie-texte:#3B82C4;/' styles.css
     ATTENDU="le texte tertiaire et le bleu de la pluie atteignent 4,5 de contraste dans les deux thèmes" ;;
  154) # Les puces de la comparaison perdent leur zone de toucher.
     perl -0pi -e 's/\n\.cmp-puce::after,\.ca-moments button::after\{/\n.ca-moments button::after{/' styles.css
     ATTENDU="les petites commandes offrent 44 points au doigt" ;;
  155) # Le manifeste décrit de nouveau la table de la semaine.
     perl -0pi -e 's/"description": "Prévision heure par heure et à seize jours/"description": "Prévision horaire, table de la semaine/' manifest.webmanifest
     ATTENDU="la page et le manifeste se décrivent avec les noms d.écrans actuels" ;;
  156) # Une source secondaire redessine de nouveau tout l'écran sans attendre.
     perl -0pi -e 's/if \(mien !== generation \|\| !d\) return;\n  rafraichir\(\);/if (mien !== generation || !d) return;\n  rendre();\n  if (vueCourante) rendreFeuille();/' src/app.js
     ATTENDU="les sources secondaires passent par le rendu regroupé" ;;
  157) # L'écouteur précédent de la carte n'est plus retiré.
     perl -0pi -e 's/  if \(avant\) window\.removeEventListener\("resize", avant\);\n//' src/vues/communs.js
     ATTENDU="la carte redessinée ne multiplie pas ses écouteurs" ;;
  158) # La carte reprend la densité entière de l'écran.
     perl -0pi -e 's/const dpr = Math\.min\(2, window\.devicePixelRatio \|\| 1\);/const dpr = window.devicePixelRatio || 1;/' src/carte.js
     ATTENDU="toute toile plafonne sa densité à 2" ;;
  159) # La grille de la carte n'est plus relue sur l'appareil.
     perl -0pi -e 's/  if \(!garde\) garde = lireGarde\(CACHE\);\n//' src/nappe.js
     ATTENDU="la grille de la carte se garde sur l.appareil après un relancement" ;;
  160) # Le ciel animé continue hors de l'écran.
     perl -0pi -e 's/if \(horsEcran\) arreter\(\); else relancer\(\);/relancer();/' src/temps.js
     ATTENDU="le ciel animé s.arrête hors de l.écran et reprend à son retour" ;;
  161) # Un retour au premier plan relance une boucle même si une tourne déjà.
     perl -0pi -e 's/ \|\| horsEcran \|\| boucle !== null\) return;/ || horsEcran) return;/' src/temps.js
     ATTENDU="un retour au premier plan ne lance pas de seconde boucle d.animation" ;;
  162) # La série de secours s'écrit de nouveau entière sur l'appareil.
     perl -0pi -e 's/  if \(!b\) return c;\n  return \{ \.\.\.c, horaireSecours/  return c;\n  return { ...c, horaireSecours/' src/previsions.js
     ATTENDU="la série de secours ne garde sur l.appareil que les colonnes relues" ;;
  163) # Un bulletin de vigilance n'est plus relu sur l'appareil.
     perl -0pi -e 's/const garde = gardes\.get\(cle\) \|\| lireGardee\(CACHE, cle, 2 \* 86400 \* 1000\);/const garde = gardes.get(cle);/' src/vigilance.js
     ATTENDU="un bulletin de vigilance lu n.est pas relu après un relancement" ;;
  164) # La neige lue n'est plus relue sur l'appareil.
     perl -0pi -e 's/  if \(gardee\) return gardee\.res;\n//' src/neige.js
     ATTENDU="la neige lue se garde pour l.heure" ;;
  165) # La commune d'une plage n'est plus relue sur l'appareil.
     perl -0pi -e 's/  if \(gardee\) return gardee\.nom;\n//' src/plage.js
     ATTENDU="la commune d.une plage se garde sur l.appareil" ;;
  166) # Les plages lues ne sont plus relues sur l'appareil.
     perl -0pi -e 's/  if \(gardee\) \{ etat = \{ cle, proches, resumes: gardee\.resumes, heure \}; return etat; \}\n//' src/plage.js
     ATTENDU="les plages lues se gardent pour l.heure" ;;
  167) # L'état de l'eau n'est plus relu sur l'appareil.
     perl -0pi -e 's/  if \(gardee\?\.e\?\.restriction\) \{ etat = gardee\.e; return etat; \}\n//' src/eau.js
     ATTENDU="l.état de l.eau se garde une heure une fois ses lectures arrivées" ;;
  168) # La liste des plages se charge de nouveau au lancement.
     perl -0pi -e 's/(import \{ recaler, lireGardee, ecrireGardee, chercher, distanceKm \} from "\.\/horloge\.js";)/$1\nimport { PLAGES as LISTE_STATIQUE } from ".\/plages.js";/' src/plage.js
     ATTENDU="l.accueil s.affiche sans les listes des plages et des stations" ;;
  169) # La liste des stations se charge de nouveau au lancement.
     perl -0pi -e 's/(import \{ recaler, lireGardee, ecrireGardee, chercher, distanceKm \} from "\.\/horloge\.js";)/$1\nimport { STATIONS as LISTE_STATIQUE } from ".\/stations.js";/' src/neige.js
     ATTENDU="l.accueil s.affiche sans les listes des plages et des stations" ;;
  170) # Une requête n'a de nouveau aucun délai.
     perl -0pi -e 's/  setTimeout\(\(\) => arret\.abort\(\), delai\);\n//' src/horloge.js
     ATTENDU="une prévision qui ne répond pas rend la main en moins de vingt-cinq secondes" ;;
  171) # Un refus du quota se réessaie de nouveau sans attendre.
     perl -0pi -e 's/      if \(k < essais\) await attendre\([^\n]*\n//' src/previsions.js
     ATTENDU="un refus du quota attend avant le second essai, et une erreur 404 ne se réessaie pas" ;;
  172) # Une erreur 404 se réessaie de nouveau.
     perl -0pi -e 's/      if \(r\.status !== 429 && r\.status < 500\) return null;\n//' src/previsions.js
     ATTENDU="un refus du quota attend avant le second essai, et une erreur 404 ne se réessaie pas" ;;
  173) # Le département se déduit de nouveau du seul code postal.
     perl -0pi -e 's/  return \/\^\(\\d\{2,3\}\|2A\|2B\)\$\/\.test\(c\) \? c : null;/  return null;/' src/reglages.js
     ATTENDU="le département d.une commune vient du service d.adresses, le code postal n.étant qu.un secours" ;;
  174) # La barre de tête nomme de nouveau le département du code postal.
     perl -0pi -e 's/Vig\.nomDe\(Reglages\.departementDu\(g\)\)/Vig.nomDe(Reglages.departementDu({ codePostal: g.codePostal }))/' src/app.js
     ATTENDU="la barre de tête nomme le département de la commune, non celui de son code postal" ;;
  175) # L'heure se cherche de nouveau à l'heure de l'appareil.
     perl -0pi -e 's/export const cleHeure = \(d = new Date\(\)\) => `\$\{cleJour\(d\)\}T\$\{HEURE_PARIS\.format\(d\)\}:00`;/export const cleHeure = (d = new Date()) => `\${cleJour(d)}T\${String(d.getHours()).padStart(2, "0")}:00`;/' src/horloge.js
     ATTENDU="un téléphone réglé sur un autre fuseau lit l.heure et la journée de Paris" ;;
  176) # Le jour se cherche de nouveau sur le calendrier de l'appareil.
     perl -0pi -e 's/export const cleJour = d => JOUR_PARIS\.format\(d\);/export const cleJour = d => cleJourLocal(d);/' src/horloge.js
     ATTENDU="un téléphone réglé sur un autre fuseau lit l.heure et la journée de Paris" ;;
  177) # Une heure des données se lit de nouveau comme une heure de l'appareil.
     perl -0pi -e 's/  let x = mur - 3600 \* 1000;\n  for \(let k = 0; k < 3; k\+\+\) \{/  let x = mur - 3600 * 1000;\n  return Date.parse(`\${t}:00`);\n  for (let k = 0; k < 3; k++) {/' src/horloge.js
     ATTENDU="une heure des données se lit comme un instant de Paris, en été comme en hiver" ;;
  178) # L'application importe de nouveau la carte dès le lancement.
     perl -0pi -e 's/(import \{ vueTemps \} from "\.\/vues\/heures\.js";)/$1\nimport { vueCarte as CARTE_STATIQUE } from ".\/vues\/carte.js";/' src/app.js
     ATTENDU="l.accueil s.affiche sans les fichiers de la carte et du ciel" ;;
  179) # Un onglet qui n'a pas pu se charger ne le dit plus.
     perl -0pi -e 's/const manque = differesManques\.has\(nom\);/const manque = false;/' src/app.js
     ATTENDU="un onglet qui n.a pas pu se charger le dit, et s.ouvre après le rechargement proposé" ;;
  180) # Le message d'un onglet manqué ne propose plus de recharger.
     perl -0pi -e 's/\n        \+ `<button type="button" class="bouton-plein" data-action="recharger">Recharger l.application<\/button><\/div>`/\n        + `<\/div>`/' src/app.js
     ATTENDU="un onglet qui n.a pas pu se charger le dit, et s.ouvre après le rechargement proposé" ;;
  181) # Le vent n'est plus reposé une fois la vue cadrée.
     perl -0pi -e 's/        if \(E\.mesures\) E\.poserVent\(\);\n//' src/vues/carte.js
     ATTENDU="le mouvement réduit fige les particules sans les effacer" ;;
  182) # La neige reprend sa propre requête de route.
     perl -0pi -e 's/(const CACHE = "mameteo\.neige\.proches\.v1";\n)/$1const OSRM = "https:\/\/router.project-osrm.org\/table\/v1\/driving\/";\n/' src/neige.js
     ATTENDU="seul le module des trajets interroge OSRM" ;;
  183) # Le vent de mer et le vent de terre s'échangent.
     perl -0pi -e 's/return ecart <= 60 \? "mer" : ecart >= 120 \? "terre" : "rivage";/return ecart <= 60 ? "terre" : ecart >= 120 ? "mer" : "rivage";/' src/plage.js
     ATTENDU="le vent de la plage se rapporte au rivage : de mer, de terre ou le long du rivage" ;;
  184) # La feuille ne lit plus la direction de la mer de la liste.
     perl -0pi -e 's/fiche: p\[7\] \?\? null, versMer: p\[8\] \?\? null \}\);/fiche: p[7] ?? null });/' src/plage.js
     ATTENDU="la direction de la mer des plages connues est la bonne, Hendaye n.en a pas, et la plage lue la garde" ;;
  185) # Biarritz se lit tournée vers la terre.
     perl -0pi -e 's/("Grande Plage Nord \(Palais\)", "FR", 43\.4877, -1\.558, null, "64", 1, "001127:064", )305\]/${1}125]/' src/plages.js
     ATTENDU="la direction de la mer des plages connues est la bonne, Hendaye n.en a pas, et la plage lue la garde" ;;
  186) # Une journée sans pluie connue compte de nouveau sèche dans le bilan.
     perl -0pi -e 's/\.filter\(\(\[a, b\]\) => b && Number\.isFinite\(a\.mm\) && Number\.isFinite\(b\.mm\)\);/.filter(([a, b]) => b).map(([a, b]) => [{ ...a, mm: a.mm || 0 }, { ...b, mm: b.mm || 0 }]);/' src/comparaison.js
     ATTENDU="une journée sans pluie connue sort des cumuls de la comparaison, et la phrase le dit" ;;
  187) # Entre lieux, une journée sans pluie connue compte de nouveau sèche.
     perl -0pi -e 's/\.filter\(k => series\.every\(s => Number\.isFinite\(s\.jours\[k\]\?\.mm\)\)\);/;/; s/communs\.reduce\(\(a, k\) => a \+ s\.jours\[k\]\.mm, 0\)/communs.reduce((a, k) => a + (s.jours[k].mm || 0), 0)/' src/comparaison.js
     ATTENDU="une journée sans pluie connue sort des cumuls de la comparaison, et la phrase le dit" ;;
  188) # Une borne absente redevient zéro dans À venir.
     perl -0pi -e 's/const fini = v => \(Number\.isFinite\(v\) \? v : null\);/const fini = v => Number(v);/' src/vues/avenir.js
     ATTENDU="une valeur absente de la source ne s.écrit pas zéro" ;;
  189) # Le maximum d'une colonne vide redevient zéro.
     perl -0pi -e 's/    const v = k\.map\(j => val\(c, j\)\)\.filter\(Number\.isFinite\);\n    return v\.length \? Math\.max\(\.\.\.v\) : null;/    return Math.max(0, ...k.map(j => val(c, j) || 0));/' src/previsions.js
     ATTENDU="une valeur absente de la source ne s.écrit pas zéro" ;;
  190) # La neige absente d'une station redevient zéro.
     perl -0pi -e 's/const connu = \(v, f\) => \(Number\.isFinite\(v\) \? f\(v\) : null\);/const connu = (v, f) => f(v ?? 0);/' src/neige.js
     ATTENDU="une valeur absente de la source ne s.écrit pas zéro" ;;
  191) # La lecture en cours de l'indice officiel n'est plus retenue.
     perl -0pi -e 's/  if \(enCours && cleEnCours === cle\) return enCours;\n//' src/atmo.js
     ATTENDU="rouvrir la feuille ne relance l.indice officiel ni pendant sa lecture ni après un échec" ;;
  192) # L'échec de l'indice officiel n'est plus retenu.
     perl -0pi -e 's/  if \(echec && echec\.cle === cle && Date\.now\(\) - echec\.t < REESSAI\) return Promise\.resolve\(null\);\n//' src/atmo.js
     ATTENDU="rouvrir la feuille ne relance l.indice officiel ni pendant sa lecture ni après un échec" ;;
  193) # Le ruban dessine de nouveau la pluie dès 0,05 mm.
     perl -0pi -e 's/        if \(s\.mm\[k\] < SEUIL_LAME\) continue;/        if (s.mm[k] < 0.05) continue;/' src/ruban.js
     ATTENDU="les seuils de la pluie s.écrivent une seule fois" ;;
  194) # La table écrit de nouveau son risque en dur.
     perl -0pi -e 's/\["Risque", s => \(s\.pb >= SEUIL_RISQUE \?/["Risque", s => (s.pb >= 5 ?/' src/ecritures.js
     ATTENDU="les seuils de la pluie s.écrivent une seule fois" ;;
  195) # Une estimation à vol d'oiseau se garde trente jours.
     perl -0pi -e 's/ && Date\.now\(\) - e\.t < GARDE_PROCHES && !e\.estime\) return e\.l;/ \&\& Date.now() - e.t < GARDE_PROCHES) return e.l;/' src/trajets.js
     ATTENDU="une estimation à vol d.oiseau ne se garde pas, une durée de route se garde" ;;
  196) # La barre d'onglets ignore de nouveau les marges latérales.
     perl -0pi -e 's/  padding:0 var\(--droite\) var\(--bas\) var\(--gauche\);/  padding:0 0 var(--bas) 0;/' styles.css
     ATTENDU="en paysage, rien ne passe sous les marges latérales de l.encoche" ;;
  197) # Le bouton de fermeture du ciel plein écran ignore la marge de droite.
     perl -0pi -e 's/\.ci-fermer\{position:absolute;top:calc\(env\(safe-area-inset-top,0px\) \+ 12px\);right:calc\(16px \+ var\(--droite\)\)\}/.ci-fermer{position:absolute;top:calc(env(safe-area-inset-top,0px) + 12px);right:16px}/' styles.css
     ATTENDU="en paysage, rien ne passe sous les marges latérales de l.encoche" ;;
  198) # Une erreur s'efface de nouveau au bout de quatre secondes.
     perl -0pi -e 's/  if \(erreur\) \{\n    gesteEtat = \(\) => majEtat\(""\);/  if (false) {\n    gesteEtat = () => majEtat("");/' src/app.js
     ATTENDU="un message d.état s.annonce à chaque fois, dans la feuille, et une erreur reste jusqu.au geste suivant" ;;
  199) # L'annonce n'est plus vidée avant d'être réécrite.
     perl -0pi -e 's/  r\.textContent = "";\n  requestAnimationFrame\(\(\) => \{ r\.textContent = t; \}\);/  r.textContent = t;/' src/app.js
     ATTENDU="un message d.état s.annonce à chaque fois, dans la feuille, et une erreur reste jusqu.au geste suivant" ;;
  200) # La feuille refaite perd de nouveau le focus.
     perl -0pi -e 's/  garderFocus\(corps, \(\) => \{ corps\.innerHTML = f\.corps; \}\);/  corps.innerHTML = f.corps;/' src/app.js
     ATTENDU="au clavier, la feuille prend le focus, le garde aux rendus et le rend à son bouton" ;;
  201) # La feuille fermée ne rend plus le focus à son bouton.
     perl -0pi -e 's/  \(retourFocus \|\| \$\("ecran"\)\)\.focus\(\{ preventScroll: true \}\);\n//' src/app.js
     ATTENDU="au clavier, la feuille prend le focus, le garde aux rendus et le rend à son bouton" ;;
  202) # La page sous la feuille n'est plus inerte.
     perl -0pi -e 's/    for \(const id of \["ecran", "nav", "onglets"\]\) \$\(id\)\.inert = true;\n//' src/app.js
     ATTENDU="au clavier, la feuille prend le focus, le garde aux rendus et le rend à son bouton" ;;
  203) # Le résumé de la carte ne suit plus les couches.
     perl -0pi -e 's/      \+ `<span>Contours IGN et Natural Earth<\/span>`;\n    E\.resumer\(\);/      + `<span>Contours IGN et Natural Earth<\/span>`;/' src/vues/carte-legende.js
     ATTENDU="la carte se lit par un résumé qui suit les couches, ses étiquettes en liste, et se déplace au clavier" ;;
  204) # Les flèches ne déplacent plus la carte.
     perl -0pi -e 's/        const d = \{ ArrowLeft: \[-1, 0\], ArrowRight: \[1, 0\], ArrowUp: \[0, -1\], ArrowDown: \[0, 1\] \}\[ev\.key\];/        const d = null;/' src/vues/carte.js
     ATTENDU="la carte se lit par un résumé qui suit les couches, ses étiquettes en liste, et se déplace au clavier" ;;
  205) # Le bouton Nord ne tourne plus le regard.
     perl -0pi -e 's/            else tourner\(\{ N: 0, E: 90, S: 180, O: 270 \}\[d\] - vue\.az, 0\);/            else tourner(0, 0);/' src/vues/etoiles.js
     ATTENDU="le ciel plein écran se lit et se tourne sans le doigt, les boutons paraissant au clavier" ;;
  206) # Les boutons d'orientation se montrent en permanence.
     perl -0pi -e 's/\.ci-dirs\{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset\(50%\)\}/.ci-dirs{position:absolute}/' styles.css
     ATTENDU="le ciel plein écran se lit et se tourne sans le doigt, les boutons paraissant au clavier" ;;
  207) # Les espaces insécables ne s'appliquent plus.
     perl -0pi -e 's/\nsurveiller\(\);\n/\n/' src/app.js
     ATTENDU="les espaces insécables tiennent les nombres à leur unité et les signes doubles à leur mot, hors des dessins" ;;
  208) # Les dessins reçoivent des espaces insécables.
     perl -0pi -e 's/const EXCLUS = "svg, script, style, textarea, input, code";/const EXCLUS = "script, style, textarea, input, code";/' src/typo.js
     ATTENDU="les espaces insécables tiennent les nombres à leur unité et les signes doubles à leur mot, hors des dessins" ;;
  209) # La politique oublie une source de la carte.
     perl -0pi -e 's/ https:\/\/view\.eumetsat\.int https:\/\/maps\.effis/ https:\/\/maps.effis/' index.html
     ATTENDU="aucun écran ne déclenche de refus de la politique de sécurité" ;;
  210) # La politique oublie un service appelé par le code.
     perl -0pi -e 's/ https:\/\/router\.project-osrm\.org//' index.html
     ATTENDU="la politique de sécurité autorise toute source que le code appelle, et seulement le site pour les scripts" ;;
  211) # La politique permet les scripts en ligne.
     perl -0pi -e "s/script-src 'self';/script-src 'self' 'unsafe-inline';/" index.html
     ATTENDU="la politique de sécurité autorise toute source que le code appelle, et seulement le site pour les scripts" ;;
  212) # Un service muet passe de nouveau pour un jour calme.
     perl -0pi -e 's/    muette = !repondu;/    muette = false;/' src/vigilance.js
     ATTENDU="un service de Météo-France muet se dit à l.accueil, dans les réglages et sur la carte, et la pluie dit son repli" ;;
  213) # La carte ne dit plus la vigilance indisponible.
     perl -0pi -e 's/      if \(E\.vigiMuette !== Vig\.paysMuet\) \{ E\.vigiMuette = Vig\.paysMuet; E\.mention\(\); \}\n//' src/vues/carte-couches.js
     ATTENDU="un service de Météo-France muet se dit à l.accueil, dans les réglages et sur la carte, et la pluie dit son repli" ;;
  214) # La pluie dans l'heure ne dit plus son repli.
     perl -0pi -e 's/    \+ \(l\.source === "repli" \?/    + (false ?/' src/app.js
     ATTENDU="un service de Météo-France muet se dit à l.accueil, dans les réglages et sur la carte, et la pluie dit son repli" ;;
  215) # Les sources s'affichent de nouveau en permanence.
     perl -0pi -e 's/<p class="ca-credit" id="caCredit" hidden>/<p class="ca-credit" id="caCredit">/' src/vues/carte-gabarit.js
     ATTENDU="la carte n.a plus de boutons de zoom, et ses sources s.ouvrent derrière un bouton" ;;
  216) # Le panneau revient en rangées à faire défiler de côté.
     perl -0pi -e 's/  display:grid;grid-template-columns:repeat\(auto-fill,minmax\(84px,1fr\)\);gap:2px;/  display:flex;gap:2px;overflow-x:auto;/; s/\.ca-ch\{\n  min-width:0;/.ca-ch{\n  flex:0 0 84px;/' styles.css
     ATTENDU="toutes les tuiles du panneau se voient d.un coup, sans nom coupé, et reçoivent leur appui" ;;
  217) # Le panneau redevient presque opaque.
     perl -0pi -e 's/  background:color-mix\(in srgb, var\(--surface\) 50%, transparent\);/  background:color-mix(in srgb, var(--surface) 72%, transparent);/' styles.css
     ATTENDU="le panneau laisse libre la colonne des commandes et son fond est à moitié transparent" ;;
  218) # La légende reprend trois lignes.
     perl -0pi -e 's/#caLegende\{\n  display:grid;grid-template-columns:auto 116px;/#caLegende{\n  display:block;grid-template-columns:auto 116px;/' styles.css
     ATTENDU="la légende de la nappe est basse, son titre sur la ligne de la rampe" ;;
  219) # Le vent reprend une seule couleur.
     perl -0pi -e 's/ctx\.strokeStyle = PALIERS\[k\]\[1\];/ctx.strokeStyle = "#5b6a7c";/' src/vent.js
     ATTENDU="les traînées prennent la couleur de leur vitesse, plus denses qu.avant" ;;
  220) # Le relief n'est plus dessiné.
     perl -0pi -e 's/if \(montre\.relief\) Fond\.peindreRelief\(/if (false) Fond.peindreRelief(/' src/carte.js
     ATTENDU="le relief se voit dans les montagnes et pas en plaine" ;;
  221) # La coque oublie les cours d'eau.
     perl -0pi -e 's/  "\.\/donnees\/rivieres\.json",\n//' sw.js
     ATTENDU="les fichiers du fond sont gardés dans la coque hors ligne" ;;
  222) # Les noms des villes se chevauchent.
     perl -0pi -e 's/ \|\| b\.y1 > h - 2 \|\| chevauche\(b, occupe\)\) continue;/ || b.y1 > h - 2) continue;/' src/fond.js
     ATTENDU="sur le pays entier, seules les grandes villes sont nommées, sans chevauchement" ;;
  223) # Toutes les villes se nomment, quel que soit le zoom.
     perl -0pi -e 's/      if \(v\.pop < min\) break;/      if (v.pop < 2000) break;/' src/fond.js
     ATTENDU="sur le pays entier, seules les grandes villes sont nommées, sans chevauchement" ;;
  224) # Les noms n'évitent plus les repères ni les commandes.
     perl -0pi -e 's/  const occupe = pris\.map\(/  const occupe = [].map(/' src/fond.js
     ATTENDU="sur le pays entier, seules les grandes villes sont nommées, sans chevauchement" ;;
  225) # Les petites villes portent une prévision sur le pays entier.
     perl -0pi -e 's/  if \(z < 5\.6\) return 50000;/  if (z < 5.6) return 2000;/' src/villes.js
     ATTENDU="sur le pays entier, les grandes villes portent leur prévision et leur nom, sans chevauchement" ;;
  226) # Les prévisions des villes ne se gardent plus.
     perl -0pi -e 's/return !g \|\| maintenant - g\.t >= GARDE; \}\);/return true; });/' src/villes.js
     ATTENDU="une ville n.est demandée qu.une fois, et une requête porte cinquante villes au plus" ;;
  227) # L'étiquette perd le nom de sa ville.
     perl -0pi -e 's/<small>\$\{esc\(v\[0\]\)\}<\/small>//' src/vues/carte-etiquettes.js
     ATTENDU="sur le pays entier, les grandes villes portent leur prévision et leur nom, sans chevauchement" ;;
  228) # Un doigt qui bouge n'annule plus l'appui long.
     perl -0pi -e 's/    if \(appui && \(points\.size > 1 \|\| Math\.hypot\(ev\.offsetX - appui\.x, ev\.offsetY - appui\.y\) > TOLERANCE_APPUI\)\) annulerAppui\(\);/    if (appui \&\& points.size > 1) annulerAppui();/' src/carte.js
     ATTENDU="un glissement ou un double appui n.ouvre pas de bulle, le double appui zoome" ;;
  229) # La consultation fait entrer le lieu dans la liste.
     perl -0pi -e 's/  etat = \{ \.\.\.etat, \.\.\.nu\(l\), poste: null, auto: false, retour \};/  poserLieu(l); etat = { ...etat, retour };/' src/reglages.js
     ATTENDU="« Voir la prévision » ouvre le lieu en consultation sans le suivre, et « Revenir » rétablit la commune" ;;
  230) # « Revenir » ne rétablit pas le lieu d'avant.
     perl -0pi -e 's/  etat = \{ \.\.\.etat, \.\.\.etat\.retour, retour: null \};/  etat = { ...etat, retour: null };/' src/reglages.js
     ATTENDU="« Voir la prévision » ouvre le lieu en consultation sans le suivre, et « Revenir » rétablit la commune" ;;
  231) # Le point touché part à pleine précision.
     perl -0pi -e 's/latitude: String\(envoi\(lat\)\), longitude: String\(envoi\(lon\)\),/latitude: String(lat), longitude: String(lon),/' src/point.js
     ATTENDU="le point touché n.est envoyé qu.au centième de degré" ;;
  232) # La recherche ne centre plus la carte.
     perl -0pi -e 's/    Object\.assign\(vue, Carte\.borner\(\{ lat: c\.lat, lon: c\.lon, z: ZOOM_RECHERCHE \}\)\);\n//' src/vues/carte-point.js
     ATTENDU="la recherche centre la carte sur la commune trouvée et ouvre sa bulle" ;;
  233) # La ville proche ignore la distance.
     perl -0pi -e 's/    if \(d > rayonKm\) continue;\n//' src/fond.js
     ATTENDU="un point hors de toute commune se nomme par la ville proche, et rien au large" ;;
  234) # Le nom du point ne vient plus que du service d'adresses.
     perl -0pi -e 's/    communeDu\(lat, lon, fetcheur === chercher \? chercherEn\(5000\) : fetcheur\)/    communeDe(lat, lon)/' src/point.js
     ATTENDU="le nom du point vient de la commune qui le contient, au millième de degré" ;;
  235) # La barre de tête ignore le nom donné au lieu.
     perl -0pi -e 's/\(Reglages\.nomAffiche\(g\) \|\| "Ma météo"\)/(g.commune || "Ma météo")/' src/app.js
     ATTENDU="un lieu se renomme, sa commune restant écrite dessous, et un nom vide rend celui de la commune" ;;
  236) # Un nom vide ne rend plus le nom de la commune.
     perl -0pi -e 's/  const propre = n && n !== l\.commune \? n : null;/  const propre = n ?? l.nom;/' src/reglages.js
     ATTENDU="un lieu se renomme, sa commune restant écrite dessous, et un nom vide rend celui de la commune" ;;
  237) # La nuit en cours compte jusqu'à 10 h.
     perl -0pi -e 's/  if \(h\[0\] < 6\) \{/  if (h[0] < 10) {/' src/prevue.js
     ATTENDU="les champs fixes se tirent des bonnes fenêtres" ;;
  238) # Les isobares perdent leur pas.
     perl -0pi -e 's/v <= mxv; v \+= regle\.pas\)/v <= mxv; v += regle.pas \/ 2)/' src/carte.js
     ATTENDU="la pression se peint avec ses isobares tous les quatre hectopascals" ;;
  239) # La grille prévue se relit à chaque nappe.
     perl -0pi -e 's/  if \(garde && t < garde\.exp\) return garde\.d;\n  let d = null;\n  try \{\n    const r = await \(fetcheur/  let d = null;\n  try {\n    const r = await (fetcheur/' src/prevue.js
     ATTENDU="le gel trace le zéro degré, et la pluie, la neige et le brouillard tombent où la grille les met" ;;
  240) # La légende perd son unité.
     perl -0pi -e 's/\$\{longue \? ` \(\$\{n\.unite\.trim\(\)\}\)` : ""\}/""/' src/vues/carte-legende.js
     ATTENDU="la pression se peint avec ses isobares tous les quatre hectopascals" ;;
  241) # La limite pluie-neige prend l'isotherme zéro.
     perl -0pi -e 's/Math\.min\(\.\.\.xs\) - 300\)/Math.min(...xs))/' src/prevue.js
     ATTENDU="les champs fixes se tirent des bonnes fenêtres" ;;
  242) # Les réglages oublient les nappes prévues.
     perl -0pi -e 's/export const NAPPES = \["temp", "uv", "air", "eau", "ventmoy",/export const NAPPES = ["temp", "uv", "air", "eau", "xventmoy",/' src/reglages.js
     ATTENDU="toute nappe du panneau est gardée par les réglages" ;;
  243) # L'indice d'un pollen ignore le seuil de saison.
     perl -0pi -e 's/  if \(c < p\.pic\) return 1 \+ \(c - p\.saison\) \/ \(p\.pic - p\.saison\);/  if (c < p.pic) return 1 + c \/ p.pic;/' src/nappe.js
     ATTENDU="l.indice d.un pollen suit ses deux seuils" ;;
  244) # La mer se découpe comme les autres nappes.
     perl -0pi -e 's/  if \(mer\) ctx\.rect\(-10, -10, l \+ 20, h \+ 20\);/  if (false) ctx.rect(-10, -10, l + 20, h + 20);/' src/carte.js
     ATTENDU="les vagues se peignent sur la mer et non sur la terre de France" ;;
  245) # La mer perd ses valeurs près des côtes.
     perl -0pi -e 's/  if \(partiel\) \{/  if (false) {/' src/nappe.js
     ATTENDU="la mer garde une valeur près des côtes" ;;
  246) # La légende des pollens perd ses seuils nommés.
     perl -0pi -e 's/      grads\.innerHTML = n\.etiquettes\n/      grads.innerHTML = false\n/' src/vues/carte-legende.js
     ATTENDU="les pollens se peignent où ils sont en saison, et la légende nomme les seuils" ;;
  247) # Les légendes passent devant le panneau.
     perl -0pi -e 's/     le panneau descend jusqu.à elles sur un petit écran, et elles prenaient\n     les appuis de ses dernières tuiles\. \*\/\n  z-index:4;/     le panneau descend jusqu à elles. *\/\n  z-index:auto;/' styles.css
     ATTENDU="toutes les tuiles du panneau se voient d.un coup, sans nom coupé, et reçoivent leur appui" ;;
  248) # Plus d'heures prévues après le radar.
     perl -0pi -e 's/export const HEURES_PREVUES = 12;/export const HEURES_PREVUES = 0;/' src/vues/carte-chronologie.js
     ATTENDU="après le radar, la piste porte douze heures prévues" ;;
  249) # La température ne suit plus l'heure.
     perl -0pi -e 's/        : n\.parHeure && E\.heurePrevue > 0 && E\.prevueVue \? E\.prevueVue : E\.mesures\);/        : E.mesures);/' src/vues/carte-couches.js
     ATTENDU="la température suit l.heure de la piste" ;;
  250) # La légende ne dit plus l'heure prévue.
     perl -0pi -e 's/  E\.porteDe = n => \(n\.parHeure && E\.heurePrevue > 0 && E\.heureCadre/  E.porteDe = n => (false \&\& E.heureCadre/' src/vues/carte-legende.js
     ATTENDU="une nappe horaire fait paraître la piste sans la pluie, et la légende dit l.heure prévue" ;;
  251) # La grille prévue se lit dès l'ouverture.
     perl -0pi -e 's/  E\.majChronologie = \(\) => \{\n/  E.majChronologie = () => {\n    E.lirePrevue?.();\n/' src/vues/carte-chronologie.js
     ATTENDU="après le radar, la piste porte douze heures prévues" ;;
  252) # Sans la pluie, la piste ne paraît plus.
     perl -0pi -e 's/    const horaire = E\.pluieAllume \|\| nappeHoraire\(\);/    const horaire = E.pluieAllume;/' src/vues/carte-chronologie.js
     ATTENDU="une nappe horaire fait paraître la piste sans la pluie" ;;
  253) # Une nappe choisie sur une heure prévue n'a pas sa grille du moment.
     perl -0pi -e 's/      if \(n\.source \? grilleDe\(n\) : E\.mesures\) E\.revoir\(\);/      if (grilleDe(n)) E.revoir();/' src/vues/carte-couches.js
     ATTENDU="la température suit l.heure de la piste" ;;
  254) # Le saut d'un champ perd de nouveau l'octet de sa longueur.
     perl -0pi -e 's/      else if \(t === 2\) \{ const n = varint\(\); i \+= n; \}/      else if (t === 2) i += varint();/' src/zones-eau.js
     ATTENDU="au zoom d.un département, les zones d.alerte remplacent les départements" ;;
  255) # Les zones ne remplacent jamais les départements.
     perl -0pi -e 's/    const zones = v\.z >= ZonesEau\.ZOOM_ZONES;/    const zones = false;/' src/vues/carte-couches.js
     ATTENDU="au zoom d.un département, les zones d.alerte remplacent les départements" ;;
  256) # Le rang d'une tuile inverse ses coordonnées.
     perl -0pi -e 's/    const rx = \(x & s\) > 0 \? 1 : 0, ry = \(y & s\) > 0 \? 1 : 0;/    const rx = (y \& s) > 0 ? 1 : 0, ry = (x \& s) > 0 ? 1 : 0;/' src/zones-eau.js
     ATTENDU="au zoom d.un département, les zones d.alerte remplacent les départements" ;;
  257) # Les tuiles de zones se relisent à chaque tracé.
     perl -0pi -e 's/        if \(zonesLues\.has\(cle\)\) \{ lues\+\+; zones\.push\(\.\.\.\(zonesLues\.get\(cle\) \|\| \[\]\)\); continue; \}\n        if \(zonesEnCours\.has\(cle\)\) continue;/        if (zonesEnCours.has(cle)) continue;/; s/  if \(tuiles\.has\(cle\)\) return tuiles\.get\(cle\);\n//' src/vues/carte-couches.js src/zones-eau.js
     ATTENDU="une tuile de zones déjà lue ne se relit pas" ;;
  258) # Le plein écran ne retire plus les barres.
     perl -0pi -e 's/:root\.carte-plein \.nav,:root\.carte-plein \.onglets\{display:none\}\n//' styles.css
     ATTENDU="le plein écran retire les barres et donne toute la hauteur à la carte" ;;
  259) # La carte oublie son cadrage au relancement.
     perl -0pi -e 's/ctx\.cadreCarte = Reglages\.vueCarte\(\) \|\| \{/ctx.cadreCarte = {/' src/vues/carte.js
     ATTENDU="la carte rouvre sur son dernier cadrage" ;;
  260) # Revenir d'un autre onglet ramène la France.
     perl -0pi -e 's/  if \(nom === "carte" && onglet === "carte"\) \{/  if (nom === "carte") {/' src/app.js
     ATTENDU="la carte rouvre sur son dernier cadrage" ;;
  261) # La légende de l'eau reprend ses quatre classes.
     perl -0pi -e 's/const classes = n\.classes\.join\(""\)\.length > 18/const classes = n.classes.join("").length > 999/' src/vues/carte-legende.js
     ATTENDU="sa légende nomme les classes extrêmes, et la mention cite VigiEau" ;;
  262) # Le toucher bref ouvre de nouveau la bulle.
     perl -0pi -e 's/    if \(points\.size\) poserDepart\(\); else depart = null;\n    annulerAppui\(\);/    if (points.size) poserDepart(); else depart = null;\n    if (appui \&\& surAppui) surAppui(appui.x, appui.y);\n    annulerAppui();/' src/carte.js
     ATTENDU="un toucher bref sur la carte n.ouvre pas de bulle" ;;
  263) # Les cours d'eau paraissent toujours.
     perl -0pi -e 's/          rivieres: \["eau", "pluie24"\]\.includes\(E\.choisie\) \|\| E\.rivAllume === true,/          rivieres: true,/' src/vues/carte.js
     ATTENDU="le fond s.adapte" ;;
  264) # Le relief paraît toujours.
     perl -0pi -e 's/          relief: \["neige24", "limite"\]\.includes\(E\.choisie\) \|\| E\.neigeAllume === true,/          relief: true,/' src/vues/carte.js
     ATTENDU="le fond s.adapte" ;;
  265) # Les familles ne tiennent plus sur une ligne.
     perl -0pi -e 's/\.ca-fam\{display:grid;grid-template-columns:70px repeat\(3,minmax\(0,1fr\)\);/.ca-fam{display:block;/' styles.css
     ATTENDU="toutes les tuiles du panneau se voient d.un coup" ;;
  266) # Les légendes reprennent une boîte chacune.
     perl -0pi -e 's/\.ca-legende\{max-width:none\}/.ca-legende{max-width:none;padding:6px 8px;margin:4px 0;box-shadow:0 1px 4px rgba(0,0,0,.2);display:block}/' styles.css
     ATTENDU="les légendes tiennent dans une seule boîte basse" ;;
  267) # La légende ne se replie plus.
     perl -0pi -e 's/\.ca-legendes\.replie \.ca-leg-corps\{display:none\}/.ca-legendes.replie .ca-leg-corps{display:flex}/' styles.css
     ATTENDU="les légendes tiennent dans une seule boîte basse" ;;
  268) # La source revient au pied de l'accueil.
     perl -0pi -e 's/    corps \+= ``\n/    corps += `<p class="pied">Source : Open-Meteo, modèle AROME de Météo-France.<\/p>`\n/' src/app.js
     ATTENDU="aucun écran ne cite plus de source" ;;
  269) # Les explications s'ouvrent d'office.
     perl -0pi -e 's/<details class="aide">/<details class="aide" open>/' src/aide.js
     ATTENDU="les explications attendent derrière le bouton" ;;
  270) # La carte des sources oublie l'indice officiel de l'air.
     perl -0pi -e 's/ ; indice officiel d.Atmo France"\]/"]/' src/vues/feuilles.js
     ATTENDU="la carte des sources des réglages nomme toutes les sources" ;;
  271) # L'humidité revient dans le tableau des heures.
     perl -0pi -e 's/(  \{ nom: "UV", seuil)/  { nom: "Humidité", lire: m => `\${Math.round(m.hum)} %` },\n$1/' src/ecritures.js
     ATTENDU="le tableau des heures tient en quatre lignes au plus" ;;
  272) # La porte des activités reprend sa description.
     perl -0pi -e 's/if \(avec\.length\) out\.activites =/if (false) out.activites =/' src/app.js
     ATTENDU="les quatre portes portent une information clé" ;;
  273) # La tuile de l'eau reprend la goutte.
     perl -0pi -e 's/null, "robinet", "pluie", "eau"/null, "goutte", "pluie", "eau"/' src/app.js
     ATTENDU="la tuile de l'eau porte le robinet" ;;
  274) # « Plus de détails » s'ouvre d'office.
     perl -0pi -e 's/<details class="carte plus" id="eauPlus">/<details class="carte plus" id="eauPlus" open>/' src/vues/loisirs.js
     ATTENDU="la fenêtre de l'eau montre la restriction, la nappe et la rivière" ;;
  275) # Les durées du Soleil retournent sous la course du jour.
     perl -0pi -e 's/dedans: `<div class="carte ci-durees">\$\{mesures\}`/dedans: `<div class="section"><h2>Trajectoire<\/h2><\/div><div class="carte ci-durees">\${mesures}`/' src/vues/astres.js
     ATTENDU="les durées du Soleil se lisent au-dessus de la trajectoire" ;;
  276) # Les mesures de la Lune perdent leur carte de tête.
     perl -0pi -e 's/dedans: `<div class="carte ci-durees">\$\{mesures\}<\/div>`/dedans: ``/' src/vues/astres.js
     ATTENDU="les mesures de la Lune se lisent au-dessus de la trajectoire" ;;
  277) # La nuit des Étoiles perd la précision de ses cases.
     perl -0pi -e 's/<b>\$\{esc\(val\)\}<\/b><em>\$\{esc\(sous\)\}<\/em>/<b>\${esc(val)}<\/b>/' src/vues/etoiles.js
     ATTENDU="les trois indicateurs de la nuit des Étoiles" ;;
  278) # Les jours de la liste perdent leurs bornes.
     perl -0pi -e 's/      \+ `de \$\{Math\.round\(Math\.min\(\.\.\.t\)\)\} à \$\{Math\.round\(Math\.max\(\.\.\.t\)\)\}°<\/h2>`/      + `<\/h2>`/' src/ecritures.js
     ATTENDU="la liste range ses heures par jour, avec les bornes du jour";;
  279) # La température perd son point sur l'échelle.
     perl -0pi -e 's/    \+ `<i class="hh-point" style="left:\$\{pc\(\(\(t - tn\) \/ \(\(tx - tn\) \|\| 1\)\) \* 100\)\}"><\/i><\/span>`;/    + `<\/span>`;/' src/ecritures.js
     ATTENDU="chaque ligne porte le ciel, la température sur son échelle, la pluie et le vent, et reste fermée";;
  280) # Le détail perd le ressenti.
     perl -0pi -e 's/  \["Ressenti", h => `\$\{Math\.round\(h\.res\)\}°`\],\n//' src/ecritures.js
     ATTENDU="toucher une heure ouvre le ressenti" ;;
  281) # Le ruban redevient sélectionnable.
     perl -0pi -e 's/\.mg,\.mg \*,\.mg-bandeau,\.mg-bandeau \*,\.mg-nav\{-webkit-user-select:none;user-select:none;-webkit-touch-callout:none\}//' styles.css
     ATTENDU="le ruban ne se sélectionne pas" ;;
  282) # L'axe du haut écrit ses heures sans le zéro de tête.
     perl -0pi -e 's/y="\$\{H_BANDEAU - 10\}">\$\{heureTxt\(s\.heure\[k\]\)\}/y="\${H_BANDEAU - 10}">\${s.heure[k]} h/' src/ruban.js
     ATTENDU="l'axe du haut n'écrit que des libellés entiers";;
  284) # Un toucher bref ne lit plus.
     perl -0pi -e 's/if \(actif && mode === null\) lire\(kAppui\);//' src/ruban.js
     ATTENDU="un toucher bref lit l'heure touchée" ;;
  285) # La bulle reste vide.
     perl -0pi -e 's/if \(!s \|\| k < 0 \|\| k >= s\.n\) return "";/return "";/' src/ruban.js
     ATTENDU="au repos, la bulle lit l'heure en cours" ;;
  286) # Les boutons des jours débordent la carte.
     perl -0pi -e 's/\.mg-jours\{display:grid;grid-template-columns:repeat\(var\(--n\), minmax\(0, 1fr\)\);gap:4px\}/.mg-jours{display:flex;gap:4px}.mg-j{flex:0 0 72px}/' styles.css
     ATTENDU="le choix du jour porte" ;;
  287) # Un jour choisi ne se cale plus sur son minuit.
     perl -0pi -e 's/while \(m > 0 && serie\.heure\[m\] !== 0\) m--;/m += 3;/' src/ruban.js
     ATTENDU="le bouton du lendemain cale la fenêtre sur son minuit" ;;
  288) # La lecture revient à maintenant au relâchement.
     perl -0pi -e 's/actif = false; mode = null;\n    \};/actif = false; mode = null; setTimeout(() => lire(s.ici), 500);\n    };/' src/ruban.js
     ATTENDU="la lecture reste posée après le relâchement" ;;
  289) # La notice de la voie quitte le « i ».
     perl -0pi -e 's/\(lu\.resume && lu\.resume !== phrase \?/(false ?/' src/vues/heures.js
     ATTENDU="la phrase de la voie se lit en tête de page, sa notice derrière le « i »";;
  290) # La voie de la pluie se dessine dès qu'il pleut sur l'horizon.
     perl -0pi -e 's/const h = Math\.max\(\.\.\.w\.mm\) >= SEUIL_LAME/const h = Math.max(...s.mm) >= SEUIL_LAME/' src/ruban.js
     ATTENDU="la voie de la pluie se replie" ;;
  291) # La bulle nomme le jour autrement que l'axe.
     perl -0pi -e 's/: j === "Aujourd.hui" \? heureTxt\(s\.heure\[k\]\) : `\$\{j\}, \$\{heureTxt\(s\.heure\[k\]\)\}`;/: `\${nomJour(s, s.jour[k])}\${heureTxt(s.heure[k])}`;/' src/ruban.js
     ATTENDU="au delà de demain, le jour se nomme en entier" ;;
  292) # Le vent du détail dit sa direction en degrés.
     perl -0pi -e 's/`\$\{Math\.round\(h\.v\)\} km\/h, \$\{duCardinal\(h\.dir\)\}`/`\${Math.round(h.v)} km\/h de \${Math.round(h.dir)}°`/' src/ecritures.js
     ATTENDU="le vent du détail dit sa provenance";;
  293) # Les lignes de la liste grandissent.
     perl -0pi -e 's/\.hh-l\{display:grid;align-items:center;gap:8px;min-height:46px;/.hh-l{display:grid;align-items:center;gap:8px;min-height:60px;/' styles.css
     ATTENDU="les lignes fermées tiennent en quarante-huit points au plus";;
  294) # L'explication de la liste s'écrit en clair.
     perl -0pi -e 's/    \+ aide\("Touchez une heure/    + ("Touchez une heure/' src/ecritures.js
     ATTENDU="l.explication de la liste se tient derrière le « i »";;
  295) # Le « i » reste au pied de sa carte.
     perl -0pi -e 's/    titre\.after\(d\);\n    carte\.classList\.add\("aide-tete"\);/    void titre;/' src/aide.js
     ATTENDU="le « i » d'une carte titrée" ;;
  296) # Les sources reprennent deux colonnes.
     perl -0pi -e 's/<div class="rangee rg-src"><span class="rangee-txt"><b>\$\{esc\(n\)\}<\/b>`\n        \+ `<span>\$\{esc\(v\)\}<\/span><\/span><\/div>`/<div class="rangee rg-src"><span class="rangee-txt">\${esc(n)}<\/span>`\n        + `<span class="rangee-val">\${esc(v)}<\/span><\/div>`/' src/vues/feuilles.js
     ATTENDU="les réglages ont un engrenage" ;;
  297) # La part sombre de la Lune s'efface de jour.
     perl -0pi -e 's/const garde = Math\.max\(0\.42,/const garde = Math.max(0,/' src/relief.js
     ATTENDU="la face sombre de la Lune" ;;
  298) # La vignette écrase de nouveau la part cendrée au noir.
     perl -0pi -e 's/PLANCHER = 0\.24/PLANCHER = 0/' src/relief.js
     ATTENDU="la face sombre de la Lune" ;;
  299) # Le glissement après un double appui ne zoome plus.
     perl -0pi -e 's/if \(zoomDoigt && points\.size === 1\) \{/if (false) {/' src/carte.js
     ATTENDU="un double appui suivi d'un glissement" ;;
  300) # La tuile de la pluie reprend la journée civile.
     perl -0pi -e 's/const pb = arrondi\(plus\("pb"\)\)/const pb = jh ? arrondi(jh.pb) : null/' src/app.js
     ATTENDU="la tuile de la pluie dit le plus fort risque d'ici minuit" ;;
  301) # La tuile de l'indice UV reprend son seuil propre.
     perl -0pi -e 's/uv === null \? ICI : `\$\{P\.motUV\(uv\)\} \$\{ICI\}`/uv >= SEUILS.uv ? "élevé" : "au plus"/' src/app.js
     ATTENDU="la tuile de l'indice UV et le ruban" ;;
  302) # Le ruban écrit la pression du début de sa fenêtre.
     perl -0pi -e 's/poser\("Pression", `\$\{Math\.round\(s\.pres\[kp\]\)\} hPa/poser("Pression", `\${Math.round(w.pres[0])} hPa/' src/ruban.js
     ATTENDU="la tuile de la pression et le ruban" ;;
  303) # Le tableau des heures dit les rafales dès 30 km/h.
     perl -0pi -e 's/m\.raf >= SEUIL_RAFALE \?/m.raf >= 30 ?/' src/ecritures.js
     ATTENDU="un seul seuil de rafale" ;;
  304) # La porte de l'air relit l'indice de minuit.
     perl -0pi -e 's/const air = Air\.alignerSur\(P\.serieHoraire\(0, 24 - heureParis\(\), 1\)\);/const air = Air.chargeCourante();/' src/app.js
     ATTENDU="la porte de l'air dit l'indice de l'heure en cours" ;;
  305) # Le graphique d'À venir relit les rafales quotidiennes.
     perl -0pi -e 's/raf: h && Number\.isFinite\(h\.raf\) \? h\.raf : dd\.wind_gusts_10m_max/raf: dd.wind_gusts_10m_max/' src/vues/avenir.js
     ATTENDU="les rafales du graphique d'À venir viennent des heures" ;;
  306) # La bande écrit le cumul à la décimale.
     perl -0pi -e 's/parties\[0\] \+= `, \$\{nombreFr\(mm\)\} mm`;/parties[0] += `, \${mm.toFixed(1).replace(".", ",")} mm`;/' src/bande.js
     ATTENDU="la bande écrit le cumul de pluie comme le reste" ;;
  307) # La bulle de la carte relit le point au lieu affiché.
     perl -0pi -e 's/const s0 = pres \? P\.serieHoraire\(0, 1, 1\) : null;/const s0 = null;/' src/vues/carte-point.js
     ATTENDU="la bulle de la carte, au lieu affiché" ;;
  308) # L'heure à la minute reprend les deux points.
     perl -0pi -e 's/return mn \? `\$\{deux\(h\)\} h \$\{deux\(mn\)\}`/return mn ? `\${deux(h)}:\${deux(mn)}`/' src/horloge.js
     ATTENDU="aucune heure ne s'écrit plus avec deux points" ;;
  309) # Le tableau des heures reprend le trait.
     perl -0pi -e 's/\$\{deux\(x\.h0\)\} h à \$\{deux\(x\.h1\)\} h/\${deux(x.h0)}-\${deux(x.h1)} h/' src/ecritures.js
     ATTENDU="le tableau des heures écrit ses plages" ;;
  310) # La lecture du vent reprend l'abréviation de la direction.
     perl -0pi -e 's/km\/h \$\{duCardinal\(s\.dir\[k\]\)\}, rafales/km\/h SO, rafales/' src/ruban.js
     ATTENDU="la lecture du vent dit sa direction en toutes lettres et la liste nomme les grandeurs comme ailleurs";;
  311) # La page ne se place plus sur la voie désignée.
     perl -0pi -e 's/v\.scrollIntoView\(\{ block: "center", behavior: "instant" \}\);//' src/app.js
     ATTENDU="la page s'est placée sur la voie" ;;
  312) # Chaque échéance ne couvre plus que cinq minutes, quel que soit son pas.
     perl -0pi -e 's/const de = place\(pas\[k\]\.t\), a = place\(k \+ 1 < n \? pas\[k \+ 1\]\.t : finHeure\);/const de = place(pas[k].t), a = place(pas[k].t + 5 * 60000);/' src/app.js
     ATTENDU="le ruban pose chaque morceau de pluie à son heure, de maintenant à trois heures" ;;
  313) # Toute pluie prend la nuance de la pluie faible.
     perl -0pi -e 's/else if \(Pluie\.estPluie\(x\.i\)\) ajouter\("eau", x\.i, k\);/else if (Pluie.estPluie(x.i)) ajouter("eau", 2, k);/' src/app.js
     ATTENDU="seules les échéances mouillées portent l.eau, dans la nuance de leur force" ;;
  314) # Les repères passent à la demi-heure.
     perl -0pi -e 's/const cran = t1 - t0 > 90 \* 60000 \? 3600000 : 900000;/const cran = t1 - t0 > 90 * 60000 ? 1800000 : 900000;/' src/app.js
     ATTENDU="l.axe du ruban porte les heures rondes sur trois heures" ;;
  315) # Les voisins partent sans arrondi.
     perl -0pi -e 's/\.map\(\(\[a, b\]\) => \[centieme\(lat \+ a\), centieme\(lon \+ b\)\]\);/.map(([a, b]) => [lat + a, lon + b]);/' src/pluieproche.js
     ATTENDU="le voisinage lit quatre points à trois kilomètres" ;;
  316) # L'encart ne dit plus la pluie des voisins.
     perl -0pi -e 's/evenement\(l, maintenant\) \|\| proximite\(l, maintenant\);/evenement(l, maintenant);/' src/pluieproche.js
     ATTENDU="une averse autour d.un point sec se dit à quelques kilomètres" ;;
  317) # Les voisins hachurent aussi par-dessus la pluie du point.
     perl -0pi -e 's/    else if \(Pluie\.estPluie\(autour\[k\]\)\) ajouter\("autour", autour\[k\], k\);/    if (Pluie.estPluie(autour[k])) ajouter("autour", autour[k], k);/' src/app.js
     ATTENDU="autour d.une pluie annoncée, les voisins ne hachurent que le sec" ;;
  318) # Le lien de l'encart n'allume plus la pluie.
     perl -0pi -e 's/    Reglages\.poserPluiecarte\(true\);\n//' src/app.js
     ATTENDU="le lien de l.encart ouvre la carte, la pluie allumée" ;;
  319) # Le radar n'accorde plus le rappel.
     perl -0pi -e 's/\.map\(\(\[a, b\]\) => \[Math\.max\(a, h\), b\]\)/.map(([a, b]) => [a, b])/' src/parapluie.js
     ATTENDU="le rappel de parapluie prend le début que le radar voit" ;;
  320) # Le sec d'une heure entière s'arrête à la dernière échéance.
     perl -0pi -e 's/  return pas\[n - 1\]\.t \+ \(pas\[n - 1\]\.t - pas\[n - 2\]\.t\);/  return pas[n - 1].t;/' src/pluieproche.js
     ATTENDU="le radar dit jusqu.à quand le point est sec" ;;
  321) # La pastille ignore le radar.
     perl -0pi -e 's/      Pluie\.secJusqua\(pluieProche\)\)/      null)/' src/app.js
     ATTENDU="la pastille du parapluie suit le radar dans l.heure" ;;
  322) # L'encart perd son lien vers la carte.
     perl -0pi -e 's/<button type="button" class="pp-carte" data-pluie-carte>/<button type="button" class="pp-carte">/' src/app.js
     ATTENDU="l.encart mène à la carte" ;;
  323) # Le repli accorde aussi le rappel.
     perl -0pi -e 's/  if \(!l \|\| !l\.dispo \|\| l\.source !== "meteofrance"\) return null;/  if (!l || !l.dispo) return null;/' src/pluieproche.js
     ATTENDU="le repli n.accorde pas le rappel de parapluie" ;;
  324) # Le modèle ne prolonge plus l'heure.
     perl -0pi -e 's/  evenement\(l, maintenant\) \|\| proximite\(l, maintenant\) \|\| plusTard\(l, maintenant\);/  evenement(l, maintenant) || proximite(l, maintenant);/' src/pluieproche.js
     ATTENDU="la pluie que le modèle voit plus tard se dit avec son heure et sa source" ;;
  325) # La part du modèle se peint comme celle du radar.
     perl -0pi -e 's/const genre = radar \? "modele" : "eau";/const genre = "eau";/' src/app.js
     ATTENDU="la part du modèle se distingue de celle du radar" ;;
  326) # Une échéance muette n'arrête plus la lecture du modèle.
     perl -0pi -e 's/  if \(ici\.length < 2 \|\| ici\.some\(x => x\.i !== 1\)\) return null;\n  const fin = finDe/  if (ici.length < 2) return null;\n  const fin = finDe/' src/pluieproche.js
     ATTENDU="une échéance muette dans l.heure n.annonce pas la pluie du modèle" ;;
  327) # Le délai long s'écrit en minutes.
     perl -0pi -e 's/export const delaiCourt = m => \(m < 60 \?/export const delaiCourt = m => (m < 600 ?/' src/pluieproche.js
     ATTENDU="un délai au-delà de l.heure s.écrit en heures et minutes" ;;
  328) # Le ruban s'arrête au bout de l'heure du radar.
     perl -0pi -e 's/const t1 = suite\.length \? t0 \+ Pluie\.HORIZON : finHeure;/const t1 = finHeure;/' src/app.js
     ATTENDU="le ruban du repli va jusqu.à trois heures d.ici" ;;
  329) # Le modèle reprend la main dans l'heure couverte par le radar.
     perl -0pi -e 's/  if \(d && d\.dispo\) \{\n    d\.voisins/  if (d \&\& d.dispo \&\& !modele) {\n    d.voisins/' src/pluieproche.js
     ATTENDU="avec couverture radar, le modèle ne sert qu.au-delà de l.heure" ;;
  330) # L'accord des deux méthodes s'élargit à une demi-heure.
     perl -0pi -e 's/export const ACCORD = 10 \* 60000;/export const ACCORD = 30 * 60000;/' src/pluieproche.js
     ATTENDU="deux méthodes qui s.écartent donnent une plage" ;;
  331) # Le déplacement croise aussi le repli.
     perl -0pi -e 's/  const ev = l\.source === "meteofrance"\n/  const ev = true\n/' src/app.js
     ATTENDU="la seconde méthode ne croise pas le repli" ;;
  332) # L'approche ne s'arrête plus au bord de la tuile.
     perl -0pi -e 's/    if \(x < 0 \|\| y < 0 \|\| x >= n \|\| y >= n\) return \{ t: null, jusqua: tImage \+ tau \* 60000 \};\n//' src/deplacement.js
     ATTENDU="l.approche pousse la dernière image du déplacement et s.arrête au bord" ;;
  333) # La confirmation ne se dit plus.
     perl -0pi -e 's/ev\.confirme \? " Heure confirmée par le déplacement des averses\."/ev.confirme ? ""/' src/pluieproche.js
     ATTENDU="deux méthodes d.accord confirment l.heure" ;;
  334) # Une pluie qu'aucune averse n'apporte n'est plus signalée.
     perl -0pi -e 's/approche\.jusqua >= ev\.t \+ ACCORD \? \{ \.\.\.ev, nonVue: true \} : ev/ev/' src/pluieproche.js
     ATTENDU="la seconde méthode confirme, élargit ou signale selon l.écart" ;;
  335) # L'approche lit l'aval au lieu de l'amont.
     perl -0pi -e 's/const x = Math\.round\(px - vx \* tau\), y = Math\.round\(py - vy \* tau\);/const x = Math.round(px + vx * tau), y = Math.round(py + vy * tau);/' src/deplacement.js
     ATTENDU="l.approche pousse la dernière image du déplacement et s.arrête au bord" ;;
  336) # Un écart de plus d'une demi-heure donne encore une plage.
     perl -0pi -e 's/  if \(ecart > ECART_MAX\) return \{ \.\.\.ev, nonVue: true \};\n//' src/pluieproche.js
     ATTENDU="la seconde méthode confirme, élargit ou signale selon l.écart" ;;
  337) # Le drapeau à zéro fait de nouveau taire toute pluie.
     perl -0pi -e 's/    dispo: p\.rain_product_available === 1 \|\| pas\.some\(x => estPluie\(x\.i\)\),/    dispo: p.rain_product_available === 1,/' src/pluieproche.js
     ATTENDU="une pluie annoncée se lit même sous un drapeau à zéro" ;;
  338) # Le disque ne se reconnaît plus au toucher.
     perl -0pi -e 's/<= rayon \* 1\.3\) \{/<= rayon * 0) {/' src/vues/plein-ciel.js
     ATTENDU="un toucher sur le Soleil de l.écran Le ciel l.ouvre en plein ciel" ;;
  339) # L'astre ouvert reste au milieu de l'écran.
     perl -0pi -e 's/export const PART_VISIBLE = 0\.42;/export const PART_VISIBLE = 0.9;/' src/vues/plein-ciel.js
     ATTENDU="l.astre ouvert est celui de l.application, grandi sur le bord gauche" ;;
  340) # Les heures du Soleil ne se rangent plus dans l'ordre où elles se vivent.
     perl -0pi -e 's/\]\.filter\(l => l\[2\]\)\.sort\(\(a, b\) => a\[2\] - b\[2\]\),/].filter(l => l[2]),/' src/vues/plein-ciel.js
     ATTENDU="le plein ciel dit la hauteur, la journée et les heures du Soleil dans leur ordre" ;;
  341) # L'heure dorée prend dix degrés.
     perl -0pi -e 's/export const DOREE = 6;/export const DOREE = 10;/' src/vues/plein-ciel.js
     ATTENDU="l.heure dorée et l.heure bleue tombent à leur hauteur" ;;
  342) # La croix ne referme plus.
     perl -0pi -e 's/  cadre\.querySelector\("\.pc-fermer"\)\.addEventListener\("click", ev => \{ ev\.stopPropagation\(\); fermer\(\); \}\);\n//' src/vues/plein-ciel.js
     ATTENDU="la croix referme et rend le Soleil à sa place" ;;
  343) # Le glissement vers le bas ne referme plus.
     perl -0pi -e 's/if \(\(dy > 80 && dy > Math\.abs\(dx\)\) \|\| /if (/' src/vues/plein-ciel.js
     ATTENDU="un glissement vers le bas referme" ;;
  344) # Échap ne referme plus.
     perl -0pi -e 's/window\.addEventListener\("keydown", ev => \{ if \(ev\.key === "Escape" && ouvert\) fermer\(\); \}\);//' src/vues/plein-ciel.js
     ATTENDU="la touche Échap referme" ;;
  345) # Tout le ciel ouvre le Soleil.
     perl -0pi -e 's/<= rayon \* 1\.3\) \{/<= rayon * 100) {/' src/vues/plein-ciel.js
     ATTENDU="un toucher dans le ciel loin de l.astre n.ouvre rien" ;;
  346) # La vignette n'ouvre plus rien.
     perl -0pi -e 's/  if \(vignette\) return \{ cv: vignette, sorte: vignette\.id === "ptLune" \? "lune" : "soleil" \};\n//' src/vues/plein-ciel.js
     ATTENDU="la vignette de la sous-ligne ouvre aussi le Soleil" ;;
  347) # Le bouton caché n'ouvre plus rien.
     perl -0pi -e 's/  const bouton = cible\.closest\("\[data-plein-ciel\]"\);/  const bouton = null;/' src/vues/plein-ciel.js
     ATTENDU="le bouton caché ouvre le Soleil au clavier" ;;
  348) # Le ciel de l'accueil n'ouvre plus le Soleil.
     perl -0pi -e 's/if \(!cv \|\| !cv\.closest\("#ecran"\)\) continue;/if (!cv || !cv.closest("#ecran") || cv.closest(".plein-accueil")) continue;/' src/vues/plein-ciel.js
     ATTENDU="le Soleil du ciel de l.accueil s.ouvre aussi" ;;
  349) # La Lune ouverte dit sa part éclairée en dixièmes.
     perl -0pi -e 's/grand: `\$\{Math\.round\(ph\.eclairee \* 100\)\}`,/grand: `\${Math.round(ph.eclairee * 10)}`,/' src/vues/plein-ciel.js
     ATTENDU="la Lune s.ouvre en plein ciel avec sa part éclairée, son passage et ses phases" ;;
  350) # Le Soleil ouvert se dessine à pleine densité.
     perl -0pi -e 's/ data-dpr-max="1\.5"//' src/vues/plein-ciel.js
     ATTENDU="le Soleil ouvert se dessine à densité bornée" ;;
  351) # Une Lune décroissante se pose à gauche, sa part éclairée hors de l'écran.
     perl -0pi -e 's/\(sorte === "lune" && \/décroissante\|Dernier\/\.test\(nomPhase\) \? "droite" : "gauche"\)/"gauche"/' src/vues/plein-ciel.js
     ATTENDU="une Lune décroissante se pose sur le bord droit" ;;
  352) # Le pas de décalage d'un nom retombe à treize points.
     perl -0pi -e 's/\? \[0, h, -h, 2 \* h\] : \[0, h, -h\]/? [0, 13, -13, 26] : [0, 13, -13]/' src/voute.js
     ATTENDU="les noms se posent sans se chevaucher" ;;
  353) # La Voie lactée perd la Grande Faille.
     perl -0pi -e 's/const faille = \(l > 10 && l < 90\) \?/const faille = false ?/' src/voute.js
     ATTENDU="la Voie lactée est plus dense vers le Sagittaire et creusée par la Grande Faille" ;;
  354) # La visée ne dit plus « sous les pieds ».
     perl -0pi -e 's/ : haut < -80 \? "Sous les pieds"//' src/vues/etoiles.js
     ATTENDU="la visée se dit sous les pieds" ;;
  355) # Le chemin confond la droite et la gauche.
     perl -0pi -e 's/\(daz > 0 \? "à droite" : "à gauche"\)/(daz > 0 ? "à gauche" : "à droite")/' src/vues/etoiles.js
     ATTENDU="le chemin vers une constellation se dit par sa direction et sa distance" ;;
  356) # La recherche range les constellations sous l'horizon parmi les visibles.
     perl -0pi -e 's/visibles: l\.filter\(x => x\.hauteur > 0\)/visibles: l.filter(x => x.hauteur > -90)/' src/vues/etoiles.js
     ATTENDU="la recherche range les visibles par hauteur" ;;
  357) # La recherche tient compte des accents.
     perl -0pi -e 's/const sansAccent = t => t\.normalize\("NFD"\)\.replace\(\/\[\\u0300-\\u036f\]\/g, ""\)\.toLowerCase\(\);/const sansAccent = t => t.toLowerCase();/' src/vues/etoiles.js
     ATTENDU="la recherche ignore les accents" ;;
  358) # La nébulosité se lit à la mauvaise heure.
     perl -0pi -e 's/const cle = cleHeure\(instant\);/const cle = cleHeure(new Date(instant.getTime() + 864e5 * 400));/' src/vues/etoiles.js
     ATTENDU="la nébulosité prévue se lit à l.heure" ;;
  359) # Le regard s'arrête de nouveau à cinq degrés.
     perl -0pi -e 's/export const HAUT_MIN = -89,/export const HAUT_MIN = 5,/' src/vues/etoiles.js
     ATTENDU="le regard descend jusque sous les pieds" ;;
  360) # Le zoom ne dit plus le champ.
     perl -0pi -e 's/const champ = performance\.now\(\) - champVu < 1500 \?/const champ = false ?/' src/vues/etoiles.js
     ATTENDU="le zoom resserre le champ et le dit" ;;
  361) # La recherche ne sépare plus les deux groupes.
     perl -0pi -e 's/\+ \(cachees\.length \? `<li class="ci-groupe">Sous l.horizon, \$\{cachees\.length\}<\/li>` \+ cachees\.map\(ligne\)\.join\(""\) : ""\)/+ cachees.map(ligne).join("")/' src/vues/etoiles.js
     ATTENDU="la recherche sépare les constellations visibles et celles sous l.horizon" ;;
  362) # La flèche ne dit plus la direction.
     perl -0pi -e 's/cibleNom\.textContent = `\$\{d\[0\]\}, \$\{c\.hauteur/cibleNom.textContent = `\${d[0]} est là\${c.hauteur/' src/vues/etoiles.js
     ATTENDU="une constellation cherchée hors du champ se signale avec sa direction" ;;
  363) # « Y aller » ne bouge plus le regard.
     perl -0pi -e 's/vue\.az = a0 \+ ch\.daz \* e; vue\.haut = h0 \+ dh \* e;/vue.az = a0; vue.haut = h0;/' src/vues/etoiles.js
     ATTENDU="« Y aller » amène le regard sur la constellation cherchée" ;;
  364) # « Oublier » ne retire plus la recherche.
     perl -0pi -e 's/vue\.cible = null; cibleBarre\.hidden = true; redessiner\(\);/redessiner();/' src/vues/etoiles.js
     ATTENDU="« Oublier » retire la recherche" ;;
  365) # La lumière rouge ne s'applique plus.
     perl -0pi -e 's/fe\.classList\.toggle\("ci-rouge", on\);//' src/vues/etoiles.js
     ATTENDU="la lumière rouge passe tout l.écran au rouge" ;;
  366) # Le rail du curseur ne porte plus la nébulosité.
     perl -0pi -e 's/const c = nuagesA\(instantDe\(Math\.round\(\(k \+ 0\.5\) \/ 40 \* pas\)\)\);/const c = null;/' src/vues/etoiles.js
     ATTENDU="le rail du curseur porte la nébulosité de la nuit" ;;
  367) # La lecture ne fait plus défiler la nuit.
     perl -0pi -e 's/curseur\.value = String\(\(Number\(curseur\.value\) \+ 1\) % \(pas \+ 1\)\);/curseur.value = curseur.value;/' src/vues/etoiles.js
     ATTENDU="la lecture fait défiler la nuit" ;;
  368) # L'eau ne se peint plus sous l'horizon.
     perl -0pi -e 's/    ctx\.fillStyle = prof; ctx\.fill\(eau\);\n//' src/voute.js
     ATTENDU="sous l.horizon, une étendue d.eau laisse deviner les étoiles" ;;
  369) # La voûte reprend la densité entière de l'écran.
     perl -0pi -e 's/const dpr = Math\.min\(2, window\.devicePixelRatio \|\| 1\);/const dpr = window.devicePixelRatio || 1;/' src/voute.js
     ATTENDU="toute toile plafonne sa densité à 2" ;;
  370) # L'eau ne tient plus compte du nadir.
     perl -0pi -e 's/    if \(!pn \|\| !dansPolygone\(pn, pts\)\) chemin\.rect\(-10, -10, W \+ 20, H \+ 20\);\n//' src/voute.js
     ATTENDU="l.eau est le côté de l.horizon qui contient le nadir" ;;
  371) # L'inverse de la projection se trompe de sens.
     perl -0pi -e 's/  const x = ux \* r, y = -uy \* r;/  const x = ux * r, y = uy * r;/' src/voute.js
     ATTENDU="l.inverse de la projection rend le point du ciel sous les doigts" ;;
  372) # Le plein écran laisse de nouveau zoomer la page.
     perl -0pi -e 's/background:#070a2c;touch-action:none\}/background:#070a2c}/' styles.css
     ATTENDU="le plein écran ne laisse au navigateur ni pincement ni double toucher" ;;
  373) # Le voile des nuages ne se garde plus.
     perl -0pi -e 's/export function poserVoileCiel\(v\) \{ poser\(\{ voileCiel: v === true \}\); \}/export function poserVoileCiel(v) {}/' src/reglages.js
     ATTENDU="le voile des nuages se coupe d.un bouton et le choix se garde" ;;
  374) # Le pincement redevient proportionnel.
     perl -0pi -e 's/export const PINCE = 0\.7;/export const PINCE = 1;/' src/vues/etoiles.js
     ATTENDU="le pincement est adouci" ;;
  375) # Le bandeau peint de nouveau sous l'eau.
     perl -0pi -e 's/  const sousEau = options\.sousHorizon !== false;/  const sousEau = true;/' src/voute.js
     ATTENDU="le bandeau ne peint rien sous l.eau" ;;
  376) # Le reflet de l'eau redevient une bande horizontale.
     perl -0pi -e 's/      surface\.ligne\.forEach\(\(\[x, y\], i\) => \(i \? ctx\.lineTo\(x, y\) : ctx\.moveTo\(x, y\)\)\);/      ctx.moveTo(-10, surface.haut + 30); ctx.lineTo(1e4, surface.haut + 30);/' src/voute.js
     ATTENDU="vers le zénith, le reflet de l.eau suit l.horizon sans faire de bande" ;;
  377) # Les cumuls d'heures prennent les premières heures au lieu des dernières.
     perl -0pi -e 's/x\[k\]\.slice\(-h\)/x[k].slice(0, h)/' src/passe.js
     ATTENDU="les heures donnent cumuls, plus forte rafale et extrêmes" ;;
  378) # La pluie passée quitte la famille de l'eau.
     perl -0pi -e 's/\{ cle: "pluiepassee", famille: "eau"/{ cle: "pluiepassee", famille: "ciel"/' src/vues/carte-gabarit.js
     ATTENDU="le panneau porte la pluie, la neige, les rafales et les extrêmes passés" ;;
  379) # La nappe passée lit la grille prévue.
     perl -0pi -e 's/n\.source === "passee" \? \(E\.grillePassee && E\.grillePassee\.pas === n\.pas \? E\.grillePassee : null\)/n.source === "passee" ? E.prevueVue/' src/vues/carte-couches.js
     ATTENDU="la pluie passée s.ouvre sur 48 heures" ;;
  380) # Changer de période relit la grille.
     perl -0pi -e 's/  if \(g && t < g\.exp\) return g\.p;\n//' src/passe.js
     ATTENDU="le curseur passé à 72 heures relit la même grille sans requête" ;;
  381) # La rangée « Par-dessus » repasse à trois colonnes.
     perl -0pi -e 's/  display:grid;grid-template-columns:repeat\(4,minmax\(0,1fr\)\);gap:2px;/  display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:2px;/' styles.css
     ATTENDU="toutes les tuiles du panneau se voient d.un coup" ;;
  382) # Les jours comptent le jour présent, à moitié prévu.
     perl -0pi -e 's/x\[k\]\.slice\(0, -1\)\.slice\(-jours\)/x[k].slice(-jours)/' src/passe.js
     ATTENDU="à une semaine, les jours se lisent d.une requête" ;;
  383) # Une réponse longue arrivée en dernier prend la place de la période choisie.
     perl -0pi -e 's/if \(!cv\.isConnected \|\| Reglages\.periodePasse\(\) !== pas\) return;/if (!cv.isConnected) return;/' src/vues/carte-couches.js
     ATTENDU="un curseur glissé vite garde la dernière période choisie" ;;
  384) # Un appui sur le curseur replie la légende.
     perl -0pi -e 's/el\.closest\("\.ca-periode"\)\.addEventListener\("click", e => e\.stopPropagation\(\)\);//' src/vues/carte-couches.js
     ATTENDU="le curseur passé à 72 heures relit la même grille sans requête et ne replie pas la légende" ;;
  385) # Le choix du plus bas ne change pas le champ peint.
     perl -0pi -e 's/n\.champ = extreme;/n.champ = "chaud";/' src/vues/carte-gabarit.js
     ATTENDU="les extrêmes passent du plus haut au plus bas" ;;
  386) # L'ancien choix de la pluie des 72 heures se perd.
     perl -0pi -e 's/if \(ANCIENNES\[etat\.nappe\]\) etat/if (false) etat/' src/reglages.js
     ATTENDU="la pluie des 72 heures choisie en version 179" ;;
  387) # La grille lâche oublie le bord est.
     perl -0pi -e 's/Math\.round\(k \* \(n - 1\) \/ \(m - 1\)\)/Math.min(2 * k, n - 2)/' src/passe.js
     ATTENDU="les jours se lisent sur 110 points" ;;
  388) # La plage des feux commence un jour trop tôt.
     perl -0pi -e 's/jourDe\(fin - \(n - 1\) \* 86400000\)/jourDe(fin - n * 86400000)/' src/feux.js
     ATTENDU="la couche demande au départ sept jours, jusqu.au jour même" ;;
  389) # Les surfaces brûlées ne se demandent plus.
     perl -0pi -e 's/for \(const couche of \[BRULE, COUCHE\]\)/for (const couche of [COUCHE])/' src/feux.js
     ATTENDU="les tuiles se demandent en projection de Mercator, foyers et surfaces brûlées" ;;
  390) # Le curseur des feux ne règle pas la période peinte.
     perl -0pi -e 's/Feux\.pasDe\(Reglages\.periodeFeux\(\)\)\.jours\);/2);/' src/vues/carte-couches.js
     ATTENDU="le curseur des feux demande trois mois en une plage" ;;
  391) # L'échelle reste celle d'une journée quelle que soit la période.
     perl -0pi -e 's/n\.arrets = ECHELLES_PASSE\[n\.champ\]\[pas\.cle\];/n.arrets = ECHELLES_PASSE[n.champ]["24h"];/' src/vues/carte-gabarit.js
     ATTENDU="à 30 jours, la même lecture des jours sert, l.échelle s.élargit" ;;
  392) # La neige passée peint la pluie.
     perl -0pi -e 's/n\.champ = pluie \? "pluie" : "neige";/n.champ = "pluie";/' src/vues/carte-gabarit.js
     ATTENDU="la neige passée suit la même période" ;;
  393) # La rafale passée devient une somme.
     perl -0pi -e 's/g\.rafales\[i\] = plus\(de\("wind_gusts_10m"\)\);/g.rafales[i] = somme(de("wind_gusts_10m"));/' src/passe.js
     ATTENDU="les heures donnent cumuls, plus forte rafale" ;;
  394) # Les foyers gardent la couleur d'âge du service.
     perl -0pi -e 's/ctx\.drawImage\(e\.peinte \|\| e\.img,/ctx.drawImage(e.img,/' src/feux.js
     ATTENDU="sur trois mois, les foyers restent du rouge de la légende" ;;
  395) # Les foyers d'une période longue restent pleins.
     perl -0pi -e 's/ctx\.globalAlpha = couche === COUCHE \? opaciteFoyers\(n\) : 1;/ctx.globalAlpha = 1;/' src/feux.js
     ATTENDU="sur trois mois, les foyers restent du rouge de la légende" ;;
  396) # Les surfaces brûlées gardent le rouge du service.
     perl -0pi -e 's/e\.peinte = teindre\(e\.img, couche === COUCHE \? TEINTE : TEINTE_BRULE\);/e.peinte = couche === COUCHE ? teindre(e.img, TEINTE) : null;/' src/feux.js
     ATTENDU="sur trois mois, les foyers restent du rouge de la légende" ;;
  397) # La couche des feux s'ouvre encore sur deux jours.
     perl -0pi -e 's/etat\.periodefeux : "7j"\);/etat.periodefeux : "2j");/' src/reglages.js
     ATTENDU="la couche demande au départ sept jours, jusqu.au jour même" ;;
  398) # La suite ne demande que le choix automatique.
     perl -0pi -e 's/&models=\$\{MODELES\.join\(","\)\}//' src/pluieproche.js
     ATTENDU="la suite lit six modèles en une requête" ;;
  399) # Un seul modèle suffit à dire la pluie.
     perl -0pi -e 's/export const MAJORITE = 0\.5;/export const MAJORITE = 0.01;/' src/pluieproche.js
     ATTENDU="une pluie qu.une minorité des modèles voit se marque possible" ;;
  400) # La force prend le plus fort des modèles au lieu de la médiane.
     perl -0pi -e 's/const taux = mediane\(mouilles\) \* parHeure;/const taux = Math.max(...mouilles) * parHeure;/' src/pluieproche.js
     ATTENDU="la pluie se lit à la majorité des modèles" ;;
  401) # L'encart tait l'accord des modèles.
     perl -0pi -e 's/const dapres = ev\.total > 1 \?/const dapres = false ?/' src/pluieproche.js
     ATTENDU="une pluie que la moitié des modèles voit se dit avec l.accord" ;;
  402) # Une pluie de faible accord se peint pleine.
     perl -0pi -e 's/poser\(radar \? "modele" : "eau", x\.i, de, a, part !== null && part < 0\.75\);/poser(radar ? "modele" : "eau", x.i, de, a, false);/' src/app.js
     ATTENDU="une pluie que la moitié des modèles voit se dit avec l.accord et se peint plus pâle" ;;
  403) # La pluie possible ne se marque pas.
     perl -0pi -e 's/if \(!pluie\) \{ poser\("possible", 0, de, a\); return; \}/if (!pluie) return;/' src/app.js
     ATTENDU="une pluie qu.une minorité des modèles voit se marque possible" ;;
  404) # Un modèle sans valeur compte comme sec.
     perl -0pi -e 's/const vals = colonnes\.map\(c => c\[k\]\)\.filter\(Number\.isFinite\);/const vals = colonnes.map(c => c[k] ?? 0);/' src/pluieproche.js
     ATTENDU="la pluie se lit à la majorité des modèles" ;;
  405) # Un pixel transparent se lit comme une pluie.
     perl -0pi -e 's/  if \(a < 16\) return null;\n  let bon = null, ecart = Infinity;/  let bon = null, ecart = Infinity;/' src/deplacement.js
     ATTENDU="la couleur du radar se lit en dBZ" ;;
  406) # La pluie modérée disparaît des classes du radar.
     perl -0pi -e 's/z < 29 \? 2 : z < 37 \? 3 : 4\)/z < 37 ? 2 : 4)/' src/deplacement.js
     ATTENDU="la couleur du radar se lit en dBZ" ;;
  407) # Le profil lit l'aval au lieu de l'amont.
     perl -0pi -e 's/const cx = px - vx \* tau, cy = py - vy \* tau;/const cx = px + vx * tau, cy = py + vy * tau;/' src/deplacement.js
     ATTENDU="le profil pousse la dernière image" ;;
  408) # Le profil invente du sec au delà du bord de la tuile.
     perl -0pi -e 's/    if \(dehors\) break;\n    mouilles\.sort/    if (dehors) { out.push(0); continue; }\n    mouilles.sort/' src/deplacement.js
     ATTENDU="le profil pousse la dernière image" ;;
  409) # Le déplacement compte pleinement jusqu'au bout.
     perl -0pi -e 's/Math\.max\(0, Math\.min\(1, \(FONDU\.nul - minutes\) \/ \(FONDU\.nul - FONDU\.plein\)\)\)/(minutes < FONDU.nul ? 1 : 0)/' src/pluieproche.js
     ATTENDU="le déplacement compte pleinement jusqu.à une heure" ;;
  410) # La mesure ne rend pas le profil.
     perl -0pi -e 's/profil: profilDe\(db, px, py, bon\.dx, bon\.dy, minutes\)/profil: []/' src/deplacement.js
     ATTENDU="la mesure rend le profil" ;;
  411) # L'accueil ne fond pas le déplacement dans la suite.
     perl -0pi -e 's/const l = Pluie\.avecDeplacement\(pluieProche, deplacement, maintenant\);/const l = pluieProche;/' src/app.js
     ATTENDU="le ruban fond le déplacement dans la suite" ;;
  412) # Une pluie apportée par le déplacement se dit venue des modèles.
     perl -0pi -e 's/  if \(ev\.radar\) \{/  if (false) {/' src/pluieproche.js
     ATTENDU="une pluie apportée par le déplacement le dit" ;;
  413) # La mesure ne part que sur une pluie annoncée.
     perl -0pi -e 's/!\(Pluie\.annonce\(pluieProche\) \|\| indice\)/!Pluie.annonce(pluieProche)/' src/app.js
     ATTENDU="un seul modèle qui voit de la pluie fait partir la mesure" ;;
  414) # La piste n'a pas d'images poussées.
     perl -0pi -e 's/for \(let k = 1; k <= POUSSEES; k\+\+\)/for (let k = 1; k <= 0; k++)/' src/vues/carte-chronologie.js
     ATTENDU="sans image extrapolée la chronologie s.ouvre sur maintenant" ;;
  415) # L'image poussée se pose sans décalage.
     perl -0pi -e 's/const x = t\.px - marge \+ sx, y = t\.py - marge \+ sy;/const x = t.px - marge, y = t.py - marge;/' src/radar.js
     ATTENDU="l.image poussée se pose décalée" ;;
  416) # L'image poussée ne prend rien d'au delà du bord.
     perl -0pi -e 's/const marge = Math\.min\(Math\.max\(Math\.abs\(sx\), Math\.abs\(sy\)\), 1\.5 \* Math\.max\(l, h\)\);/const marge = 0;/' src/radar.js
     ATTENDU="l.image poussée se pose décalée" ;;
  417) # Les images poussées ne se fondent pas dans la pluie prévue.
     perl -0pi -e 's/if \(\(c\.prevue \|\| c\.pousse\) && !E\.prevue\) E\.lirePrevue\?\.\(\);/if (c.prevue \&\& !E.prevue) E.lirePrevue?.();/' src/vues/carte-chronologie.js
     ATTENDU="les images poussées suivent la dernière observée" ;;
  418) # Le déplacement de la carte se mesure d'abord sur une tuile voisine.
     perl -0pi -e 's/\[\[0, 0\], \[-1, 0\], \[1, 0\], \[0, -1\], \[0, 1\]\]/[[-1, 0], [0, 0], [1, 0], [0, -1], [0, 1]]/' src/deplacement.js
     ATTENDU="l.ouverture ne charge qu.une image" ;;
  419) # La piste de la carte ignore PIAF malgré la clé.
     perl -0pi -e 's/if \(radar\.length && Piaf\.actif\(\) && /if (false \&\& radar.length \&\& Piaf.actif() \&\& /' src/vues/carte-chronologie.js
     ATTENDU="avec la clé, la piste porte les échéances de PIAF" ;;
  420) # Une échéance de PIAF ne se peint pas.
     perl -0pi -e 's/if \(cadre\?\.piaf\) return Piaf\.peindre\(c, v, l, h, cadre\.t, \(\) => E\.revoir\(\)\);/if (cadre?.piaf) return 0;/' src/vues/carte-chronologie.js
     ATTENDU="une échéance de PIAF se peint sur la carte" ;;
  421) # L'accueil garde la suite des modèles malgré PIAF.
     perl -0pi -e 's/  if \(d && piaf\) d\.suite = suitePiaf\(piaf, finDe\(d\.pas\)\);\n//' src/pluieproche.js
     ATTENDU="avec la clé, l.encart annonce la pluie que PIAF prévoit" ;;
  422) # L'encart ne dit pas que la pluie vient de PIAF.
     perl -0pi -e 's/  if \(ev\.piaf\) return "d.après la prévision immédiate de Météo-France";\n//' src/pluieproche.js
     ATTENDU="avec la clé, l.encart annonce la pluie que PIAF prévoit" ;;
  423) # Le TIFF ne se lit que sur sa première bande.
     perl -0pi -e 's/for \(let s = 0; s < tags\[273\]\.length && k < valeurs\.length; s\+\+\)/for (let s = 0; s < 1 \&\& k < valeurs.length; s++)/' src/piaf.js
     ATTENDU="le TIFF du service se lit" ;;
  424) # Le compteur laisse tout partir.
     perl -0pi -e 's/export const PAR_MINUTE = 45;/export const PAR_MINUTE = 1000;/' src/piaf.js
     ATTENDU="le compteur laisse partir quarante-cinq requêtes" ;;
  425) # La clé saisie ne se garde pas.
     perl -0pi -e 's/export function poserClePiaf\(v\) \{ poser\(\{ clepiaf: /export function poserClePiaf(v) { poser({ clepiaf: null \&\& /' src/reglages.js
     ATTENDU="la clé se saisit dans les réglages" ;;
  426) # Le point se demande sans la clé.
     perl -0pi -e 's/\$\{avecCle\(WCS, cle\)\}&service=WCS/\${WCS}?service=WCS/' src/piaf.js
     ATTENDU="avec la clé, l.encart annonce la pluie que PIAF prévoit" ;;
  427) # La politique de la page ne permet pas le service de PIAF.
     perl -0pi -e 's/ https:\/\/view\.eumetsat\.int https:\/\/api\.meteofrance\.fr; worker-src/ https:\/\/view.eumetsat.int; worker-src/' index.html
     ATTENDU="avec la clé, l.encart annonce la pluie que PIAF prévoit" ;;
  428) # La clé de l'image de carte passe en dernière place.
     perl -0pi -e 's/\$\{avecCle\(WMS, cle\)\}&service=WMS/\${WMS}?service=WMS/; s/&time=\$\{iso\(t\)\}`;/\&time=\${iso(t)}\&apikey=\${encodeURIComponent(cle || "")}`;/' src/piaf.js
     ATTENDU="une échéance de PIAF se peint sur la carte" ;;
  429) # La station se choisit sans regarder l'altitude.
     perl -0pi -e 's/    if \(Number\.isFinite\(altitude\) && Number\.isFinite\(alt\) && Math\.abs\(alt - altitude\) > ECART_ALTITUDE\) continue;\n//' src/observations.js
     ATTENDU="la station retenue est la plus proche" ;;
  430) # La station se choisit à n'importe quelle distance.
     perl -0pi -e 's/    if \(d > DISTANCE_MAX\) continue;\n//' src/observations.js
     ATTENDU="la station retenue est la plus proche" ;;
  431) # La température reste en kelvins.
     perl -0pi -e 's/Math\.round\(\(x\.t - 273\.15\) \* 10\) \/ 10/Math.round(x.t * 10) \/ 10/' src/observations.js
     ATTENDU="le paquet se lit en degrés" ;;
  432) # L'heure de la mesure reste en UTC.
     perl -0pi -e 's/const h = cleHeure\(new Date\(x\.validity_time\)\)\.slice\(0, 13\);/const h = x.validity_time.slice(0, 13);/' src/observations.js
     ATTENDU="le paquet se lit en degrés et à l.heure de Paris" ;;
  433) # Le journal ne reçoit pas les mesures.
     perl -0pi -e 's/if \(o\) Justesse\.releverStation\(o, Justesse\.lieuDe\(g\.lat, g\.lon\)\);/if (false) Justesse.releverStation(o, Justesse.lieuDe(g.lat, g.lon));/' src/app.js
     ATTENDU="avec la clé, les lignes du journal reçoivent la mesure" ;;
  434) # La justesse ignore les mesures des stations.
     perl -0pi -e 's/const vrai = l => \(Number\.isFinite\(l\.o\) \? l\.o : l\.r\);/const vrai = l => l.r;/' src/justesse.js
     ATTENDU="les réglages disent la fin de la clé, la station et la justesse mesurée" ;;
  435) # La pluie se dit toujours juste.
     perl -0pi -e 's/pl\.filter\(l => \(l\.mm >= SEUIL_PLUIE\) === \(l\.ro >= SEUIL_PLUIE\)\)/pl.filter(l => true)/' src/justesse.js
     ATTENDU="les réglages disent la fin de la clé, la station et la justesse mesurée" ;;
  436) # Le rappel de la clé ne vient que trois jours avant.
     perl -0pi -e 's/export const RAPPEL_CLE = 30 \* 86400000;/export const RAPPEL_CLE = 3 * 86400000;/' src/reglages.js
     ATTENDU="la clé qui expire dans le mois se signale" ;;
  437) # Les échéances de la météo des forêts se décalent d'un jour.
     perl -0pi -e 's/if \(jour === jourDe\(carte\.ref, 1\)\) return d\.j1;/if (jour === jourDe(carte.ref, 0)) return d.j1;/' src/foret.js
     ATTENDU="la carte se lit par département" ;;
  438) # Un département à un chiffre ne se retrouve pas.
     perl -0pi -e 's/return \/\^\\d\$\/\.test\(s\) \? `0\$\{s\}` : s;/return s;/' src/foret.js
     ATTENDU="la carte se lit par département" ;;
  439) # Le danger élevé ne se dit pas, seul le très élevé.
     perl -0pi -e 's/if \(!\(n >= 3\)\) return null;/if (!(n >= 4)) return null;/' src/app.js
     ATTENDU="le danger d.incendie élevé se dit aujourd.hui" ;;
  440) # Le danger de demain ne se dit pas.
     perl -0pi -e 's/      \.\.\.\(foret && depForet \? \[danger\(cleJour\(new Date\(Date\.now\(\) \+ 86400000\)\), "demain"\)\]\.filter\(Boolean\) : \[\]\),\n//' src/app.js
     ATTENDU="le danger d.incendie élevé se dit aujourd.hui et le très élevé demain" ;;
  441) # La tuile du danger d'incendie paraît sans clé.
     perl -0pi -e 's/\(!n\.cleRequise \|\| Reglages\.clePiaf\(\)\)/true/' src/vues/carte-gabarit.js
     ATTENDU="sans clé, la météo des forêts ne se demande pas et sa tuile ne paraît pas" ;;
  442) # Le danger d'incendie prend la palette des restrictions d'eau.
     perl -0pi -e 's/foretNiveaux, \{ palette: "vf" \}/foretNiveaux, { palette: "ve" }/' src/vues/carte-couches.js
     ATTENDU="chaque département se teinte de son niveau du jour" ;;
  443) # Une carte hors saison se dit du jour.
     perl -0pi -e 's/dit: `le \$\{d\}, hors saison`/dit: "aujourd.hui"/' src/foret.js
     ATTENDU="hors saison, l.accueil se tait et la carte dit la date" ;;
  444) # Le risque au-dessus de l'altitude limite se perd.
     perl -0pi -e 's/risque2: nombre\(r\?\.getAttribute\("RISQUE2"\)\)/risque2: null/' src/avalanche.js
     ATTENDU="le bulletin se lit" ;;
  445) # Le message de fin de saison se lit comme un bulletin vide.
     perl -0pi -e 's/if \(racine\.nodeName === "message"\) return \{ horsSaison: true, message: racine\.textContent\.trim\(\) \};/if (racine.nodeName === "message") return null;/' src/avalanche.js
     ATTENDU="hors saison, le message du service se lit comme tel" ;;
  446) # Le risque se dit sans sa limite d'altitude.
     perl -0pi -e 's/if \(b\.altitude\) return `Risque \$\{n2\} au-dessus de \$\{b\.altitude\} m, \$\{n1\} plus bas`;//' src/avalanche.js
     ATTENDU="le risque et les pentes se disent en mots" ;;
  447) # Une station se range dans le premier massif venu.
     perl -0pi -e 's/\(liste \|\| \[\]\)\.find\(m => m\.anneaux\.some\(a => dedans\(a, lon, lat\)\)\) \|\| null/(liste || [])[0] || null/' src/avalanche.js
     ATTENDU="une station se range dans le massif qui la contient" ;;
  448) # Le bulletin d'un massif se demande pour chaque station.
     perl -0pi -e 's/if \(m && !vus\.has\(m\.code\)\) vus\.set\(m\.code, m\);/if (m) vus.set(`\${m.code}-\${s.nom}`, m);/' src/avalanche.js
     ATTENDU="avec la clé, la feuille de la neige porte le bulletin du massif des stations, une fois" ;;
  449) # Un risque marqué remonte à l'accueil.
     perl -0pi -e 's/!m\.b\.horsSaison && m\.b\.maxi >= 4/!m.b.horsSaison \&\& m.b.maxi >= 3/' src/avalanche.js
     ATTENDU="un risque marqué ne remonte pas à l.accueil" ;;
  450) # Hors saison, la feuille ne dit rien.
     perl -0pi -e 's/  if \(hors\) \{/  if (false) {/' src/vues/loisirs.js
     ATTENDU="hors saison, la feuille dit que les bulletins reprennent" ;;
  451) # Le cap de l'iPhone se lit à l'envers.
     perl -0pi -e 's/\(Number\.isFinite\(cap\) \? 360 - cap : alpha\)/(Number.isFinite(cap) ? cap : alpha)/' src/vues/etoiles.js
     ATTENDU="le regard suit le dos du téléphone" ;;
  452) # Le regard suit l'écran au lieu du dos du téléphone.
     perl -0pi -e 's/haut = -cB \* cG;/haut = cB * cG;/' src/vues/etoiles.js
     ATTENDU="le regard suit le dos du téléphone" ;;
  453) # Le lissage fait le tour par le long chemin.
     perl -0pi -e 's/const daz = \(\(cible\.az - vue\.az \+ 540\) % 360\) - 180;\n  return \{ az: \(vue\.az/const daz = cible.az - vue.az;\n  return { az: (vue.az/' src/vues/etoiles.js
     ATTENDU="le lissage prend le plus court chemin" ;;
  454) # Un doigt sur le ciel n'éteint pas la visée.
     perl -0pi -e 's/        pe\.addEventListener\("pointerdown", \(\) => \{ if \(vise && doigts\.size === 0\) arreterVisee\(\); \}, \{ capture: true \}\);\n//' src/vues/etoiles.js
     ATTENDU="un doigt sur le ciel reprend la main" ;;
  455) # Un téléphone muet garde la visée allumée.
     perl -0pi -e 's/if \(vise && !mesuree\) arreterVisee\(/if (false) arreterVisee(/' src/vues/etoiles.js
     ATTENDU="un téléphone qui ne donne pas son orientation le dit" ;;
  456) # Un refus de l'autorisation passe inaperçu.
     perl -0pi -e 's/else arreterVisee\("L.accès à l.orientation est refusé ; il s.autorise dans les réglages de Safari\."\);/else arreterVisee();/' src/vues/etoiles.js
     ATTENDU="un refus de l.autorisation se dit" ;;
  457) # Le bouton de visée paraît sur un ordinateur.
     perl -0pi -e 's/ && matchMedia\("\(pointer: coarse\)"\)\.matches//' src/vues/etoiles.js
     ATTENDU="sur un ordinateur, le bouton de visée ne paraît pas" ;;
  458) # La direction regardée reste sur la ligne des boutons.
     perl -0pi -e 's/\.ci-haut\{flex-wrap:wrap;justify-content:flex-end;row-gap:6px\}/.ci-haut{justify-content:flex-end;row-gap:6px}/' styles.css
     ATTENDU="la direction regardée s.écrit en entier" ;;
  459) # Les détails des risques passent pour des familles.
     perl -0pi -e 's/if \(num\.length <= 2\) familles\.push/if (true) familles.push/' src/risques.js
     ATTENDU="les risques se lisent par familles" ;;
  460) # Les arrêtés se rangent du plus ancien.
     perl -0pi -e 's/\.sort\(\(a, b\) => b\.debut\.localeCompare\(a\.debut\)\)/.sort((a, b) => a.debut.localeCompare(b.debut))/' src/risques.js
     ATTENDU="les risques se lisent par familles" ;;
  461) # La zone sismique 4 se perd.
     perl -0pi -e 's/return z >= 1 && z <= 5 \? z : null; \};\nexport const lireRadon/return z >= 5 \&\& z <= 5 ? z : null; };\nexport const lireRadon/' src/risques.js
     ATTENDU="les risques se lisent par familles" ;;
  462) # Chaque dessin de l'accueil relance la lecture des risques.
     perl -0pi -e 's/  if \(!enCours\.has\(cleLieu\)\) enCours\.set/  enCours.set/' src/risques.js
     ATTENDU="une porte de l.accueil mène aux risques" ;;
  463) # L'argile se demande la latitude en premier.
     perl -0pi -e 's/rga\?latlon=\$\{envoi\(g\.lon\)\},\$\{envoi\(g\.lat\)\}/rga?latlon=\${envoi(g.lat)},\${envoi(g.lon)}/' src/risques.js
     ATTENDU="une porte de l.accueil mène aux risques" ;;
  464) # La politique de la page ne permet pas Géorisques.
     perl -0pi -e 's/ https:\/\/georisques\.gouv\.fr; worker-src/; worker-src/' index.html
     ATTENDU="une porte de l.accueil mène aux risques" ;;
  465) # La porte des risques manque à l'accueil.
     perl -0pi -e 's/data-feuille="risques"/data-feuille="climat"/' src/app.js
     ATTENDU="une porte de l.accueil mène aux risques" ;;
  466) # Le résumé dit deux fois le séisme.
     perl -0pi -e 's/\.filter\(x => !\(d\.seisme && x\.num === "13"\)\)//' src/risques.js
     ATTENDU="les risques se lisent par familles" ;;
  467) # La mesure du moment reste en kelvins.
     perl -0pi -e 's/return \{ t: Math\.round\(\(x\.t - 273\.15\) \* 10\) \/ 10, rr:/return { t: Math.round(x.t * 10) \/ 10, rr:/' src/observations.js
     ATTENDU="la dernière mesure de la station se dit sous la température" ;;
  468) # Une mesure ancienne se montre encore.
     perl -0pi -e 's/if \(!\(age >= 0\) \|\| age > AGE_MAX\) return null;/if (!(age >= 0)) return null;/' src/observations.js
     ATTENDU="la mesure se nomme et se date en mots" ;;
  469) # L'accueil ne lit pas la mesure du moment.
     perl -0pi -e 's/  if \(r\) lireMesure\(g, r\);\n//' src/app.js
     ATTENDU="la dernière mesure de la station se dit sous la température" ;;
  470) # Les petits mots du nom de la station prennent une capitale.
     perl -0pi -e 's/\(k\+\+ && PETITS\.has\(m\) \?/(false ?/' src/observations.js
     ATTENDU="la mesure se nomme et se date en mots" ;;
  471) # L'avis de mise à jour ne se pose pas.
     perl -0pi -e 's/  versionPlusRecente = v;\n  poserAvisMaj\(\);/  versionPlusRecente = v;\n  rendre();/' src/app.js
     ATTENDU="une version plus récente publiée fait paraître l.offre de recharger" ;;
  472) # La croix ne retient pas la version écartée.
     perl -0pi -e 's/\{ avisFerme = versionPlusRecente; el\.hidden = true; \}/{ el.hidden = true; }/' src/app.js
     ATTENDU="la croix ferme l.offre jusqu.à la version suivante" ;;
  473) # L'avis perd sa place au-dessus des onglets.
     perl -0pi -e 's/  bottom:calc\(var\(--bas\) \+ 74px\);z-index:80;margin:0;/  z-index:80;margin:0;/' styles.css
     ATTENDU="une version plus récente publiée fait paraître l.offre de recharger, devant tout" ;;
  474) # La restriction d'eau revient parmi les conseils du jour.
     perl -0pi -e 's/    const ez = Eau\.etatEau\(Reglages\.lire\(\)\);\n/    const ez = Eau.etatEau(Reglages.lire());\n    if (ez?.restriction?.rang >= 2) lJour.push({ i: "robinet", g: 4, d: "feuille:eau", t: `Restriction d\x27eau : \${ez.restriction.niveau.toLowerCase()}.` });\n/' src/app.js
     ATTENDU="la porte de l.eau, au-dessus des risques" ;;
  475) # La porte de l'eau passe sous celle des risques.
     perl -0pi -e 's/(      \+ `<button type="button" class="carte rangee porte porte-large porte-eau" data-feuille="eau">`\n.*?\n.*?\n      \+ chevron \+ `<\/button>`\n)(.*?porte-risques.*?\n.*?\n.*?\n      \+ chevron \+ `<\/button>`\n)/$2$1/s' src/app.js
     ATTENDU="la porte de l.eau, au-dessus des risques" ;;
  476) # La table des moments devient le choix par défaut.
     perl -0pi -e 's/\(etat\.heuresaccueil === "moments" \? "moments" : "bande"\)/(etat.heuresaccueil === "bande" ? "bande" : "moments")/' src/reglages.js
     ATTENDU="par défaut, l.accueil montre la bande" ;;
  477) # Le réglage des moments ne change rien à l'accueil.
     perl -0pi -e 's/\(Reglages\.heuresAccueil\(\) === "moments" && s/(false \&\& s/' src/app.js
     ATTENDU="avec le réglage, la table des moments remplace la bande" ;;
  478) # Le choix des réglages ne se garde pas.
     perl -0pi -e 's/          Reglages\.poserHeuresAccueil\(b\.dataset\.heuresAccueil\);\n//' src/vues/feuilles.js
     ATTENDU="le choix des prochaines heures se fait dans les réglages" ;;
  479) # La jauge de l'air remplit une case de moins.
     perl -0pi -e 's/jauge: \{ k: n\.rang \+ 1, teintes: TEINTES_AIR/jauge: { k: n.rang, teintes: TEINTES_AIR/' src/app.js
     ATTENDU="les portes portent leurs indicateurs" ;;
  480) # La pastille de l'activité perd sa teinte.
     perl -0pi -e 's/    out\.ind\.activites = \{ ton: "bon" \};\n//' src/app.js
     ATTENDU="les portes portent leurs indicateurs" ;;
  481) # La jauge de l'eau compte un niveau de moins.
     perl -0pi -e 's/k: Math\.min\(4, rangEau\)/k: Math.min(4, rangEau) - 1/' src/app.js
     ATTENDU="la porte de l.eau, au-dessus des risques, dit la restriction et la nappe, avec sa jauge" ;;
  482) # La jauge des risques compte une zone de moins.
     perl -0pi -e 's/jauge: \{ k: d\.seisme, /jauge: { k: d.seisme - 1, /' src/app.js
     ATTENDU="la porte des risques porte la jauge de la zone sismique" ;;
  483) # Le curseur du climat remplit les cases jusqu'à la sienne.
     perl -0pi -e 's/\(j\.curseur \? i === j\.k - 1 : i < j\.k\)/(i < j.k)/' src/app.js
     ATTENDU="la porte du climat place un curseur de cinq cases" ;;
  484) # Le curseur du climat se décale d'une case.
     perl -0pi -e 's/const caseClimat = p => \(/const caseClimat = p => 1 + (/' src/app.js
     ATTENDU="la porte du climat place un curseur de cinq cases" ;;
  485) # La pastille perd son fond teinté.
     perl -0pi -e 's/  background:color-mix\(in srgb, var\(--ton\) 16%, transparent\);\n//' styles.css
     ATTENDU="les portes portent leurs indicateurs" ;;
  486) # Les prévisions passées restent en temps universel.
     perl -0pi -e 's/cleHeure\(new Date\(`\$\{t\}:00Z`\)\)/cleHeure(new Date(`\${t}:00`))/' src/justesse.js
     ATTENDU="les prévisions passées se rangent à l.heure de Paris" ;;
  487) # La station est ignorée par la justesse récente.
     perl -0pi -e 's/const station = !!mesures && Object/const station = false \&\& !!mesures \&\& Object/' src/justesse.js
     ATTENDU="avec la clé, la justesse récente du lieu se juge sur la station" ;;
  488) # La pluie se juge aussi sur les heures sèches.
     perl -0pi -e 's/if \(a \|\| b\) pl\.push\(a === b\);/pl.push(a === b);/' src/justesse.js
     ATTENDU="avec la clé, la justesse récente du lieu se juge sur la station" ;;
  489) # Le service muet ne se dit pas.
     perl -0pi -e 's/if \(!b\) return `<p class="note">Justesse récente non lue : le service ne répond pas\.<\/p>`;/if (!b) return "";/' src/vues/feuilles.js
     ATTENDU="sans réponse du service, la justesse récente le dit" ;;
  490) # Le biais change de signe.
     perl -0pi -e 's/d\.push\(f\.t\[n\] - v\.t\)/d.push(v.t - f.t[n])/' src/justesse.js
     ATTENDU="sans clé, la justesse récente du lieu se juge sur le relevé" ;;
  491) # La mesure ne cale plus la confiance de la semaine.
     perl -0pi -e 's/const cale = accordMesure \&\& /const cale = false \&\& accordMesure \&\& /' src/vues/avenir.js
     ATTENDU="la semaine dit la justesse mesurée ici et cale sa confiance" ;;
  492) # L'écart mesuré se convertit avec un facteur moitié.
     perl -0pi -e 's/export const FACTEUR_ETENDUE = 3\.2;/export const FACTEUR_ETENDUE = 1.6;/' src/justesse.js
     ATTENDU="la semaine dit la justesse mesurée ici et cale sa confiance" ;;
  493) # La justesse mesurée ne se dit plus au-dessus de la liste.
     perl -0pi -e 's/if \(!e\.length\) return "";/return "";/' src/vues/avenir.js
     ATTENDU="la semaine dit la justesse mesurée ici et cale sa confiance" ;;
  494) # La confiance abaissée ne dit pas l'écart mesuré.
     perl -0pi -e 's/ s.est écartée ici de `/ a manqué de `/' src/vues/avenir.js
     ATTENDU="la semaine dit la justesse mesurée ici et cale sa confiance" ;;
  495) # La liste des lieux garde l'aperçu général pour le lieu affiché.
     perl -0pi -e 's/return recouvrir\(await apercusLus\(lieux\)\);/return apercusLus(lieux);/' src/previsions.js
     ATTENDU="la liste des lieux reprend la température et les bornes de l.accueil" ;;
  496) # La tuile de la pluie ignore la pluie de l'heure.
     perl -0pi -e 's/      pluieHeure\n        \? \["Pluie"/      false\n        ? ["Pluie"/' src/app.js
     ATTENDU="une pluie annoncée dans l.heure se dit dans la tuile" ;;
  497) # Le ciel du moment ignore l'averse en cours.
     perl -0pi -e 's/if \(!s \|\| !ph\?\.proche \|\| /if (true || /' src/app.js
     ATTENDU="une pluie en cours se dit dans le ciel du moment" ;;
  498) # La journée oublie la couverture nuageuse.
     perl -0pi -e 's/    nua: maxDe\("cloud_cover"\),\n//' src/previsions.js
     ATTENDU="la tuile du ciel porte sa couverture" ;;
  499) # La porte de l'air perd la pastille du pollen.
     perl -0pi -e 's/pollen: pol \? \{ texte/pollen: false \&\& pol ? { texte/' src/app.js
     ATTENDU="la tuile du ciel porte sa couverture, la porte de l.air son pollen" ;;
  500) # Une tuile sans valeur s'affiche.
     perl -0pi -e 's/\]\.filter\(x => x\[1\] !== "—"\) : \[\];/] : [];/' src/app.js
     ATTENDU="une valeur absente de la source ne s.écrit pas zéro" ;;
  501) # L'accueil compact garde les tuiles dehors.
     perl -0pi -e 's/\+ \(compact \|\| large \? "" : tuilesHTML\), true\);/+ tuilesHTML, true);/' src/app.js
     ATTENDU="l.accueil compact montre les mesures en petit" ;;
  502) # Le choix de la présentation ne se garde pas.
     perl -0pi -e 's/          Reglages\.poserAccueilCompact\(b\.dataset\.presentation\);\n//' src/vues/feuilles.js
     ATTENDU="la présentation de l.accueil se choisit dans les réglages" ;;
  503) # La présentation ne paraît plus au premier lancement.
     perl -0pi -e 's/"Choisir une commune", "Utiliser ma position"\) \+ presentationHTML\(\),/"Choisir une commune", "Utiliser ma position"),/' src/app.js
     ATTENDU="au premier lancement, l.écran de bienvenue" ;;
  504) # Le geste d'installation ignore l'iPhone.
     perl -0pi -e 's/if \(\/iPhone\|iPad\|iPod\/\.test\(ua\)/if (false/' src/vues/bienvenue.js
     ATTENDU="le geste d.installation suit le système" ;;
  505) # La présentation ne se rouvre plus depuis les réglages.
     perl -0pi -e 's/,\n  bienvenue: vueBienvenue \};/ };/' src/app.js
     ATTENDU="la présentation se rouvre depuis les réglages" ;;
  506) # La croix ne ferme que la feuille du dessus.
     perl -0pi -e 's/function fermerTout\(\) \{\n  pile\.length = 0;\n/function fermerTout() {\n/' src/app.js
     ATTENDU="une feuille ouverte sur une autre se ferme" ;;
  507) # Le retour du système ne remet pas l'entrée d'historique.
     perl -0pi -e 's/if \(pile\.length\) \{ retour\(\); history\.pushState\(\{ feuille: true \}, ""\); \}/if (pile.length) { retour(); }/' src/app.js
     ATTENDU="une feuille ouverte sur une autre se ferme" ;;
  508) # L'orage n'est plus un danger.
     perl -0pi -e 's/if \(x\.i === "orage" \|\| x\.i === "alerte"\) return "danger";/if (x.i === "alerte") return "danger";/' src/conseils.js
     ATTENDU="la teinte d.un conseil suit sa gravité" ;;
  509) # Le filet perd sa teinte.
     perl -0pi -e 's/\.cj-gene\{--cj-ton:var\(--v2\)\}/.cj-gene{--cj-ton:var(--accent)}/' styles.css
     ATTENDU="un conseil porte un filet de la teinte de sa gravité" ;;
  510) # Le chevron revient.
     perl -0pi -e 's/      \+ tete \+ `<\/button>`;/      + tete + ico("chevron_bas", "cj-chev") + `<\/button>`;/' src/conseils.js
     perl -0pi -e 's/^(import \{ nombreFr)/import { ico } from ".\/icones.js";\n$1/m' src/conseils.js
     ATTENDU="un conseil se lit en deux lignes, titre et précision, sans chevron" ;;
  511) # La portée des tuiles ne se dit plus en tête de grille.
     perl -0pi -e 's/`<p class="tu-portee">Jusqu.à minuit<\/p><div class="bd-mesures tuiles">`/`<div class="bd-mesures tuiles">`/' src/app.js
     ATTENDU="les mesures portent sur les heures à venir jusqu.à minuit, et le disent une fois" ;;
  512) # Le pollen se redit dans les conseils du jour.
     perl -0pi -e 's/pollens: suivis \}\) : \[\]\)\.filter\(x => x\.i !== "pollen"\);/pollens: suivis }) : []);/' src/app.js
     ATTENDU="un pollen du profil au pic se dit, une seule fois" ;;
  513) # Le vélo reprend le symbole du vent.
     perl -0pi -e 's/symbole: "velo"/symbole: "vent"/' src/activites.js
     ATTENDU="chaque activité a son symbole" ;;
  514) # Une activité retirée reste dans la feuille.
     perl -0pi -e 's/\n    \.filter\(a => Reglages\.activiteSuivie\(a\.cle\)\);/;/' src/vues/feuilles.js
     ATTENDU="chaque activité a son symbole, et une activité retirée ne paraît plus" ;;
  515) # Toutes les activités peuvent se retirer.
     perl -0pi -e 's/  if \(toutes\.length && toutes\.every\(x => apres\.includes\(x\)\)\) return activiteSuivie\(cle\);\n//' src/reglages.js
     ATTENDU="une activité au moins reste suivie" ;;
  516) # Les sources ne se replient plus.
     perl -0pi -e 's/<details class="carte plus" id="rgSources">/<details class="carte plus" id="rgSources" open>/' src/vues/feuilles.js
     ATTENDU="les réglages se rangent en quatre groupes" ;;
  517) # Les coordonnées gardent le point décimal.
     perl -0pi -e 's/String\(g\.lat\)\.replace\("\.", ","\)/String(g.lat)/' src/vues/feuilles.js
     ATTENDU="les réglages se rangent en quatre groupes" ;;
  518) # Le premier lieu perd sa pastille.
     perl -0pi -e 's/\(k === 0 \? `<i class="pastille ton-soleil bt-pastille">Le plus beau<\/i>` : ""\)/""/' src/vues/feuilles.js
     ATTENDU="le beau temps dit son verdict" ;;
  519) # Le graphique tait ses unités.
     perl -0pi -e 's/, <i class="sg-u sg-u-pluie"><\/i>pluie en mm/, pluie/' src/vues/avenir.js
     ATTENDU="le graphique de la semaine dit ses unités" ;;
  520) # Le rang du jour reprend son pourcentage nu.
     perl -0pi -e 's/  return `\$\{Mot\} : \$\{part\}`;/  return `\${Mot} \${q} %`;/' src/vues/climat.js
     ATTENDU="le rang du jour se dit en phrase" ;;
  521) # Hors saison, la neige n'a plus de lien.
     perl -0pi -e 's/\(!saisonNeige && nz\?\.proches\?\.length \? `<button/(false ? `<button/' src/app.js
     ATTENDU="hors saison, la neige reste à portée" ;;
  522) # La porte de l'air ignore le profil d'allergies.
     perl -0pi -e 's/const pol = Air\.enSaison\(air\)\.filter\(p => Reglages\.pollenSuivi\(p\.cle\)\)\[0\];/const pol = Air.enSaison(air)[0];/' src/app.js
     ATTENDU="le même pollen retiré du profil ne se dit plus" ;;
  523) # La vigilance n'a plus de légende.
     perl -0pi -e 's/    legVigi\.hidden = !E\.vigiAllume;\n//' src/vues/carte-legende.js
     ATTENDU="la carte légende la pluie et la vigilance" ;;
  524) # La légende de la vigilance ne suit plus l'interrupteur.
     perl -0pi -e 's/    E\.mention\(\);\n    E\.poserLegende\(\);\n    if \(E\.vigiAllume/    E.mention();\n    if (E.vigiAllume/' src/vues/carte-couches.js
     ATTENDU="la carte légende la pluie et la vigilance" ;;
  525) # Les arrivées des sources ne se regroupent plus.
     perl -0pi -e 's/rafraichissement = setTimeout\(\(\) => requestAnimationFrame\(\(\) => \{\n    rafraichissement = 0;\n    rendre\(\);\n    if \(vueCourante\) rendreFeuille\(\);\n  \}\), REGROUPEMENT\);/rendre(); if (vueCourante) rendreFeuille();/' src/app.js
     ATTENDU="au démarrage, les arrivées des sources se regroupent" ;;
  526) # Le ciel ne se garde plus d'un rendu à l'autre.
     perl -0pi -e 's/  if \(formeCiel\(ancien\) !== formeCiel\(neuf\)\) return false;/  return false;/' src/app.js
     ATTENDU="un rendu qui garde la forme du ciel garde l.image animée" ;;
  527) # La même toile reprend son animation de zéro.
     perl -0pi -e 's/  if \(cv && cv === toileActive\) \{ relancer\(\); return; \}\n//' src/temps.js
     ATTENDU="un rendu qui garde la forme du ciel garde l.image animée" ;;
  528) # L'accueil compact ne se resserre plus.
     perl -0pi -e 's/<div class="ecran-corps\$\{compact \? " accueil-compact" : ""\}">/<div class="ecran-corps">/' src/app.js
     ATTENDU="l.accueil compact resserre la pluie de l.heure" ;;
  529) # Les portes du compact reprennent deux colonnes.
     perl -0pi -e 's/\.accueil-compact \.portes\{display:flex;flex-direction:column;gap:0\}/.accueil-compact .portes{gap:0}/' styles.css
     ATTENDU="l.accueil compact resserre la pluie de l.heure" ;;
  530) # Le ciel de l'accueil reprend sa hauteur fixe.
     perl -0pi -e 's/\.plein-accueil\{display:grid\}.*?padding-top:calc\(var\(--haut\) \+ var\(--nav-haut\) \+ var\(--consult-haut\) \+ var\(--espace-sm\)\);\n\}\n//s' styles.css
     ATTENDU="le ciel de l.accueil grandit avec une longue réponse" ;;
  531) # Le parapluie ne couvre plus que les heures gênantes.
     perl -0pi -e 's/    for \(let j = k; j >= 0 && mouillee\(j\); j--\) prises\.add\(j\);\n    for \(let j = k \+ 1; j < serie\.n && mouillee\(j\); j\+\+\) prises\.add\(j\);/    prises.add(k);/' src/parapluie.js
     ATTENDU="le créneau du parapluie couvre toute l.averse" ;;
  532) # L'astre bas ne s'adoucit plus.
     perl -0pi -e 's/for \(const a of astres\) a\.derriere = a\.y > SEUIL_TEXTE;/for (const a of astres) a.derriere = false;/' src/vues/astres.js
     ATTENDU="un astre bas, derrière le texte de l.accueil, s.adoucit" ;;
  533) # Le bouton de l'avis ne recharge plus.
     perl -0pi -e 's/      if \(ev\.target\.closest\(.\[data-action="recharger"\].\)\) Version\.recharger\(ev\.target\.closest\("button"\)\);\n    \}\);/    });/' src/app.js
     ATTENDU="l.avis d.une version plus récente recharge la page" ;;
  534) # La version disponible se serre sur la ligne de recherche.
     perl -0pi -e 's/\.rg-maj #rgMaj\{flex-basis:100%;display:flex;flex-direction:column;align-items:flex-start;gap:var\(--espace-sm\)\}//' styles.css
     ATTENDU="les réglages disent la version disponible sous la recherche" ;;
  535) # Les mesures en petit disparaissent du compact.
     perl -0pi -e 's/\+ \(tuiles\.length \? `<span class="mini-mesures">/+ (false ? `<span class="mini-mesures">/' src/app.js
     ATTENDU="l.accueil compact montre les mesures en petit" ;;
  537) # Les blocs de l'accueil perdent leur flou.
     perl -0pi -e 's/backdrop-filter:blur\(44px\) saturate\(1\.4\)/backdrop-filter:none/g' styles.css
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  539) # Le ciel de l'accueil reprend sa place dans la page.
     perl -0pi -e 's/\.ecran-ciel \.plein-accueil > \.ci\{position:fixed;inset:0;z-index:0\}//' styles.css
     ATTENDU="le ciel de l.accueil occupe tout l.écran, fixe" ;;
  540) # Le voile du titre en plein ciel disparaît.
     perl -0pi -e 's/\.ecran-ciel \.plein-accueil > \.ci \.ci-voile-haut\{height:52%;/.ecran-ciel .plein-accueil > .ci .ci-voile-haut{height:0;/' styles.css
     ATTENDU="le titre reste lisible sur un plafond de plein jour" ;;
  541) # La réponse du matin remonte dans son encadré au-dessus de la date.
     perl -0pi -e 's/\.ecran-ciel \.plein-titre > \.pt-rep\{\n  order:3;/.ecran-ciel .plein-titre > .pt-rep{\n  order:0;/' styles.css
     ATTENDU="elle est posée sous les bornes du jour" ;;
  542) # La barre d'onglets perd la teinte du ciel en plein ciel.
     perl -0pi -e 's/:root\.plein-ciel \.onglet-rond,:root\.plein-ciel \.onglets-inter\{background:rgb\(var\(--teinte-ciel, 14 24 40\) \/ \.50\)\}//' styles.css
     ATTENDU="la recette du plein ciel suit la maquette" ;;
  545) # Le ciel continue de s'animer pendant le glissement.
     perl -0pi -e 's/    if \(!repriseCiel\) Temps\.suspendre\(true\);\n//' src/app.js
     ATTENDU="le ciel se met en pause pendant le glissement" ;;
  546) # La reprise du ciel repart de zéro.
     perl -0pi -e 's/if \(debut === null\) debut = ms - tCourant \* 1000;/if (debut === null) debut = ms;/' src/temps.js
     ATTENDU="le ciel se met en pause pendant le glissement" ;;
  550) # L'accueil plein ciel ne demande pas le ciel WebGL.
     perl -0pi -e 's/    if \(toile\) toile\.dataset\.gl = "1";\n//' src/app.js
     ATTENDU="l.accueil plein ciel peint son ciel en WebGL, et l.anime" ;;
  551) # Le programme du ciel ne peint rien.
     perl -0pi -e 's/  gl_FragColor = acc;/  gl_FragColor = vec4(0.0);/' src/ciel-gl.js
     ATTENDU="le ciel WebGL montre des nuages, la toile lue n.est pas unie" ;;
  552) # Un ciel couvert se peint en cumulus.
     perl -0pi -e 's/plan\("stratus", 0\.05,/plan("cumulus", 0.05,/' src/ciel-gl.js
     ATTENDU="les plans de nuages suivent le temps : cumulus, nappe, lambeaux sous la pluie" ;;
  553) # Le tirage ne change rien.
     perl -0pi -e 's/const v = \(\(graine % 3\) \+ 3\) % 3;/const v = 0;/' src/ciel-gl.js
     ATTENDU="le même temps se peint en plusieurs variantes selon le tirage" ;;
  554) # Le ciel WebGL se met en pause au glissement.
     perl -0pi -e 's/  if \(v && enWebGL\(toileActive\)\) return;\n//' src/temps.js
     ATTENDU="le ciel WebGL continue de s.animer pendant le glissement" ;;
  555) # Une texture manque à la coque hors ligne.
     perl -0pi -e 's/  "\.\/donnees\/nuages\/alto\.webp",\n//' sw.js
     ATTENDU="les six textures de nuages existent et sont dans la coque hors ligne" ;;
  556) # Le banc ne coupe plus le ciel WebGL : le repli n'est plus éprouvé.
     perl -0pi -e 's/const simple = \(\) => globalThis\.__cielSimple === true && globalThis\.__cielGL !== true;/const simple = () => false;/' src/ciel-gl.js
     ATTENDU="sans WebGL, le ciel garde son dessin sur toile" ;;
  557) # Le disque plat du Soleil reste visible sous le ciel WebGL.
     perl -0pi -e 's/\.ci:has\(\.ci-temps\[data-webgl\]\) \.ci-feu\{opacity:0\}//' styles.css
     ATTENDU="sous le ciel WebGL, le disque plat du Soleil laisse la place au Soleil peint" ;;
  558) # Les étages de nuages ne vont pas jusqu'au ciel.
     perl -0pi -e 's/    params\.etages = \[s\.nuaB\[0\]/    params.etagesPerdus = [s.nuaB[0]/' src/app.js
     ATTENDU="les trois étages de nuages, bas, moyens et hauts, arrivent au ciel de l.accueil" ;;
  559) # La prévision ne demande plus les nuages bas.
     perl -0pi -e 's/  "cloud_cover_low", "cloud_cover_mid", "cloud_cover_high",/  "cloud_cover_mid", "cloud_cover_high",/' src/previsions.js
     ATTENDU="les trois étages de nuages, bas, moyens et hauts, arrivent au ciel de l.accueil" ;;
  560) # Le seuil ignore l'étalonnage.
     perl -0pi -e 's/  if \(!Q\) return \{ s: 1 - c, l: 0\.06 \};/  return { s: 1 - c, l: 0.06 };/' src/ciel-gl.js
     ATTENDU="le seuil de chaque texture vient de son étalonnage" ;;
  561) # La couverture n'est plus étalonnée à l'écran : le seuil est fixe.
     perl -0pi -e 's/float dens = smoothstep\(c\.z - e\.y, c\.z \+ e\.y, t\.a\)/float dens = smoothstep(0.06, 0.18, t.a)/' src/ciel-gl.js
     ATTENDU="la part du ciel couverte suit la couverture annoncée, à dix points près" ;;
  562) # Les nuages hauts deviennent des cumulus.
     perl -0pi -e 's/    if \(E\.h <= 0\.18\) plan\("cirrus", 0, E\.h, 0\.45, 0\);/    if (E.h <= 0.18) plan("cumulus", 0, E.h, 0.45, 0);/' src/ciel-gl.js
     ATTENDU="chaque étage a ses nuages : cirrus ou voile en haut, altocumulus au milieu, nappe en bas" ;;
  563) # Les étages sautent d'une heure à l'autre.
     perl -0pi -e 's/  const k = Math\.max\(0, Math\.min\(1, f\)\);/  const k = 0;/' src/ciel-gl.js
     ATTENDU="les étages glissent vers ceux de l.heure suivante au fil des minutes" ;;
  564) # La barre d'état reste opaque.
     perl -0pi -e 's/content="black-translucent"/content="default"/' index.html
     ATTENDU="l.application installée occupe tout l.écran, jusque sous la barre d.état" ;;
  565) # La prévision garde le délai commun de dix secondes.
     perl -0pi -e 's/export const DELAI_PREVISION = 20000;/export const DELAI_PREVISION = 10000;/' src/previsions.js
     ATTENDU="une prévision lente de douze secondes arrive quand même à l.accueil" ;;
  566) # Un délai dépassé se retente : un service muet retient l'écran quarante secondes.
     perl -0pi -e 's/      if \(e\?\.name === "AbortError"\) return null;\n//' src/previsions.js
     ATTENDU="une prévision qui ne répond pas rend la main en moins de vingt-cinq secondes" ;;
  567) # L'accueil attend la nouvelle prévision sans montrer la gardée.
     perl -0pi -e 's/  charge = P\.gardeeDabord\(\{ lat: g\.lat, lon: g\.lon \}\) \? "pret" : "chargement";/  charge = "chargement";/' src/app.js
     ATTENDU="à l.ouverture, la prévision gardée s.affiche aussitôt, la nouvelle la remplace ensuite" ;;
  568) # Les journées se lisent en une seule requête.
     perl -0pi -e 's/\.\.\.GROUPES_QUOTIDIEN\.map\(g => prendre\(uq\(g\), 1\)\)/prendre(uq(GROUPES_QUOTIDIEN.flat()), 1)/' src/previsions.js
     ATTENDU="les journées se lisent en plusieurs requêtes parallèles, toutes leurs colonnes réunies" ;;
  569) # Les groupes des journées ne sont pas réunis.
     perl -0pi -e 's/      for \(const \[c, v\] of Object\.entries\(d\)\) if \(c !== "time"\) q\.daily\[c\] = v;//' src/previsions.js
     ATTENDU="les journées se lisent en plusieurs requêtes parallèles, toutes leurs colonnes réunies" ;;
  570) # Les nuages reprennent leur hâte de la version 216.
     perl -0pi -e 's/\(0\.002 \+ vent \* 0\.0003\) \* \(0\.3 \+ 1\.3 \* prof\)/(0.004 + vent * 0.0011) * (0.35 + 2.05 * prof) * 2.4/' src/ciel-gl.js
     ATTENDU="les nuages proches traversent l.écran en une minute environ, sans hâte" ;;
  571) # La dérive grandit sans fin.
     perl -0pi -e 's/\(t \* vitesse\(vent, prof\)\) % 1;/t * vitesse(vent, prof);/' src/ciel-gl.js
     ATTENDU="la dérive des nuages reste bornée, même après des jours d.animation" ;;
  572) # La ligne courte ne paraît jamais au défilement.
     perl -0pi -e 's/  \$\("enteteCiel"\)\.style\.setProperty\("--k", k\.toFixed\(3\)\);\n//' src/app.js
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  573) # Le grand titre ne s'efface pas sous l'en-tête.
     perl -0pi -e 's/  lignes\.forEach\(\(e, i\) => e\.style\.setProperty\("--fondu", fondus\[i\]\.toFixed\(3\)\)\);\n//' src/app.js
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  574) # Les blocs passent sous l'en-tête sans fondu.
     perl -0pi -e 's/    corps\.style\.webkitMaskImage = m; corps\.style\.maskImage = m;\n//' src/app.js
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  575) # Les blocs gardent leur bord.
     perl -0pi -e 's/background-color:var\(--surface\);background-image:none;border:0;/background-color:var(--surface);background-image:none;border:1px solid rgba(255,255,255,.2);/' styles.css
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  576) # La date revient dans le titre.
     perl -0pi -e 's/\.ecran-ciel \.plein-titre > i\{display:none\}//' styles.css
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  577) # Le bouton du lieu n'est plus posé sur le nom.
     perl -0pi -e 's/  placerLieu\(f\.cielPlein === true\);\n//' src/app.js
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  578) # Le lieu n'est plus centré.
     perl -0pi -e 's/:root\.plein-ciel \.entete-ciel\{display:flex;flex-direction:column;align-items:center;/:root.plein-ciel .entete-ciel{display:flex;flex-direction:column;align-items:flex-start;/' styles.css
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  579) # L'apparition du titre garde sa dernière image et l'emporte sur le fondu.
     perl -0pi -e 's/\.ecran-ciel \.plein-titre \.bd-deg,\.ecran-ciel \.plein-titre \.bd-etat > \*,\.ecran-ciel \.plein-titre > \.pt-rep\{animation-fill-mode:backwards\}//' styles.css
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  580) # Le fondu se règle sur le bas du lieu, non sur celui de l'en-tête.
     perl -0pi -e 's/return Math\.max\(0, Math\.min\(1, \(r\.top - fin\) \/ 30\)\);/return Math.max(0, Math.min(1, (r.bottom - lieu - 4) \/ Math.max(24, r.height * 0.7)));/' src/app.js
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel, sans bord, et un en-tête au lieu centré qui se réduit en une ligne au défilement" ;;
  581) # « À venir » garde son ancien format.
     perl -0pi -e 's/const VUES_ONGLET = \{ temps: vueTemps, semaine: vueSemaineCiel \};/const VUES_ONGLET = { temps: vueTemps, semaine: vueSemaine };/' src/app.js
     ATTENDU="« À venir » prend le format de l.accueil : ciel fixe, en-tête réduit, blocs teintés, journées sans fond" ;;
  582) # Sans grand titre, l'en-tête ne se réduit pas.
     perl -0pi -e 's/const k = titre \? Math\.min\(1, Math\.max\(0, \(y - 150\) \/ 60\)\) : 1;/const k = titre ? Math.min(1, Math.max(0, (y - 150) \/ 60)) : 0;/' src/app.js
     ATTENDU="« À venir » prend le format de l.accueil : ciel fixe, en-tête réduit, blocs teintés, journées sans fond" ;;
  583) # La liste de « À venir » passe sous l'en-tête.
     perl -0pi -e 's/\.ecran-ciel \.plein-avenir \+ \.ecran-corps\{padding-top:/.ecran-ciel .plein-avenir + .ecran-corps{margin-bottom:/' styles.css
     ATTENDU="« À venir » prend le format de l.accueil : ciel fixe, en-tête réduit, blocs teintés, journées sans fond" ;;
  584) # Les fins de semaine gardent leur fond sur le ciel.
     perl -0pi -e 's/\.ecran-ciel \.sem-j,\.ecran-ciel \.sem-j\.sem-we\{background:none;border-radius:initial\}//' styles.css
     ATTENDU="« À venir » prend le format de l.accueil : ciel fixe, en-tête réduit, blocs teintés, journées sans fond" ;;
  585) # La carte et le ciel échangent leurs places.
     perl -0pi -e 's/(\.onglets\{\n  position:fixed;)/$1flex-direction:row-reverse;/' styles.css
     ATTENDU="la barre du bas porte la carte ronde à gauche, l.interrupteur au centre et le ciel rond à droite" ;;
  586) # Les boutons de la carte et du ciel perdent leur rondeur.
     perl -0pi -e 's/\.onglet-rond\{width:var\(--onglets-haut\);height:var\(--onglets-haut\);border-radius:50%;flex:0 0 auto\}/.onglet-rond{width:var(--onglets-haut);height:var(--onglets-haut);border-radius:var(--rayon-md);flex:0 0 auto}/' styles.css
     ATTENDU="la barre du bas porte la carte ronde à gauche, l.interrupteur au centre et le ciel rond à droite" ;;
  587) # Les boutons ronds gardent leur libellé écrit.
     perl -0pi -e 's/>\$\{ico\(symbole, ""\)\}<\/button>/>\$\{ico(symbole, "")\}<span>\$\{esc(nom)\}<\/span><\/button>/' src/app.js
     ATTENDU="la barre du bas porte la carte ronde à gauche, l.interrupteur au centre et le ciel rond à droite" ;;
  588) # La carte s'arrête de nouveau au-dessus de la barre du bas.
     perl -0pi -e 's/  height:calc\(100dvh - var\(--haut\) - var\(--nav-haut\) - var\(--consult-haut\)\);/  height:calc(100dvh - var(--haut) - var(--nav-haut) - var(--consult-haut) - var(--onglets-mesure));/' styles.css
     ATTENDU="le plein écran retire les barres et donne toute la hauteur à la carte, le même bouton les ramène" ;;
  589) # La bascule de « À venir » ne fait rien.
     perl -0pi -e 's/  if \(modeS\) \{ poserModeSemaine\(modeS\.dataset\.semaineMode\); rendre\(\); return; \}/  if (modeS) return;/' src/app.js
     ATTENDU="le mode pluie de « À venir » montre les heures de pluie, le cumul et le risque, se garde, et rend les températures" ;;
  590) # Le mode pluie garde le graphique des températures en tête.
     perl -0pi -e 's/corps: \(pluie \? pluieJours\(jours\) : grapheSemaine\(jours, "", basculeSemaine\(false\)\)\)/corps: grapheSemaine(jours, "", basculeSemaine(pluie))/' src/vues/avenir.js
     ATTENDU="le mode pluie de « À venir » montre les heures de pluie, le cumul et le risque, se garde, et rend les températures" ;;
  591) # Le choix du mode ne se garde pas.
     perl -0pi -e 's/export const poserModeSemaine = m => Reglages\.poser\(\{ semainepluie: m === "pluie" \}\);/let modeLocal = false;\nexport const poserModeSemaine = m => { modeLocal = m === "pluie"; };/; s/export const modePluie = \(\) => Reglages\.lire\(\)\.semainepluie === true;/export const modePluie = () => modeLocal;/' src/vues/avenir.js
     ATTENDU="le mode pluie de « À venir » montre les heures de pluie, le cumul et le risque, se garde, et rend les températures" ;;
  592) # Les journées perdent leurs heures de pluie.
     perl -0pi -e 's/    pluieH: k\.map\(j => val\("precipitation", j\) \|\| 0\),\n//' src/previsions.js
     ATTENDU="le mode pluie de « À venir » montre les heures de pluie, le cumul et le risque, se garde, et rend les températures" ;;
  593) # Les journées reviennent à vingt-quatre barres.
     perl -0pi -e 's/const tranches = \[\.\.\.Array\(12\)\]\.map\(\(_, t\) => Math\.max\(h\.pluieH\[2 \* t\] \|\| 0, h\.pluieH\[2 \* t \+ 1\] \|\| 0\)\);/const tranches = h.pluieH;/' src/vues/avenir.js
     ATTENDU="le mode pluie de « À venir » montre les heures de pluie, le cumul et le risque, se garde, et rend les températures" ;;
  594) # L'interrupteur quitte le graphique des températures.
     perl -0pi -e 's/grapheSemaine\(jours, "", basculeSemaine\(false\)\)/grapheSemaine(jours)/' src/vues/avenir.js
     ATTENDU="le mode pluie de « À venir » montre les heures de pluie, le cumul et le risque, se garde, et rend les températures" ;;
  595) # « Plus de détails » ouvre la vue ciblée de la température.
     perl -0pi -e 's/  Ruban\.poserVoie\(null\);\n  Ruban\.poserPorte\(null\);\n  Ruban\.poserHeure\(-1\);\n  Ruban\.auMaintenant\(\);/  Ruban.poserVoie("t");\n  Ruban.poserPorte(null);\n  Ruban.poserHeure(-1);\n  Ruban.auMaintenant();/' src/app.js
     ATTENDU="« Plus de détails » ouvre la vue d.ensemble, titrée Heure par heure";;
  596) # La vue ciblée garde le titre de la page.
     perl -0pi -e 's/<h1 class="hh-grand">\$\{esc\(gr\[1\]\)\}<\/h1>/<h1 class="hh-grand">Heure par heure<\/h1>/' src/vues/heures.js
     ATTENDU="une grandeur ouvre la vue ciblée, titrée de son nom";;
  597) # La vue ciblée dessine toutes les voies.
     perl -0pi -e 's/  const vue = c => !seule \|\| c === voieOuverte;/  const vue = c => true;/' src/ruban.js
     ATTENDU="la vue ciblée ne dessine qu.une voie, la sienne";;
  598) # Les pastilles reprennent l'ordre du ruban.
     perl -0pi -e 's/(  \["t", "Température", "Temp\.", "thermo"\],\n  \["mm", "Pluie", "Pluie", "parapluie"\],\n  \["v", "Vent", "Vent", "vent"\],\n)(  \["nua", "Ciel", "Ciel", "nuage"\],\n)/$2$1/' src/vues/heures.js
     ATTENDU="sept pastilles, dans l.ordre des tuiles de l.accueil" ;;
  599) # La pastille du ciel reste pressée.
     perl -0pi -e 's/aria-pressed="\$\{c === cle\}"/aria-pressed="\${c === "nua"}"/' src/vues/heures.js
     ATTENDU="la pastille de la grandeur ouverte est pressée";;
  600) # Les pastilles tiennent sur une seule rangée, au-delà de l'écran.
     perl -0pi -e 's/\.hh-puces\{display:grid;grid-template-columns:repeat\(4,minmax\(0,1fr\)\)/.hh-puces{display:grid;grid-template-columns:repeat(7,minmax(70px,1fr))/' styles.css
     ATTENDU="les sept pastilles tiennent sur deux rangées, sans défilement de côté";;
  601) # Une pastille ouvre toujours la température.
     perl -0pi -e 's/Ruban\.poserVoie\(p\.dataset\.grandeur\)/Ruban.poserVoie("t")/' src/vues/heures.js
     ATTENDU="chaque pastille ouvre sa voie, seule, sous son titre";;
  602) # La phrase de tête redit le nom de la grandeur.
     perl -0pi -e 's/  const phrase = \(lu\.resume \|\| lu\.droite \|\| ""\)/  const phrase = (gr[1] || "")/' src/vues/heures.js
     ATTENDU="la phrase de l.indice UV porte une heure ou un chiffre";;
  603) # Le ciel perd sa bande de symboles.
     perl -0pi -e 's/    d \+= bande\(g, k => icoTemps\(icoCiel\(s\.code\[k\], s\.clair\[k\]\), "mg-ic", 14\)\);\n//' src/ruban.js
     ATTENDU="le ciel porte sa bande de symboles";;
  604) # La pression perd la nuit.
     perl -0pi -e 's/    for \(const \[a, b\] of plagesDe\(s\.n, k => !s\.clair\[k\]\)\) \{/    for (const [a, b] of plagesDe(s.n, k => !s.clair[k] \&\& voieOuverte !== "pres")) {/' src/ruban.js
     ATTENDU="la nuit est lavée sur chacune des sept voies";;
  605) # La phrase de tête perd ses chiffres.
     perl -0pi -e 's/(  const phrase = \(lu\.resume \|\| lu\.droite \|\| ""\))/$1.replace(\/\\d+\/g, "quelques")/' src/vues/heures.js
     ATTENDU="chaque voie résume un fait, non une notice";;
  606) # La voie de la vue ciblée n'est plus dépliée.
     perl -0pi -e 's/<div class="mg-v mg-grand mg-seule" data-cle/<div class="mg-v mg-seule" data-cle/' src/ruban.js
     ATTENDU="la voie de la vue ciblée est dépliée";;
  607) # Toutes les voies prennent la même hauteur dans la vue ciblée.
     perl -0pi -e 's/    \(grand\(c\) \? \(ouvert \|\| Math\.round\(base \* ZOOM\)\) : base\);/    (grand(c) ? (seule ? 200 : (ouvert || Math.round(base * ZOOM))) : base);/' src/ruban.js
     ATTENDU="chaque voie garde sa hauteur dépliée propre";;
  608) # La coupe du ciel reprend la hauteur commune.
     perl -0pi -e 's/    const h = etages \? 176 : H\(cle, 41, H_VOIE\);/    const h = H(cle, 41, H_VOIE);/' src/ruban.js
     ATTENDU="la coupe du ciel a sa hauteur propre, celle de trois étages" ;;
  609) # Une tuile ouvre la vue d'ensemble.
     perl -0pi -e 's/function allerAuDetail\(cle, heure = null\) \{\n  Ruban\.poserVoie\(cle\);/function allerAuDetail(cle, heure = null) {\n  Ruban.poserVoie(null);/' src/app.js
     ATTENDU="l.écran du temps s.ouvre sur la vue ciblée de la grandeur";;
  610) # La voie de l'indice UV change de nom.
     perl -0pi -e 's/<div class="mg-v mg-grand mg-seule" data-cle="\$\{esc\(cle\)\}">/<div class="mg-v mg-grand mg-seule" data-cle="\${esc(cle === "uv" ? "indice" : cle)}">/' src/ruban.js
     ATTENDU="la voie visée est dessinée en grand";;
  611) # La pression s'ajoute à toute vue ciblée.
     perl -0pi -e 's/  const vue = c => !seule \|\| c === voieOuverte;/  const vue = c => !seule || c === voieOuverte || c === "pres";/' src/ruban.js
     ATTENDU="aucune autre voie n.est dessinée";;
  612) # La vue d'ensemble garde un sélecteur d'écriture.
     perl -0pi -e 's/<div class="hh-page" data-vue="ensemble">/<div class="hh-page" data-vue="ensemble"><div class="seg-menu"><\/div>/' src/vues/heures.js
     ATTENDU="la bascule entre ruban et liste n.existe plus";;
  613) # La liste descend sous la ligne de flottaison.
     perl -0pi -e 's/var\(--touche\) \+ var\(--espace-md\)\)\}/var(--touche) + var(--espace-md) + 400px)}/' styles.css
     ATTENDU="la liste commence au-dessus de la ligne de flottaison";;
  614) # La liste ne compte plus que douze heures.
     perl -0pi -e 's/  return \[a, Math\.min\(s\.n, a \+ fenetre\(\)\)\];/  return [a, Math.min(s.n, a + 12)];/' src/ruban.js
     ATTENDU="la liste porte vingt-quatre lignes";;
  615) # L'heure en cours ne se nomme plus.
     perl -0pi -e 's/const heureDe = \(s, k\) => \(k === s\.ici \?/const heureDe = (s, k) => (false ?/' src/ecritures.js
     ATTENDU="la première ligne est l.heure en cours";;
  616) # Le risque s'écrit dès cinq pour cent.
     perl -0pi -e 's/const RISQUE_MARQUE = 30;/const RISQUE_MARQUE = 5;/' src/ecritures.js
     ATTENDU="le risque de pluie ne s.écrit sous le ciel qu.à partir de trente pour cent";;
  617) # L'échelle de la liste déborde les températures.
     perl -0pi -e 's/  const tn = Math\.min\(\.\.\.s\.t\.slice\(a, b\)\), tx = Math\.max\(\.\.\.s\.t\.slice\(a, b\)\);/  const tn = Math.min(...s.t.slice(a, b)) - 5, tx = Math.max(...s.t.slice(a, b)) + 5;/' src/ecritures.js
     ATTENDU="le point de température court d.un bout à l.autre de la piste";;
  618) # Le détail d'une heure perd la rosée.
     perl -0pi -e 's/  \["Rosée", h => `\$\{Math\.round\(h\.ros\)\}°`\],\n//' src/ecritures.js
     ATTENDU="toucher une heure ouvre le ressenti, la rosée, le vent, les rafales, l.humidité et le risque de pluie";;
  619) # Une heure sèche de la liste de la pluie n'écrit rien.
     perl -0pi -e 's/ : `<small>\$\{Math\.round\(s\.pb\[k\]\)\} %<\/small>`\] \},/ : ""] },/' src/ecritures.js
     ATTENDU="la liste de la pluie porte toutes les heures de la fenêtre, en barre, les millimètres ou le risque";;
  620) # La liste du vent perd ses rafales.
     perl -0pi -e 's/<b class="hh-rafale"/<b class="hh-rafal"/' src/ecritures.js
     ATTENDU="la liste du vent porte la direction, le vent et ses rafales";;
  621) # Sans pluie, la voie de la pluie perd sa ligne.
     perl -0pi -e 's/mg-v mg-seule mg-vide/mg-v mg-seule/' src/ruban.js
     ATTENDU="sans pluie, la voie de la pluie le dit en une ligne, sans tracé";;
  622) # Les pastilles rapetissent sous la cible de touche.
     perl -0pi -e 's/\.hh-puce\{min-height:var\(--touche\);/.hh-puce{min-height:30px;/' styles.css
     ATTENDU="les pastilles des grandeurs gardent leur cible de touche";;
  623) # « Heure par heure » garde l'en-tête du lieu.
     perl -0pi -e 's/  document\.documentElement\.classList\.toggle\("ciel-detail", f\.cielPlein === true && f\.retour === true\);\n//' src/app.js
     ATTENDU="« Heure par heure » se lit en plein ciel, sans l.en-tête du lieu";;
  624) # Les barres de pluie reprennent l'encre du texte.
     perl -0pi -e 's/\.mg-pl-faible\{fill:var\(--sp-faible\)\}/.mg-pl-faible{fill:currentColor}/' styles.css
     ATTENDU="les barres de pluie prennent les intensités du mode pluie";;
  625) # La porte d'un conseil perd la plage de son événement.
     perl -0pi -e 's/    const plage = Number\.isFinite\(x\.de\) && Number\.isFinite\(x\.jusqua\) \?/    const plage = false ?/' src/conseils.js
     ATTENDU="un conseil ouvre la vue sur la plage de son événement, mise en avant" ;;
  626) # La fenêtre ne s'étend plus jusqu'à la fin de l'événement.
     perl -0pi -e 's/        const dernier = fin !== null \? Math\.min\(sr\.n - 1, sr\.ici \+ fin\) : cible;/        const dernier = cible;/' src/app.js
     ATTENDU="un conseil ouvre la vue sur la plage de son événement, mise en avant" ;;
  627) # La mise en avant survit au changement de grandeur.
     perl -0pi -e 's/Ruban\.poserVoie\(p\.dataset\.grandeur\); Ruban\.poserPorte\(null\);/Ruban.poserVoie(p.dataset.grandeur);/' src/vues/heures.js
     ATTENDU="changer de grandeur efface la mise en avant" ;;
  628) # Une porte sans heure garde le dernier jour choisi.
     perl -0pi -e 's/  Ruban\.poserVoie\(cle\);\n  Ruban\.auMaintenant\(\);\n/  Ruban.poserVoie(cle);\n/' src/app.js
     ATTENDU="une porte sans heure repart de maintenant, non du dernier jour choisi" ;;
  629) # Les valeurs de l'accueil compact ne mènent plus nulle part.
     perl -0pi -e 's/: `data-detail="\$\{esc\(voie\)\}"`\} `/: `data-x="\${esc(voie)}"`} `/' src/app.js
     ATTENDU="chaque valeur de l.accueil compact ouvre sa grandeur sans déplier le pli" ;;
  630) # L'encadré de la pluie dans l'heure n'ouvre plus la pluie.
     perl -0pi -e 's/class="pp-ouvrir" data-detail="mm" data-heure="0"/class="pp-ouvrir"/' src/app.js
     ATTENDU="toucher l.encadré de la pluie dans l.heure ouvre la vue ciblée de la pluie" ;;
  631) # L'heure surlignée reste sous le bord de l'écran.
     perl -0pi -e 's/    vise\.scrollIntoView\(\{ block: "center", behavior: "instant" \}\);\n//' src/app.js
     ATTENDU="la liste y surligne l.heure touchée, à l.écran" ;;
  632) # La ligne « Toutes les heures » se resserre sur son texte.
     perl -0pi -e 's/justify-content:center;gap:4px;width:calc\(100% - 32px\);/justify-content:center;gap:4px;width:auto;/' styles.css
     ATTENDU="la bande se termine par la ligne « Toutes les heures », pleine largeur" ;;
  633) # La ligne courte de l'en-tête se lit de nouveau sur l'écran quitté.
     perl -0pi -e 's/(  const titreT = ecran\.querySelector\("\.plein-titre \.bd-deg"\);\n  const titreE = ecran\.querySelector\("\.plein-titre \.bd-ciel"\);\n  \$\("ecLigne"\)\.textContent = [^\n]*\n)//; s/(  const ancienCiel = ecran\.querySelector)/  \$("ecLigne").textContent = !f.cielPlein ? "" : ecran.querySelector(".plein-titre .bd-deg") ? `\${ecran.querySelector(".plein-titre .bd-deg").textContent} | \${ecran.querySelector(".plein-titre .bd-ciel").textContent}` : f.ligne || "";\n$1/' src/app.js
     ATTENDU="l.accueil en plein ciel porte des blocs teintés du ciel" ;;
  634) # Les nuages ne se lissent plus.
     perl -0pi -e 's/  return Math\.round\(\(w\[0\] \+ 2 \* w\[1\] \+ w\[2\]\) \/ 4\);/  return x;/' src/previsions.js
     ATTENDU="la couverture se lisse sur trois heures et se déduit des étages" ;;
  635) # Le total ne se déduit plus des étages.
     perl -0pi -e 's/    h\.cloud_cover = h\.cloud_cover\.map\(\(t, i\)/    h.couvertureDeduite = h.cloud_cover.map((t, i)/' src/previsions.js
     ATTENDU="la couverture se lisse sur trois heures et se déduit des étages" ;;
  636) # Les nuages d'AROME reviennent dans la fusion.
     perl -0pi -e 's/          for \(const c of NUAGES\) delete serie\[c\];\n//' src/previsions.js
     ATTENDU="les nuages ne viennent pas d.AROME" ;;
  637) # Le nom du ciel garde le code d'AROME.
     perl -0pi -e 's/w >= 0 && w <= 3 && Number\.isFinite\(h\.cloud_cover\[i\]\)/false/' src/previsions.js
     ATTENDU="le nom du ciel suit la couverture accordée, la pluie garde le sien" ;;
  638) # La vue ciblée du ciel perd sa coupe.
     perl -0pi -e 's/    const etages = seule && g && /    const etages = false && /' src/ruban.js
     ATTENDU="la coupe du ciel dessine chaque étage à son altitude" ;;
  639) # Les nuages moyens descendent sous deux kilomètres.
     perl -0pi -e 's/cy="\$\{u\(yKm\(4\)\)\}"/cy="\${u(yKm(1))}"/' src/ruban.js
     ATTENDU="la coupe du ciel dessine chaque étage à son altitude" ;;
  640) # La phrase du ciel tait ses étages.
     perl -0pi -e 's/etages \? `\$\{base\}\$\{phraseEtages\(w, dec, HJ, s\.ici\)\}\.` : `\$\{base\}\.`/`\${base}.`/' src/ruban.js
     ATTENDU="la phrase du ciel nomme ses étages et l.heure où le voile arrive" ;;
  641) # L'arrivée des étages se compte depuis le début de la fenêtre.
     perl -0pi -e 's/  const debut = Math\.max\(0, ici - dec\);/  const debut = 0;/' src/ruban.js
     ATTENDU="la phrase du ciel nomme ses étages et l.heure où le voile arrive" ;;
  642) # La liste du ciel garde une seule barre.
     perl -0pi -e 's/\[s\.nuaH, s\.nuaM, s\.nuaB\]\.every\(Array\.isArray\)/false/' src/ecritures.js
     ATTENDU="la liste du ciel porte une barre par étage et nomme les étages" ;;
  643) # La coupe du ciel perd son sol.
     perl -0pi -e 's/      d \+= `<line class="mg-sol" [^\n]*\n//' src/ruban.js
     ATTENDU="la coupe du ciel porte ses altitudes et son sol, sans lames de densité" ;;
  644) # Les portes de l'accueil compact reprennent leur propre verre.
     perl -0pi -e 's/\.accueil-compact\.ecran-corps \[data-bloc="portes"\] \.porte\{background-color:transparent;/.accueil-compact.ecran-corps [data-bloc="portes"] .porte-x{background-color:transparent;/' styles.css
     ATTENDU="les portes de l.accueil compact forment un seul bloc de verre, sans bandes entre elles" ;;
  645) # La mise en avant d'un conseil revient au bleu.
     perl -0pi -e 's/:root\{--surligne:#F2C94C;--surligne-doux:rgba\(242,201,76,\.18\)\}/:root{--surligne:#A8D2F5;--surligne-doux:rgba(168,210,245,.18)}/' styles.css
     ATTENDU="la mise en avant d.un conseil est jaune" ;;
  646) # La bascule du ciel retrouve son symbole pour seule destination.
     perl -0pi -e 's/Le ciel se dégage vers \$\{dem\(k\)\}\.`, "nua"\);/Le ciel se dégage vers \${dem(k)}.`);/' src/conseils.js
     ATTENDU="les conseils sur la bascule du ciel ouvrent le ciel heure par heure" ;;
  647) # Le ressenti du moment quitte l'accueil.
     perl -0pi -e 's/\? `<span class="bd-ressenti">, ressenti <b>\$\{Math\.round\(s\.res\[0\]\)\}°<\/b><\/span>` : ""/? "" : ""/' src/app.js
     ATTENDU="le ressenti du moment se lit à la suite des bornes du jour" ;;
  648) # Les rafales reprennent l'orange foncé du fond blanc.
     perl -0pi -e 's/--attention:#FFDC9C;/--attention:#8A5A00;/' styles.css
     ATTENDU="les couleurs d.alerte atteignent 4,5 de contraste sur les blocs du plein ciel" ;;
  649) # Les règles des petits écrans ne s'appliquent plus.
     perl -0pi -e 's/\@media \(max-width:359px\)\{\n  \.onglets\{gap/\@media (max-width:1px){\n  .onglets{gap/' styles.css
     ATTENDU="à 320 points, la barre du bas montre ses noms entiers et les bornes ne recouvrent rien" ;;
  650) # La phrase sous les heures répète les conseils.
     perl -0pi -e 's/new Date\(\), \[\.\.\.lJour, \.\.\.lSuite\]\)/new Date())/' src/app.js
     ATTENDU="la phrase sous les heures ne répète pas la pluie ni les rafales déjà annoncées en dessous" ;;
  651) # Un conseil qui ne couvre qu'une partie de la pluie suffit à la taire.
     perl -0pi -e 's/for \(let k = a; k <= b; k\+\+\) \{\n      if \(!dits/for (let k = a; k <= a; k++) {\n      if (!dits/' src/bande.js
     ATTENDU="la phrase sous les heures ne répète pas la pluie ni les rafales déjà annoncées en dessous" ;;
  652) # L'accueil reste sur une colonne sur un écran large.
     perl -0pi -e 's/\.colonnes\{display:grid;/.colonnes{display:block;/' styles.css
     ATTENDU="à partir de 1 000 points de large, l'accueil se range sur deux colonnes" ;;
  653) # Le passage du seuil ne refait plus l'écran.
     perl -0pi -e 's/if \(onglet === "accueil"\) rafraichir\(\); \}\);\n\nfunction ecranAccueil/});\n\nfunction ecranAccueil/' src/app.js
     ATTENDU="à partir de 1 000 points de large, l'accueil se range sur deux colonnes" ;;
  654) # « Demain » reprend son ancienne écriture.
     perl -0pi -e 's/h2:not\(\.titre-lu\)\{/h2.jamais{/' styles.css
     ATTENDU="« Jusqu'à minuit » et « Demain » ont la même écriture" ;;
  655) # La minute d'une durée s'arrondit après le retrait des heures.
     perl -0pi -e 's/const min = Math\.round\(s \/ 60\);\n  return `\$\{Math\.floor\(min \/ 60\)\} h \$\{deux\(min % 60\)\}`;/return `\${Math.floor(s \/ 3600)} h \${deux(Math.round((s % 3600) \/ 60))}`;/' src/horloge.js
     ATTENDU="une durée proche de l'heure pleine passe à l'heure suivante" ;;
  656) # L'agent de service efface de nouveau les copies des autres applications.
     perl -0pi -e 's/k\.startsWith\(PREFIXE\) && k !== VERSION/k !== VERSION/' sw.js
     ATTENDU="une nouvelle version efface les anciennes copies de Ma météo et laisse celles des autres applications" ;;
  657) # Les copies des versions passées ne s'effacent plus.
     perl -0pi -e 's/k\.startsWith\(PREFIXE\) && k !== VERSION/false/' sw.js
     ATTENDU="une nouvelle version efface les anciennes copies de Ma météo et laisse celles des autres applications" ;;
  658) # L'heure courante se lit à l'horloge du téléphone.
     perl -0pi -e 's/export const heureParis = \(d = new Date\(\)\) => murParis\(d\)\[3\];/export const heureParis = (d = new Date()) => d.getHours();/' src/horloge.js
     ATTENDU="un téléphone réglé à Montréal ou à Tokyo lit les mêmes écrans qu'à Paris" ;;
  659) # Le lever du Soleil se lit au fuseau du téléphone.
     perl -0pi -e 's/instantParis\(d\.sunrise\[i\]\)/new Date(d.sunrise[i]).getTime()/' src/vues/astres.js
     ATTENDU="un téléphone réglé à Montréal ou à Tokyo lit les mêmes écrans qu'à Paris" ;;
  660) # La publication de la vigilance suit l'horloge du téléphone.
     perl -0pi -e 's/poseeParis\(t, h, j\)\.getTime\(\)/new Date(t).setHours(h + 24 * j, 0, 0, 0)/' src/vigilance.js
     ATTENDU="les bornes de publication de la vigilance sont à l'heure de Paris" ;;
  661) # Un changement de cadrage laisse les traînées du vent.
     perl -0pi -e 's/    ctx\.clearRect\(0, 0, l, h\);\n    vuePrecedente = cle;/    vuePrecedente = cle;/' src/vent.js
     ATTENDU="un changement de cadrage efface les traînées" ;;
  *) echo "faute inconnue : $N"; exit 2 ;;
esac

# Une erreur qui ne modifie rien ne prouve rien : la copie est comparée au
# dépôt, application, feuille de style, agent de service et manifeste compris.
if diff -rq "$OLD/src" src >/dev/null && diff -q "$OLD/styles.css" styles.css >/dev/null \
  && diff -q "$OLD/sw.js" sw.js >/dev/null && diff -q "$OLD/index.html" index.html >/dev/null \
  && diff -q "$OLD/manifest.webmanifest" manifest.webmanifest >/dev/null; then
  echo "FAUTE $N NON APPLIQUÉE"; exit 3
fi

# Depuis le 2 octobre 2026, chaque section part d'un état neuf : l'épreuve ne
# passe que la section qui porte le contrôle attendu. Faute de la trouver, le
# nom du contrôle étant composé, elle passe la suite jusqu'à JUSQUA.
SECTION=$(grep -l -- "$ATTENDU" essais/sections/*.mjs 2>/dev/null | head -1)
SECTION=$(basename "${SECTION:-}" .mjs)
if [ -n "$SECTION" ]; then JUSQUA=""; fi
SORTIE=$(CHROMIUM="${CHROMIUM:-}" \
  PORT_ESSAIS=$PORT_ESSAIS SECTIONS="$SECTION" JUSQUA="$JUSQUA" \
  borne 900 node essais/controle.mjs 2>&1)
echo "$SORTIE" > "/tmp/epreuve-bande-$N.log"
if echo "$SORTIE" | grep -q "ÉCHEC  $ATTENDU"; then
  echo "FAUTE $N vue par : $ATTENDU"
elif ! echo "$SORTIE" | grep -q "ok     $ATTENDU"; then
  # La garde attendue n'a pas tourné du tout : la suite s'est interrompue avant
  # elle. Ce n'est pas une faute non vue, et le dire ainsi a déjà trompé : une
  # copie de travail effacée pendant l'épreuve avait fait conclure à tort.
  echo "ÉPREUVE $N INTERROMPUE avant la garde : $ATTENDU"
  echo "$SORTIE" | grep -v "^\s*at " | tail -3
else
  echo "FAUTE $N NON VUE. Attendu : $ATTENDU"
  echo "$SORTIE" | grep "ÉCHEC" | head -8
  echo "$SORTIE" | tail -2
fi
