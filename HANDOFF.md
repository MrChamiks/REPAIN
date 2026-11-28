# PAIN (BCES00548) — passation de session (mise à jour le 26 nov. 2026)

Recompilation statique du jeu PS3 **PAIN** en exécutable Windows natif (`PainRecomp.exe`), avec ps3recomp.
Le jeu tourne **sans RPCS3**. RPCS3, dans `tools\`, ne sert que de référence. Le jeu est jouable ; le travail
porte maintenant sur les performances.

Le journal technique complet est `NOTES.md`, très détaillé. Le présent fichier en est le résumé opérationnel :
lire d'abord ce fichier, puis les sections de `NOTES.md` citées.

---

## 1. Règles de l'utilisateur (à respecter)
- **Communiquer en français.**
- **Travailler en autonomie**, sans demander d'autorisation, sauf pour une action dangereuse pour le PC ou les données.
- **Plafonds de quota :** s'arrêter à **50 % hebdomadaire** ou à **80 % de la fenêtre de 5 h**.
  - Vérifier avec `mcp__ccd_session_mgmt__get_usage` avant les étapes lourdes : rebuild complet, benchs.
  - Au moment de la passation (25 oct., ~2 h 30) : ~39 % hebdo.
- **Dépôt git (25 oct.)** : `E:\GAMES\PainRecomp` (anciennement `D:\PainRecomp`, déplacé en nov.) est le dépôt privé https://github.com/MrChamiks/REPAIN (branche
  `main`), avec sources, scripts, notes, données du jeu (LFS pour `CacheData.pak` et le film) et
  `work\recompiled`. Pas `tools\` ni le checkout `ps3recomp\` : ses modifications vont toujours dans
  `patches\ps3recomp-pain.patch` (voir §3), à régénérer avant chaque commit.
- **Aucune installation système, pas de Docker.** Tous les outils sont portables, dans `E:\GAMES\PainRecomp\tools`.
- Ne pas confondre avec l'autre projet de l'utilisateur, « Le Comptoir », qui vit dans `D:\LeComptoir` :
  jamais rien de ce projet dans PainRecomp.

## 2. Feuille de route fixée par l'utilisateur
1. **30 FPS en jeu sans chute**, même dans les vues les plus lourdes. **C'est la tâche en cours.** Les vues
   légères sont déjà bloquées à ~31 FPS par le cap 30 FPS du jeu lui-même.
2. Rendu : **couleurs, Jarvis rose, artefacts blancs, ciel et fond du menu corrigés le 25 oct.** (fin de
   `NOTES.md` : normales CMP, profondeur lue en Y16_X16, fond papier en DXT1). **Résolution interne ×1–×4 et
   menu de réglages F1 faits le 25 oct.** (fin de `NOTES.md`). Reste : l'acné des ombres sur quelques façades.
3. Puis une **optimisation générale avec le Steam Deck pour cible** (Zen 2, 4C/8T) : il faut environ 2 à 3 fois
   moins de CPU par frame.
4. Plus tard, **60 FPS** : par **interpolation d'images** (testé le 25 oct. : `VBLANK_HZ=119.88` donne
   57–60 FPS mais la logique du jeu va 2× trop vite, il avance d'un pas par image).

L'utilisateur a jugé le DLSS non pertinent.

## 3. Construire, lancer, mesurer
> **Depuis le 26 nov., seule la 07.60 existe** (build 03.43, `PlayPain.cmd`, `bench.ps1` et ses dérivés supprimés ;
> ils restent dans l'historique git). Les paragraphes « Bench », « Image » et « Validation » ci-dessous décrivent
> les outils 03.43 de l'époque : pour la 07.60, utiliser `autorun760.ps1`, `ab760.ps1`, `cpuab760.ps1`,
> `cpuprof760.ps1`, `fieval760.ps1`, `menu_shot.ps1` et `boot_stress.ps1`.
- **Build :**
  - `cmake --build port/build760 -j 8` avec `tools\cmake\bin`, `tools\ninja` et `tools\llvm\bin` dans le PATH.
  - Les valeurs par défaut de `port\CMakeLists.txt` suffisent (07.60, `work\recompiled760`, `game\EBOOT_0760.ELF`,
    `..\ps3recomp`) : `cmake -S port -B port/build760 -G Ninja -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_TOOLCHAIN_FILE=<racine>/port/toolchain-portable.cmake`.
  - Build complet ~10–12 min (ThinLTO) ; relink sans changement PPU ~10 s.
  - Sous Git-Bash, pour appeler clang-cl à la main : `MSYS_NO_PATHCONV=1` (sinon `/winsysroot...` est réécrit).
  - **Smart App Control** peut bloquer un exe fraîchement lié (Code Integrity 3033/3118) : c'est à l'utilisateur
    de l'autoriser, ne pas toucher à ce réglage soi-même.
- **Lancer :** `PlayPain760.cmd` (données de mise à jour dans `game\update760`, voir README).
- **Bench 03.43 (historique, `work\bench.ps1` supprimé) :**
  - `bench.ps1 -Seconds 4 -Cap -Name x` : boot, niveau tutoriel, mesure, puis capture dans `work\bench_x\`.
  - Options : `-Prof` (échantillonnage), `-Env @{VAR='v'}`, `-Menu` (passe par le titre et le menu).
  - **Phase lourde** = les premières lignes `[PERF]` après « level on screen » (~15–20 M sommets / 20 frames).
  - **Toujours comparer à nombre de sommets égal** : les fenêtres de mesure tombent sur des scènes différentes,
    avec un bruit d'environ ±10 %.
  - Ne pas couper la sortie de bench.ps1 avec `Select-Object -First` : ça arrête le script avant la conversion
    PNG de la capture.
- **Image :**
  - `python work\pngdiff.py work\bench_fph1\cap\frame_00\backbuffer.png <autre>`.
  - Référence : `bench_fph1`. 0 à ~200 px d'écart = animation, donc normal.
- **Timeline :**
  - Lancer avec `-Env @{PS3_FTRACE='31:3:E:\GAMES\PainRecomp\work\x_trace.txt'}` et `-Seconds 7`.
  - Puis analyser avec :
    - `work\ft_main.py` : temps bloqué par frame du thread principal ;
    - `work\ft_who_runs.py` : qui tourne pendant une attente ;
    - `work\ft_wake_gap.py` : délai entre la fin d'un job et le réveil ;
    - `work\ft_q4.py` ;
    - **`work\ft_frames.py`** : moyenne des frames lourdes (≥ 36 ms) — travail du thread principal, file 4,
      sémaphore 2, autres. **C'est l'indicateur à suivre**, plus fiable que le FPS ;
    - `work\ft_chain.py` (qui réveille qui), `work\ft_frame.py` (une frame en détail), `work\ft_obj.py`
      (ID d'objets d'un site d'attente et leurs émetteurs).
  - Le niveau apparaît entre ~33 et ~47 s selon le boot. Utiliser une fenêtre large qui **se termine avant
    l'arrêt du bench**, par ex. `PS3_FTRACE='30:10:...'` avec `-Seconds 12`, sinon la trace n'est pas
    écrite.
- **Profil :**
  - `work\prof_split.py` : répartition par thread ;
  - `work\prof_top.py` : symboles d'un thread ;
  - `work\prof_funcs.py` : concentration par fonction d'une image ;
  - `work\spu_opcost.py` : coût par opération SPU, avec un `.obj` à tables de lignes construit par le script
    du scratchpad, à recréer ;
  - `work\prof_annot.py`.
  - Une mesure `-Prof` n'est lisible **qu'avec l'exe et le `.map` qui l'ont produite** : re-profiler après
    chaque rebuild.
- **Validation après un changement :**
  - capture identique ;
  - 3 à 4 boots qui atteignent « level on screen » ;
  - une fois `-Menu`.
- **Patch :** `git -C ps3recomp diff > patches/ps3recomp-pain.patch`. Le fichier non suivi
  `ps3recomp/tools/ppu_regcache.py` est ajouté à la suite par
  `git diff --no-index /dev/null <fichier> >> ../patches/ps3recomp-pain.patch` pour chaque fichier non suivi (`tools/ppu_regcache.py`, `libs/network/sceAd.[ch]`, `libs/system/cellSearch.[ch]`), lancé depuis
  `ps3recomp\`).

## 4. Où on en est (perfs)
- **Session du 24 oct. au soir — cadence vblank corrigée** (détails : section « The vblank beat… » de
  `NOTES.md`) :
  - le sémaphore 2 est le **limiteur 30 FPS du jeu**, posté par son handler vblank ;
  - nos ticks vblank sortaient du thread qui draine la FIFO RSX. Ils étaient retardés, puis fusionnés en un
    seul appel du handler, et le thread principal attendait des vblanks déjà passées (~9 ms par frame
    lourde) ;
  - correctif : thread vblank dédié à 59,94 Hz (`VBLANK_THREAD=1`) et une livraison du handler par tick
    (`GCM_VBLANK_COALESCE=1` pour revenir à l'ancien comportement) ;
  - **`VBLANK_THREAD` est actif par défaut.** Les échecs de `bench.ps1 -Menu` ne viennent pas de lui
    (même échec avec `VBLANK_THREAD=0`) : c'est le pilote de test, qui reste bloqué sur l'écran titre
    « Appuie sur la touche START ». Le lancement rapide (`autorun.txt`) fonctionne ;
  - **`VBLANK_DELIVER`** (actif par défaut) : le thread vblank exécute lui-même les handlers à l'heure.
    Sans lui, 35 à 40 % des frames légères duraient 37–40 ms au lieu de 33,3 ;
  - frames lourdes **47,3 → 41,7 ms** ; vues légères au vrai cap de **29,97 FPS** (31,25 avant).
- **Conséquence importante :** les gains précédents étaient masqués par cette quantification. Désormais,
  **chaque ms gagnée sur une frame lourde compte**.
- **Mesure fiable (2e session du 24 oct.) :** `PS3_FTRACE='L2:8:<chemin>'` avec `-Seconds 12`. La
  fenêtre démarre 2 s après l'apparition du niveau, donc toujours sur la même scène. Puis
  `work\ft_frames.py <trace>` : deux runs identiques donnent ~35,5 ms de frame moyenne et ~62 frames
  ratées (> 34 ms) sur ~225. **Juger les changements sur ce chiffre**, pas sur le FPS du bench (±20 %).
- **Gains de cette 2e session** (frames ratées dans la fenêtre de référence : **~62 → ~48** sur ~200) :
  - **accès direct à la pile PPU** (`work\ppu_stackfast.py`, 903 k accès réécrits dans `work\recompiled`,
    version précédente dans `work\recompiled_rc`) : travail du thread principal −5 à −9 % ;
  - **chemin rapide de la FIFO RSX** (`GCM_FIFO_FAST`, actif par défaut) : le thread `frame_clock`
    passait plus de la moitié de son temps à décoder la FIFO. Le flux est dominé par l'envoi d'un
    programme de vertex à presque chaque draw (~4 M mots/s), désormais traité en bloc.
- **3e session (nuit du 24 au 25 oct.)** — détails : section « Third session » de `NOTES.md` :
  - **accès direct via r31** quand il sert de pointeur de cadre (`work\ppu_fpfast.py`) : les petites
    fonctions -O0 du jeu adressent leur pile par r31 ;
  - **ThinLTO** sur le code PPU relevé (`PAIN_PPU_LTO`, ON par défaut) : travail du thread principal
    −25 %. Le build complet prend ~3–4 min ; un rebuild sans changement PPU ~10 s (cache `ltocache`) ;
  - **cache disque des shaders D3D12** (`RSX_SHADER_CACHE`, dossier `work\shadercache`) : chaque PSO manqué
    coûtait 30–40 ms (`D3DCompile`). Ce n'est plus payé qu'au premier lancement ;
  - **3e voie pour le job 203** par défaut (`SPURS_EXTRA_SPUS=SecondSpurs:1` ; `=none` la désactive) ;
  - placement des threads chauds sur des cœurs distincts (`PAIN_PLACE`, gain non mesurable) ;
  - versions natives de la vérification de handle (`work\pain_natives.py`), sans gain mesurable : le coût
    est dans les accès mémoire.
- **⚠ Piège de mesure découvert :** si un appui CROSS du bench tombe à l'apparition du niveau, Jarvis est
  lancé à la fronde et la mesure part en vol (sommets 22 M → 6–12 M par 20 frames, beaucoup plus léger).
  **Vérifier les sommets dans les lignes PERF** : ~22 M = vue lourde debout (la vraie référence).
  Avec le cache de shaders chaud, le niveau apparaît plus tôt et on tombe presque toujours dans la vue lourde.
- **4e session (25 oct.)** — détails : section « Fourth session » de `NOTES.md` :
  - boucles du noyau Edge 0x10440 (transformation + culling A) en **natif exact** (A/B : 214 k vérifications,
    0 écart). Ces boucles sont 2× plus rapides, mais la frame ne bouge pas : la file 4 n'attend pas le job 203 ;
  - **la file 4 attend les tâches Havok** (SPURS, MainSpurs). Le runtime créait un thread hôte à chaque
    lancement de tâche → **pool de threads persistants** (`SPU_TASK_POOL`, actif par défaut). Frame lourde
    **35,2 → 34,1 ms**, frames ratées ~165 → ~100 sur 234 ;
  - mesurer la vue lourde avec `work\bench_heavy.ps1 -Name x -Runs 2` (ignore les runs partis en vol).
- **Suite 4e session (25 oct., après-midi)** — détails en fin de `NOTES.md` :
  - cache de LS des tâches (`SPU_TASK_LS_CACHE`) et chemin rapide du test de lancement : **34,0 ms**, 90–93
    frames ratées ;
  - **détecteur « POISON-DMA » désactivé par défaut** (`spu_dma.h`, `SPU_POISON_DMA=1` le réactive) : il
    scannait chaque PUT SPU mot par mot, soit la moitié de `mfc_do_transfer` sur les voies du job 203. A/B sur
    le même exe, machine au repos : **aucun gain de frame** (34,0 ms dans les deux cas ; le ~1 ms vu avant
    venait de Le Comptoir qui tournait en parallèle). Gardé désactivé : moins de CPU sur les voies, sans effet ;
  - verrou de sortie des tâches : SRW au lieu d'un spin `Sleep(0)` (neutre).
- **État actuel :**
  - **vue lourde (debout, ~22 M sommets) : ~29,3 FPS de moyenne (frame 34,1 ms)** ; restent ~0,8 ms pour 30.
    Composition : travail principal ~22 ms, file 4 (tâches Havok, ~2,3 ms de calcul SPU chacune) ~6,1 ms,
    usleep d'attente de lots MainSpurs ~4,3 ms ;
  - (ancien relevé, avant la 4e session) frame ~35 ms = travail du thread principal
    ~22 ms + file 4 ~7 ms (voies du job 203 à 100 % pendant ces attentes : c'est du débit) + usleep
    d'attente de lots SPU ~4 ms. Le RSX suit (plus d'attente sur `ref`) ;
  - vol et vues plus légères : 30 FPS, quasi aucune frame ratée ;
  - le niveau apparaît vers 26–28 s au lieu de 33–35 s.
- **Capture :** avec le chemin rapide de la FIFO, ~400 px d'écart avec `bench_fph1`, tous sur les
  personnages animés (pose décalée, décor identique ; `work\pngdiffshow.py` fait la comparaison côte à
  côte). C'est un effet de timing, pas de rendu. Nouvelle référence de capture : `bench_ff3`.
- **Gains des sessions des 23–24 oct.** (détails dans les sections de `NOTES.md` datées du 23 oct.) :
  - helpers SPU x86 ;
  - flottants SPU rapides ;
  - replay D3D asynchrone ;
  - cache IO ;
  - correctifs WWS : interruptions ~25 k/s → 2–7 k/s, sans gain de FPS ;
  - **cache des registres PPU** : `ps3recomp/tools/ppu_regcache.py`, aussi disponible en option
    `ppu_lifter.py --regcache`. Il est appliqué à `work\recompiled`, avec les originaux dans
    `work\recompiled_orig`. Le code PPU du thread principal coûte ~20 % de moins par frame ;
  - test d'écriture mémoire inline simplifié ;
  - chemin lent flottant en `__vectorcall` ;
  - `cflts` rapide ;
  - moteur MFC mis en cache dans le contexte ;
  - **noyaux natifs du job 203** (voir §5).
- **Essais sans gain, ou pires, déjà écartés** (inutile de les refaire) :
  - promotion des registres SPU en locaux (`u128` ou `__m128i`) : pire, à cause des débordements de
    registres (~70 valeurs vivantes pour 16 XMM) ;
  - accès LS direct à `ls_store` ;
  - voies SPURS supplémentaires (`SPURS_EXTRA_SPUS`), re-testé avec la nouvelle mesure : toujours sans gain ;
  - `SPURS_IDLE_MAX=0` ;
  - `-O3` sur le code SPU ;
  - une 3e voie pour le job 203.

## 5. Le job 203 (géométrie) — état
- Cartographie complète dans `work\JOB203_ANALYSIS.md` : c'est **Edge Geometry** de Sony, piloté par un
  interpréteur de commandes propre à PAIN. Il tourne ~2800 fois par frame.
- **Noyaux natifs** dans `port\spu_jobs2\j203_native.c`. Ils sont insérés dans le source traduit par
  `work\j203_hooks.py`, qui régénère `port\spu_jobs2\jobmod_3b6e4ed16a69_e11b00\spu_recomp.c` à partir de
  `work\jobs_orig\e11b00_directxfer.c` :
  ```
  python work/j203_hooks.py work/jobs_orig/e11b00_directxfer.c port/spu_jobs2/jobmod_3b6e4ed16a69_e11b00/spu_recomp.c 7D9C,4E4C 11300,BCC0
  ```
  - Boucles « avance rapide » : 0x7D9C et 0x4E4C.
  - Noyaux complets : 0x11300 et 0xBCC0.
  - Lecture des opérandes de l'interpréteur : 0x5758.
  - `SPU_J203_NATIVE=0` les désactive.
  - `SPU_J203_AB=<n>` compare un appel sur n avec les opérations SPU littérales sur des clones du contexte.
  - Résultat : ~135 k vérifications, **0 différence**.
- **Effet :**
  - les threads du job passent de 61 % à 48 % d'occupation ;
  - **le FPS reste inchangé** (comparaison activé/désactivé) : voir §6.
- **Non fait :**
  - 0xBD40 : le 4e flottant est complété depuis des registres périmés ;
  - le noyau de culling 0x10440 (0x10660 + 0x10900, ~40 % du job restant) : il demande les flottants SPU
    exacts ;
  - le skinning ;
  - le dépaquetage 0xC5C0.

## 6. Prochaine étape recommandée
Mesurer chaque changement avec la trace calée sur le niveau (§3/§4), sur 2 runs.

**Mise à jour du 27 nov. (soir, passe CPU) :** sur machine au repos, la vue lourde tient déjà le plafond de
33,3 ms (frame moyenne 33,3 ms, ~1 % des frames > 34 ms, le fil principal ne CALCULE que ~10 ms par frame, le reste
est l'attente du limiteur vblank). Le « 34,0 ms » ci-dessous date d'avant les gains du 28 oct.-27 nov. ou d'une
machine occupée. Un gain CPU ne se voit donc plus sur la frame moyenne : le banc sensible est le banc CHARGÉ
(6 boucles CPU parasites, `ab760.ps1` + `ab_summary.py`, voir NOTES « CPU pass: the lock-line lock... »).
Mesurer toujours sur machine au repos hors banc chargé : une appli lourde en parallèle (Le Comptoir) noie les A/B.

Bilan de la frame lourde : ~16 ms sur 34 sont le thread principal qui ATTEND le SPU (spin `func_0092A480`
~5 ms, polls usleep 0x1B8948/0x89A0B0/0x19F2EC ~4,7 ms, file 4 Havok ~6 ms). Le levier reste la vitesse
du job 203 (voies à 70 % en moyenne, 100 % pendant les attentes) et des tâches Havok.

0. **Priorité (4e session)** : le temps actif des tâches Havok (pool workers) est à ~37 % du runtime SPU :
   `spu_wrch` + `spu_lockline_lock` (~9 %, verrou global des opérations atomiques, contention),
   moteur DMA (`mfc_do_transfer`, `mfc_submit`, `mfc_channel_write`, ~10 %), `spu_indirect_branch_slow` +
   `spu_lookup` (~4 % : le cache mémoïsé ne s'applique qu'aux jobs de policy module, pas aux tâches),
   `spu_drain_call`. Le même surcoût touche les jobs MainSpurs (usleep ~4,3 ms). Pistes : étendre le cache
   des branchements indirects aux tâches de taskset ; verrou des lignes réservées par bandes d'adresses ;
   chemin rapide DMA. Le point 1 ci-dessous (noyau 0x10440) est **fait** (boucles A et transformation).

1. **Noyau de culling 0x10440 natif** (le gros lot) : 0x10900 + 0x10660 = 43 % du code du job 203 et ~23 %
   du temps actif de ses threads, qui sont le goulot pendant l'attente de la file 4. C'est l'assembleur SPU
   d'Edge Geometry ordonnancé à la main (~930 instructions, 0x10440–0x112CC) : prévoir une session entière. Il faut les flottants
   SPU exacts (`frest`/`fi`, fma, `cflts`) ; le banc A/B `SPU_J203_AB` existe. Analyse dans
   `work\JOB203_ANALYSIS.md` §4.1. Les boucles sont pipelinées logiciellement : viser un hook du noyau
   entier (entrée → retour) plutôt qu'une avance rapide de boucle.
2. **Surcoût SPU runtime/dispatch (~23 %) et policy module (~13 %)** sur les threads du job 203.
   ⚠ Avec ThinLTO, le profil attribue mal une partie des échantillons (fonctions mal nommées) : pour viser
   précisément, profiler le build sans LTO `port\build_nolto` (déjà configuré ; `cmake --build
   port/build_nolto`, puis `bench.ps1 -Prof -Exe E:\GAMES\PainRecomp\port\build_nolto\PainRecomp.exe`). Mesuré
   ainsi, le surcoût est plat : branchement indirect ~5 %, moteur DMA ~6 %, dispatch du PM ~10 %.
3. **Travail propre du thread principal (~22 ms)** : la boucle `func_004F3C28` (appelée depuis la boucle de
   frame via `func_0018FBE4`) fait ~345 000 vérifications de handle par frame ; le coût est dominé par les
   accès mémoire.
4. **Autres attentes, ~4 ms :** usleep @0x1B8948, @0x89A0B0 (liste de jobs) et @0x19F2EC (lot MainSpurs).
5. **Pilote de menu de `bench.ps1 -Menu`** : à réparer, par exemple en vérifiant l'écran par capture
   (`work\shot.ps1`), pour pouvoir valider à nouveau le chemin titre → menu → niveau.
6. **Plantages à surveiller :**
   - plantage rare après le cache des registres PPU, vu 1 fois sur ~26 boots :
     « [ppu] FATAL: stuck calling 0xEE2CE046 », thread 2, pendant le chargement. S'il revient, faire un A/B
     avec `work\recompiled_rc` (sans accès pile direct), puis `work\recompiled_orig` ;
   - blocage occasionnel sur l'écran de chargement, environ 2 fois sur 15.

## 7. Fichiers modifiés (hors patch ps3recomp)
- **`port\`** :
  - `main.cpp` : valeurs par défaut PAIN (`GCM_*`, `RSX_ASYNC_REPLAY=1`, flottants SPU rapides), thread
    `vblank_clock` (`VBLANK_THREAD`, `VBLANK_DELIVER`), `pain_ref_wait`, `pain_thread_place`, option
    `GCM_FLIP_IMMEDIATE`, défaut `SPURS_EXTRA_SPUS=SecondSpurs:1` ;
  - `pain_prof.cpp` : déroulage de pile après la reprise du thread (le profileur se bloquait) ;
  - `CMakeLists.txt` : options SPU, ajout de `spu_jobs2\j203_native.c`, option `PAIN_PPU_LTO` (ThinLTO) ;
  - `spu_jobs2\*` : jobs traduits avec transferts directs, originaux dans `work\jobs_orig\` ;
  - `spu_pm\spu_recomp.c` : transferts directs, original dans `work\jobs_orig\spu_pm.c`.
- **`work\recompiled\`** : code PPU avec cache de registres et accès pile direct (r1 et r31 pointeur de
  cadre) ; `ppu_recomp.h` modifié (test d'écriture inline, `vm_stk_*`) ; boucle `ref` de
  `ppu_recomp_002.cpp` → `pain_ref_wait` ; versions natives de `work\pain_natives.py`. Pour régénérer à
  partir de `work\recompiled_rc` : `ppu_stackfast.py`, puis `ppu_fpfast.py`, puis `pain_natives.py`.
- **Outils dans `work\`** :
  - `bench.ps1` ;
  - `ft_*.py` ;
  - `prof_*.py` ;
  - `spu_*.py` ;
  - `j203_hooks.py` ;
  - `tests\test_spu_ff.c` (bit-exactitude des flottants SPU, `cflts` compris).
- **Mémoire de session** : `C:\Users\delab\.claude\projects\E--\memory\painrecomp-project.md` (l'ancienne mémoire liée à D: n'existe plus).

## Prochaine étape (interpolation) — demandée par l'utilisateur
Les glitches (bavures, textures déchirées en mouvement) n'apparaissent qu'avec l'interpolation. Plan prévu :
1. Mode `PAIN_FI_EVAL=1` dans rsx_d3d12_backend.c (s_fi) : garder N-2, N-1, N ; synthétiser le milieu de
   (N-2, N) ; comparer à la vraie N-1 ; erreurs moyennes interpolation / fondu / répétition, réduction en
   groupshared dans un RWByteAddressBuffer (blocs de descripteurs 11-13 en plus, FI_PREV2), relecture par
   index de tampon (FRAME_COUNT buffers de readback), résumé toutes les 60 images.
2. Rendre les paramètres réglables (rayons, fenêtres, pénalités, seuil) et les régler sur cette mesure.
3. Pistes : bords d'écran (contenu entrant), textes fins, occlusions (choisir un côté au lieu de moyenner).

## Session du 26 oct. (nuit) — la 07.60 jouable
- `PlayPain760.cmd` : build `port\build760` (EBOOT 07.60 lifté, 159 scripts de niveau, données de mise à jour
  dans `game\update760`). Niveaux testés : Centre-ville PAINdémonium, Gymnase, Parc d'attractions Playground, à 30 FPS.
- Régénération complète : sections « 07.60 ... » de `NOTES.md` (lift, jt_split760, postlift, passes
  stackfast/fpfast/natives, jobs SPU directxfer, scripts de niveau, build avec LTO).
- Corrigé au passage pour les deux versions : plus de réinstallation de CacheData.pak à chaque démarrage,
  cellFsUnlink réel (dans les dossiers inscriptibles seulement), GetAccountRegion, GetScreenSize, cellSearch,
  cellGameUpdate, libad.
- Ouvert : démarrage bloqué ~6 % du temps sur l'écran réseau (voir NOTES, `work\boot_stress.ps1`).

## Session du 27 oct. (soir) — 60 FPS et perf de la vue lourde 07.60
- **60 FPS « qui saute »** : ce n'est pas la présentation. La vue lourde (Downtown, départ debout) produisait ~28 FPS
  réels ; chaque frame en retard devient un saut en interpolation. Cadence « pacée » essayée (`PAIN_FI_PACE=1`), laissée
  désactivée (pire). Détails : fin de `NOTES.md`.
- **Gain retenu** : 2 voies hôtes de plus pour MainSpurs (Havok) par défaut (`SPURS_EXTRA_SPUS=SecondSpurs:1,MainSpurs:2`).
  Machine au repos : frames ratées (> 34 ms) 96–115 → 34–38 sur ~236 en 8 s, ~29,5 FPS dans la vue lourde.
- Sortie console du jeu tamponnée (sys_tty_write 1,6 → 0,5 ms/frame, sans effet sur la frame).
- **Mesurer** : `work\ab760.ps1 -Rounds 3 -Configs @{a=@{}; b=@{VAR='v'}}` (depuis l'outil PowerShell), machine au repos
  (pas de WoW), 3 runs minimum par configuration : certains runs basculent dans un mode lent (~200 frames, pics à 50 ms).
- **Reste à faire pour 30 FPS tenus** (~1/6 des frames encore > 34 ms) : thread principal ~27 ms de calcul sur les frames
  lourdes (vérification de handles 12,8 %, cohérence SPU ~5 %), attente Havok ~7 ms ; verrou global `spu_lockline_lock`
  (94 utilisations) ; mode lent bimodal à comprendre (placement des threads).
- Ouverts : piliers verts dans Downtown (07.60), retirer la 03.43 (souhait de l'utilisateur).

## Session du 28 oct. (nuit) — objectif atteint : 30 FPS stables dans les vues lourdes
- Cause : CPU saturé (8 cœurs, ~12 threads chauds). Levier : **1 seul worker de vertex** (`RSX_VF_THREADS=1` par
  défaut pour PAIN) + les 2 voies MainSpurs de la veille. Frames ratées (> 34 ms) sur ~238 en 8 s : Downtown 4–6
  (était ~110 le 27), Hurt Falls 0–3, Amusement Park 1. Les frames restantes font 34–38 ms (gigue), plus aucune à 50.
- 60 FPS interpolé : arrivées de frames réelles régulières (286–300/300 dans 30–37 ms en vol), file de présentation
  pleine en régime (marge ~50 ms), `PAIN_FI_SLACK` réinstalle la marge après un chargement. À confirmer à l'œil par
  l'utilisateur.
- Outils : `work\ab760.ps1` (A/B entrelacé), `PAIN_FI_LOG` + `work\fi_queue_sim.py` (modèle de la file).
- Suite possible : les autres chantiers (piliers verts, retrait de la 03.43, Steam Deck : moins de threads).

## Session du 28 oct. (matin) — qualité de l'image interpolée (vecteurs caméra)
- Symptôme utilisateur : artefacts visuels partout (contours dédoublés, scintillement), pas de saccades.
- La matrice vue-projection de la caméra est dans les constantes c0..c3 de toutes les passes de scène ; avec la
  profondeur (zeta 0x1690000), l'interpolation calcule le vrai mouvement du décor par pixel (fi_zcopy, fi_camv) et
  l'ajoute comme candidat privilégié. + mode bords, + bicubique. Erreur en vol rapide ~10,3 -> ~6 (A/B apparié).
- Outils : `work\fieval760.ps1`, PAIN_FI_EVAL_AB / PAIN_FI_PB (A/B sur les mêmes frames), PAIN_FI_DUMP +
  `work\fi_dump.py` / `fi_crop.py`, VPC_DUMP, PAIN_FI_CAMLOG + `work\camlog.py`. Détails : NOTES « 60 FPS image quality ».
- Reste : objets à mouvement propre (Jarvis au lancer, train) ; scintillement des ombres dynamiques (bug de rendu).
- Piège : `git stash` dans ps3recomp met de côté TOUT le patch PAIN (rebuild complet) -- ne pas l'utiliser pour
  un A/B ; reprendre un seul fichier depuis `git show HEAD:<f>` + `git apply --include=<f> ../patches/...`.
- Piège : `rsx_d3d12_backend.c` est en CRLF dans l'arbre (autocrlf) ; les scripts de remplacement doivent normaliser.
## Session du 28 oct. (après-midi) — vecteurs par objet + bonne caméra
- Les objets qui bougent seuls (Jarvis, ragdolls, train, props) sont redessinés dans une passe « vitesse »
  (mv_pass) avec leur propre vertex program exécuté deux fois : constantes + sommets de N et de N-1 (historique
  GPU sur 3 images ; le skinning est fait par le SPU, donc les sommets changent). Erreur sur leurs pixels -10..-57 %.
- Caméra : sur Axe, le dernier c0..c3 de la passe n'était jamais la caméra du décor -> vecteurs caméra faux sur
  Axe. On prend maintenant la MVP la plus fréquente des draws à matrice monde identité (le décor).
- Coût : 30-110 draws redessinés par image (avant correction du critère : 500+). Tout est désactivable :
  PAIN_FI_P (objv/mvtol/objdrop), PAIN_FI_CAMVOTE=0, PAIN_FI_CAM=0. Détails : NOTES « per-object motion vectors ».
- Correction : autorun760.ps1 ignorait -Exe -> l'A/B FPS ancien/nouvel exe du matin a mesuré deux fois le même
  exe. Corrigé ; FPS à re-mesurer machine au repos (l'utilisateur jouait à WoW pendant la session).
- fieval760.ps1 -Theme <Axe|Downtown|...>. Reste : ombres qui scintillent, particules/sprites, géométrie fine ;
  idées utilisateur : mode 120 FPS (3 images intermédiaires), FSR/DLSS (les vecteurs servent aussi), CPU Steam Deck.
## Session du 28 oct. (soir) — membres de Jarvis et catapulte
- Retour utilisateur : artefacts sur le perso et la catapulte. Trois causes corrigées : appariement des draws
  (le SPU élimine des triangles/sommets différents à chaque image -> index exact + spatial au lieu des compteurs),
  vecteurs objets « splattés » à mi-chemin (les membres qui bougent plus que leur largeur étaient perdus),
  chemin rigide sans historique (catapulte, lancer : vecteurs dès la 1re image du mouvement).
- A/B apparié : pixels des objets -21 % (Downtown), -32 % (Axe). Outils : PAIN_FI_OVDBG=1 (teinte), PAIN_FI_MVLOG,
  PAIN_FI_VTXDUMP, `workiab.py`. Reste : maillages skinnés dont le nombre de sommets change (pas d'appariement
  par attribut stable), flou résiduel aux extrémités, zones découvertes.
- Écran utilisateur : 120 Hz.
## Session du 28 oct. (nuit) — mipmaps
- Bâtiment qui change de couleur en s'approchant : les textures étaient chargées sans mipmaps (niveau 0 seul). La
  chaîne de mips du jeu est maintenant chargée (TEX_MIPS=0 pour revenir). Moins de scintillement aussi.
## Session du 28 oct. (nuit, suite) — constantes des fragment programs
- Murs presque noirs de près et poteaux verts : le cache de shaders était indexé sur le code sans les constantes,
  mais les constantes étaient écrites en dur -> tous les matériaux d'un même programme prenaient la teinte du
  premier compilé. Les constantes sont de nouveau lues par draw (b1, fp_k). FP_KBAKE=1 pour l'ancien comportement.
- DLC : tout le payant présent est licencié ; manquent totalement Sore Spots, Cookie, MoveCntrl (voir NOTES).
## Session du 28 oct. (nuit, fin) — CPU, premier passage
- Vue lourde : ~6,5-8 cœurs occupés. Gains côté émulateur graphique : thread RSX 85 -> ~68 %, replay 54 -> ~42 %
  (relecture de mémoire GPU write-combined, hachages par draw, somme de contrôle des textures en rotation).
  PPU : opérations vectorielles entières en SSE (comparaisons + add/sub, `work\ppu_vecfast.py`).
- Reste (gros) : job SPU 203 (3 x 72 %), jobs MainSpurs (~1,5 cœur), conversion des sommets (cache inter-images à
  faire), verrou global des lignes atomiques. Détails : NOTES « CPU for the Steam Deck ».
## Cache de sommets (fait, 28 oct)
- Trois étages (NOTES « Cross-frame vertex cache ») : réutilisation des fetchs répétés dans une époque de synchro
  (RSX_VF_DEDUP), lignes de sommets compactes (VP_PACK, ~34 o au lieu de 256), cache GPU inter-images
  (RSX_VF_CACHE_MB=64, 92-97 % de hits). Pool de conversion -70 % de cycles. Vérifs : RSX_VF_DEDUP=2, RSX_VFC_CHECK=1.
## Session du 26 nov. — déménagement sur E:
- Le projet est passé de `D:\PainRecomp` à **`E:\GAMES\PainRecomp`**. Chemins réécrits dans 31 scripts (`work\*.ps1`,
  `work\*.py`, `patches\*`) ; `.venv\pyvenv.cfg` corrigé à la main (hors git).
- `port\build760` reconfiguré et recompilé ici avec les mêmes options (0760, ThinLTO, AVX2 ; ~12 min) :
  `cmake -S port -B port/build760 -G Ninja -DCMAKE_BUILD_TYPE=Release
  -DCMAKE_TOOLCHAIN_FILE=E:/GAMES/PainRecomp/port/toolchain-portable.cmake -DPS3RECOMP_DIR=E:/GAMES/PainRecomp/ps3recomp
  -DRECOMP_DIR=E:/GAMES/PainRecomp/work/recompiled760 -DPORT_SPU_INPUTS=E:/GAMES/PainRecomp/game/EBOOT_0760.ELF
  -DPAIN_GAME_VERSION=0760 -DPAIN_PPU_LTO=ON -DPAIN_AVX2=ON -DPORT_ENABLE_SPU=ON -DSPU_DIR=E:/GAMES/PainRecomp/port/spu`.
  (Ces -D sont devenus les valeurs par défaut, voir §3.) Les anciens dossiers de build (`build760_D`, `build`,
  `build_nolto`) ont été supprimés.
- Vérifié : `autorun760.ps1 -Theme Downtown` charge le niveau, vue lourde 29–30 FPS (~21 M sommets), cache de
  shaders chaud (0 MISS).
- Même session (détails : NOTES « Moved to E:\GAMES\PainRecomp; CPU, slow mode and shadows revisited ») :
  - CPU de la vue lourde ~6,5–7 cœurs ; outil `work\cpuprof760.ps1` (profil + CPU par thread en un rapport) ;
  - SPURS : chaque voie dort sur sa propre variable de condition (plus de réveil des 5 voies MainSpurs à chaque
    job) ; petit gain de temps noyau, `SPURS_WAKEALL=1` pour l'ancien comportement ;
  - « mode lent » (21–23 FPS sur tout un run) : 0 sur 8 runs machine au repos (`work\slowhunt760.ps1`), vu
    seulement machine occupée → contention externe probable ;
  - ombres : aucun scintillement sur 12 images de vue fixe (`work\bmpflicker.py`), masque propre sauf un panneau ;
  - **la 07.60 est entièrement versionnée** (`work\recompiled760`, `port\prx760`, `game\prx760_lifted` ajoutés à
    git) et **la 03.43 est retirée** (demande de l'utilisateur) : `PlayPain.cmd`, `game\EBOOT.ELF` (+ sa copie
    `EBOOT.elf` du disque), `game\prx`, `game\prx_lifted`, `game\to_decrypt`, `game\sprx_map.csv`,
    `work\recompiled`, `work\jobs_orig`, `port\prx`, `port\spu_jobs`, `port\spu_jobs2`, `bench.ps1` et les scripts
    qui l'appelaient ; `recompiled_orig` / `recompiled_rc` effacés. `port\CMakeLists.txt` ne construit plus que la
    07.60 (valeurs par défaut) ; l'en-tête partagé `pain_prx_registry.h` est passé de `port\prx` à `port\`.
    Build et jeu vérifiés (Downtown et Hurt Falls chargent, 30 FPS) après désactivation de Smart App Control par
    l'utilisateur (il bloquait chaque exe fraîchement lié).
  - Correction : le « mode lent » est revenu avec seulement Firefox actif → c'est un état dans lequel ~1 run sur 7
    tombe, pas seulement de la contention externe. À attraper avec `slowhunt760.ps1`. Un blocage du rendu au boot
    (déjà connu, relancé par le watchdog) a aussi été vu : `work\auto760_rmdt_1\run.err`.

## Nuit du 26 au 27 nov. (autonome, l'utilisateur dormait) — détails : NOTES « Night of 26-27 Nov »
- Demande : 30 FPS stables sur plusieurs cartes et personnages (en lançant le perso), puis 60 FPS stables, sans
  artefacts.
- **30 FPS** : `work\matrix760.ps1` (carte × personnage, lancers visés). ~30 runs sur 9 cartes et 10 personnages :
  toutes les tranches ≥ 29,2 FPS en jeu, sauf la transition de début de niveau et les premières compilations de
  shaders (le cache `work\shadercache` est désormais livré dans la release).
- **60 FPS** : retards visibles (> 50 ms) 0 à 3 par 900 images en jeu.
  - `PAIN_FI_OBJHOLD=1` (défaut) : les objets en mouvement sont montrés tels quels dans l'image intermédiaire, plus
    de membres déchirés ;
  - `PAIN_FI_CAMTRUST` 0,6 → 2,0 : le sol de Gym n'est plus massacré au lancement.
- **Blocage du rendu : CORRIGÉ** (NOTES « The renderer stall: FOUND and FIXED »). Une présentation déclenchée par un
  clear pendant l'écran réseau désactivait pour toujours les présentations sur flip (`s_clear_presents > 0`). La
  porte ne tient plus que 500 ms. Validé : 20 boots sur 20 sains en 60 FPS, dont un qui aurait bloqué avant.
  Le watchdog garde son rapport (`[stuck]`/`[stuck-d3d]`, `PAIN_WATCHDOG_LOG=1`) pour la suite.
- Personnages en autorun : noms internes (`AndyDick`, `KatoSan`…), pas les noms de dossiers. Area 51 : solution sous
  SoreSpots (voir NOTES).
- Reste ouvert : mode lent (4 fois sur ~120 runs, jamais vu machine au repos depuis 01:55), léger dépassement de
  rayures au bout du train en 60 FPS.

## Matinée du 27 nov. — trophées, F2, sauvegardes, release
- Release publiée : v0.760-2026.11.27 (correctif du blocage, cache de shaders, notes en français).
- Sauvegardes vérifiées : sauvegarde automatique à la sortie d'un niveau (thread Pain_Auto_Save).
- Trophées réparés (HLE sceNpTrophy : vraie liste du TROPHY.TRP, structures big-endian, vrais codes d'erreur) ;
  F2 = liste des trophées (traduite, icônes), notification PS3 en haut à droite à chaque déblocage. Détails dans
  NOTES.md, section « Trophies, F2 trophy list, saves ». Test : `work\trophy760.ps1`.
- Pas encore vu : un vrai déblocage en jeu. La release publiée ne contient pas encore les trophées.

## Après-midi du 27 nov. — tous les modes en 30/60 FPS, 2K (détails : NOTES « Every game mode at 30 and 60 FPS »)
- `work\modes760.ps1` : 45 modes × 30/60 FPS, résultats dans `work\modes760.log`.
- Corrigé : gels de MovieLot / TRAUMA / CallTheShot (MAX_DRAWS 16384), à-coups 60 FPS des scènes légères
  (hystérésis de l'interpolation), descripteurs de textures qui écrasaient ceux d'autres dessins, coût des SRV
  (cache), interface (score, chrono, textes) tenue à N dans l'image intermédiaire.
- Restent ouverts : PAINball (2 arrêts de ~360 ms à chaque changement de tour, côté jeu), Museum FreePlay3
  (images à 50-60 ms, côté jeu), première image d'un niveau (création de ~300 textures, 200-300 ms), Bowling solo /
  Darts / Fortress / SmashLab à vérifier par les vrais menus, modes Move injouables.

## Soirée du 27 nov. — passe CPU : le verrou des lignes réservées (détails : NOTES « CPU pass: the lock-line lock... »)
- Trouvé : ~50 000 stores PPU par frame passaient par le chemin lent « ligne réservée par un SPU » (le marquage
  d'une ligne est définitif), ~330 cycles chacun (verrou global + parcours de ~30 contextes SPU + des 24 contextes
  PPU) ; 91 % sur UNE ligne guest (0x00EB6200, descripteurs de jobs écrits par `func_000EDD10`, fil PPU 3, que les
  SPU PUTLLC aussi) et ~9 % seulement avec un vrai détenteur de réservation.
- Corrigé (ps3recomp `spu_coherency.c/.h`, `ppu_loader.cpp` VM_WRITE_COH) : table dense de contextes + filtre à
  compteurs par ligne (`g_spu_coh_held`), notify en O(1) ; store PPU sans verrou ni notify sur une ligne marquée
  mais sans détenteur (store, barrière, relecture du filtre : le SPU publie son compteur avant de copier la ligne) ;
  déverrouillage en simple store release. Coût d'un store PPU 334 → 154 cycles (ligne détenue).
- Gain : banc au repos, frames > 34 ms 1,8 % → 0,8 % ; banc CHARGÉ (6 parasites) frame moyenne 36,1 → 35,2 ms,
  frames > 34 ms 48 % → 41 %, > 40 ms 12,5 % → 8,6 % ; CPU du process à 30 FPS inchangé (~475 %).
- Gardés sans gain mesurable : acquittement d'événements SPU sans verrou (`SPU_WrEventAck`), cache d'empreinte des
  images SPU des tâches Havok (`SPU_FP_CACHE=0` le désactive).
- Abandonnés : seuil de spin du verrou 256 au lieu de 4096 ; usleep sous la ms sans `SwitchToThread` (chargé : 35,2
  contre 34,9 ms). Non faits (< 1 % du CPU chacun) : voir la liste dans NOTES (boucle de drain, mfc_for, mémo des
  branchements indirects des tâches, double `spu_mfc_release`).
- Validation : > 40 démarrages jusqu'au niveau, menu principal et capture du niveau OK (0,6 % de pixels différents,
  que des boîtes d'animation), `matrix760.ps1` 3 cartes à 30 FPS et 2 cartes à 60 FPS équivalent à l'ancien exe
  (60 FPS : 4 images tardives sur 600 des deux côtés), `repain_settings.ini` et `work\shadercache` inchangés.
- Outils : `work\ab_summary.py` (frames > 34 ms, moyenne, des runs `ab760`), `work\prof_classes.py` et
  `work\prof_global.py` (profil par classe de threads / par catégorie), `cpuab760.ps1` accepte `EXE=`.
- Reste : « mode lent » non expliqué (vu 1 fois sur ~45 runs du nouvel exe, sous charge) ; images longues rares
  (24-27 ms de calcul principal + 6-8 ms sur la file d'événements Havok, 1-3 % des images).

## Nuit du 27 au 28 nov. — trois défauts connus (détails : NOTES « Known-defect pass »)
- **Première image d'un niveau : corrigé.** Les textures neuves sont des ressources *placées* dans des tas de 64 Mo
  (`tex_pool_alloc`, `TEX_HEAP_MB=0` = ancien chemin) : création de 364 textures 157-249 → 33-35 ms (Museum FreePlay3,
  `work\firstframe.ps1`), 1re image 750-1558 → 626 ms. Reste dans cette image : 45 PSO, le chargement du jeu, ~19 ms de
  tampons d'envoi une fois l'anneau de 48 Mo plein.
- **Rayure au bout du train à 60 FPS : corrigé** (fi_camv : quand les deux empreintes 4x4 touchent un objet, le pixel
  central décide). Outils : `work\fitrain.ps1`, `fi_pairdiff.py`, `fi_strip.py`, `fiab_train.ps1`.
- **Museum FreePlay3 (images à 50-60 ms) : NON corrigé, côté jeu.** Havok : ~33 ms de code PPU sur le thread principal
  par image lourde (profil plat, sous func_00530F60 / 0052E5C0) + ~15 ms d'attente de la file d'événements Havok avec les
  voies SPU saturées ; rendu ~4 %. `PAIN_MAIN_PRIO`, `PAIN_PLACE_NEW` : rien. Outils : `work\musprof.ps1`, `musab.ps1`,
  `prof_incl.py`, `prof_leaf_under.py`.
- Rien n'est poussé ni publié ; la release v0.760-2026.11.27b ne contient aucun de ces correctifs.

## 28 nov. — passe CPU 2 : le PGO (détails : NOTES « Havok / CPU pass 2 »)
- **Gagné et mesuré : l'optimisation guidée par profil (PGO, clang IR PGO) du code PPU recompilé + runtime + code SPU.** Museum
  FreePlay3 (`work\musab.ps1`, 4 runs) : thread principal 13,2 → 11,0 ms par image, frame moyenne 36,7 → 34,8 ms, images > 34 ms
  31 % → 21 %. Machine chargée (6 parasites) : images > 34 ms ~34-45 % → ~8 %. exe 371 Mo (387 avant).
- **Le build par défaut est désormais PGO** : `port\pgo\pain760.profdata` (19 Mo, commité) est utilisé automatiquement par CMake
  (`PAIN_PGO=USE` par défaut si le fichier existe ; `-DPAIN_PGO=OFF` pour s'en passer). **À refaire après toute nouvelle lift** :
  build `-DPAIN_PGO=GEN` (dossier à part), `work\pgo_train.ps1 -Exe <exe instrumenté>` (Museum + Downtown, ~5 min), copier
  `merged.profdata` sur `port\pgo\pain760.profdata`, rebuild (~10 min chaque).
- Sans effet mesurable (abandonnés) : niveau -O3 du LTO, ordre des fonctions chaudes à l'édition de liens, `PAIN_PRIORITY`
  above/high, `PAIN_MAIN_CORE=2` (sous charge). Le profil Havok reste plat (aucun point chaud à corriger à la main).
- Validé : boot_stress 4/4, capture du menu identique (0 px), capture du niveau Downtown identique hors compteur FPS.
- Non fait : table plate pour `ps3_hle_call` / chemin rapide pour `ps3_indirect_call_impl` (~1 ms au mieux), PAINball (arrêts
  de ~360 ms au changement de tour) non profilé à part. Rien n'est poussé ni publié.
